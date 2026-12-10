local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Whenever an enemy is within {1}% of this unit's range, they enter $BurnsZone1

Enemies within $BurnsZone1:

- Gain {2} $HeatStack per second until they leave this unit's range (Capacity: {3} Stacks)

Whenever an enemy is within {4}% of this unit's range, they enter $BurnsZone2

Enemies within $BurnsZone2 are given:

- $Stun for {5} seconds

After $Stun expires:

- Apply $Rewind for {6} distance
- Can only happen once per enemy

If the same enemy enters $BurnsZone2 again:

- Gain {7} $HeatStack per second until they leave $BurnsZone2

If $Rewind takes an enemy outside this unit's range:

- The enemy does not lose their current $HeatStack
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local zone1Range = (parameters[1] or 100) / 100
    local zone1HeatStacks = parameters[2] or 1
    local heatStackCapacity = parameters[3] or 10
    local zone2Range = (parameters[4] or 50) / 100
    local stunDuration = parameters[5] or 1
    local rewindDistance = parameters[6] or 5
    local zone2HeatStacks = parameters[7] or zone1HeatStacks
    local gameClass = unit.GameClass
    gameClass.BurnsPassive1Zone2Used = gameClass.BurnsPassive1Zone2Used or {}

    local rewindSpeed = Information.StatusEffects.Effects.Rewind
            and Information.StatusEffects.Effects.Rewind.RewindSpeed
        or 3
    local rewindDuration = rewindDistance / rewindSpeed

    local heatEffects = {}
    local trackedEnemies = {}
    local zone2Used = gameClass.BurnsPassive1Zone2Used
    local zone1HeatEnemies = {}
    local zone2HeatEnemies = {}
    local preserveHeatStacks = {}
    local capacityEnemies = {}

    local fullRangeZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    local zone1 = PassiveUtils:CreateZone(unit, {
        Name = "BurnsZone1",
        SizeMultiplier = zone1Range,
        Color = Color3.new(1, 0.490196, 0)
    })
    local zone2 = PassiveUtils:CreateZone(unit, {
        Name = "BurnsZone2",
        SizeMultiplier = zone2Range,
        Color = Color3.new(1, 0.117647, 0)
    })
    maid:Add(fullRangeZone)
    maid:Add(zone1)
    maid:Add(zone2)
    unit.BurnsZone1 = zone1
    unit:GetSignal("BurnsZone1Ready"):Fire(zone1)

    maid:Add(function()
        if unit and next(unit) and unit.BurnsZone1 == zone1 then
            unit.BurnsZone1 = nil
        end
    end)

    local function trackEnemy(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if trackedEnemies[enemy] then
            return
        end
        trackedEnemies[enemy] = true

        maid:Add(enemy.Destroyed:Once(function()
            trackedEnemies[enemy] = nil
            heatEffects[enemy] = nil
            zone2Used[enemy] = nil
            zone1HeatEnemies[enemy] = nil
            zone2HeatEnemies[enemy] = nil
            preserveHeatStacks[enemy] = nil
            capacityEnemies[enemy] = nil
        end))
    end

    local function removeHeatEffect(enemy, effect)
        local effects = heatEffects[enemy]
        if not effects then
            return
        end

        local index = table.find(effects, effect)
        if index then
            table.remove(effects, index)
        end
        if #effects <= 0 then
            heatEffects[enemy] = nil
        end
    end

    local function clearHeatStacks(enemy)
        local effects = heatEffects[enemy]
        if not effects then
            return
        end

        for _, effect in table.clone(effects) do
            if effect and next(effect) then
                effect:Destroy()
            end
        end
        heatEffects[enemy] = nil
        capacityEnemies[enemy] = nil
    end

    local function addHeatStacks(enemy, amount)
        if amount <= 0 then
            return
        end

        local currentHeatStacks = enemy:GetStatusEffectCount("HeatStack")
        local remainingStacks = math.max(heatStackCapacity - currentHeatStacks, 0)
        local stacksToApply = math.min(math.floor(amount), remainingStacks)

        if stacksToApply <= 0 then
            return
        end
        trackEnemy(enemy)
        heatEffects[enemy] = heatEffects[enemy] or {}

        for _ = 1, stacksToApply do
            local effect = unit:ApplyStatusEffect(enemy, "HeatStack", {
                Duration = 999_999,
                IgnoreCooldown = true,
                IgnoreApplyCount = true,
                CooldownId = HttpService:GenerateGUID(false)
            })
            if not effect then
                continue
            end

            table.insert(heatEffects[enemy], effect)
            effect.Maid:Add(function()
                removeHeatEffect(enemy, effect)
            end)
        end

        if not capacityEnemies[enemy] and currentHeatStacks + stacksToApply >= heatStackCapacity then
            capacityEnemies[enemy] = true
            unit:GetSignal("BurnsHeatStackCapacityReached"):Fire(enemy, heatStackCapacity)
        end
    end

    local function applyFirstZone2Rewind(enemy, stunEffect)
        zone2Used[enemy] = true

        maid:Add(stunEffect.Ended:Once(function()
            if not next(unit) then
                return
            end
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            preserveHeatStacks[enemy] = true
            local rewindEffect = unit:ApplyStatusEffect(enemy, "Rewind", {
                Duration = rewindDuration
            })
            if not rewindEffect then
                preserveHeatStacks[enemy] = nil
                return
            end

            unit:GetSignal("BurnsRewindApplied"):Fire(enemy)
            maid:Add(unit.MatchTimeManager:Delay(rewindDuration + 0.25, function()
                if fullRangeZone:IsInRange(enemy) then
                    preserveHeatStacks[enemy] = nil
                end
            end))
        end))
    end

    maid:Add(zone1.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        trackEnemy(enemy)
        zone1HeatEnemies[enemy] = true
    end))

    maid:Add(zone2.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        trackEnemy(enemy)

        local stunEffect = unit:ApplyStatusEffect(enemy, "Stun", {
            Duration = stunDuration
        })
        if not stunEffect then
            return
        end

        if zone2Used[enemy] then
            zone2HeatEnemies[enemy] = true
            return
        end

        applyFirstZone2Rewind(enemy, stunEffect)
    end))

    maid:Add(zone2.Exited:Connect(function(enemy)
        zone2HeatEnemies[enemy] = nil
    end))

    maid:Add(fullRangeZone.Exited:Connect(function(enemy)
        zone1HeatEnemies[enemy] = nil
        zone2HeatEnemies[enemy] = nil

        if preserveHeatStacks[enemy] or (PassiveUtils:IsValidEnemy(enemy) and enemy:HasStatusEffect("Rewind")) then
            preserveHeatStacks[enemy] = nil
            return
        end

        clearHeatStacks(enemy)
    end))

    maid:Add(PassiveUtils:RunInterval(unit, 1, function()
        for _, enemy in fullRangeZone.Inside do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            local heatStacks = 0
            if zone2HeatEnemies[enemy] then
                heatStacks = zone2HeatStacks
            elseif zone1HeatEnemies[enemy] then
                heatStacks = zone1HeatStacks
            end

            addHeatStacks(enemy, heatStacks)
        end
    end, unit.MatchTimeManager))

    maid:Add(function()
        for enemy in table.clone(heatEffects) do
            clearHeatStacks(enemy)
        end

        table.clear(trackedEnemies)
        table.clear(zone1HeatEnemies)
        table.clear(zone2HeatEnemies)
        table.clear(preserveHeatStacks)
        table.clear(capacityEnemies)
    end)
end
