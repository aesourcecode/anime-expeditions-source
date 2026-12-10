local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local StarrkKit = require(script.Parent.StarrkKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On the 5th $Attack of each cycle performed through $StarrkPassive1:
- Spawn {1} $StarrkWolves (Capacity: {2})

$StarrkWolf:
- Spawns next to this unit's position
- Has {3}% of this unit's damage
- Applies $ManaBurn for {4}% of its damage

On $Attack:
- $StarrkWolf deletes itself
]]

-- Also spawns them when $StarrkAbility1 starts firing (treated as the 5th attack). Wolves
-- that would go over capacity, or have no clear spot, are skipped

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local wolfCount = parameters[1] or 2
    local wolfCapacity = parameters[2] or 3
    local wolfDamage = parameters[3] and parameters[3] / 100 or 0.15
    local manaBurnDamage = parameters[4] and parameters[4] / 100 or 0.15
    local unitName = unit:GetUnitName()

    local random = Random.new()
    local activeWolves = {}

    local wolfCounter = unit:GetCounter("StarrkSoulWolves", {
        DisplayName = "Soul Wolves",
        MaxValue = wolfCapacity,
        FillGradient = "Mythic",
        Passive = parameters.Passive
    })
    maid:Add(wolfCounter)

    local function setWolfCount()
        if wolfCounter and next(wolfCounter) then
            wolfCounter:Set(#activeWolves)
        end
    end

    local function getWolfOffset(): CFrame?
        local offsets = {}
        for _ = 1, 16 do
            local angle = random:NextNumber(0, math.pi * 2)
            local distance = random:NextNumber(3, 5)
            table.insert(offsets, CFrame.new(math.cos(angle) * distance, 0, math.sin(angle) * distance))
        end

        return PassiveUtils:FindClearCloneOffset(unit, unitName, offsets)
    end

    local function removeWolf(wolf)
        local index = table.find(activeWolves, wolf)
        if not index then
            return
        end

        table.remove(activeWolves, index)
        setWolfCount()
    end

    local function isValidTarget(wolf, targetId: string?): boolean
        local enemy = targetId and wolf:GetEnemyFromId(targetId)
        return enemy ~= nil and next(enemy) ~= nil and enemy.Alive and not enemy:IsDeathPredicted()
    end

    -- finisherTargetId: the enemy the finisher went for (the 5th attack's target, or the
    -- ability's aim, as he holds no target id while it fires)
    local function spawnWolf(finisherTargetId: string?)
        if #activeWolves >= wolfCapacity then
            return
        end

        local offset = getWolfOffset()
        if not offset then
            return
        end

        local wolf = PassiveUtils:SpawnClone(unit, {
            UnitName = "StarrkWolf",
            Offset = offset,
            Unsellable = true,
            Unupgradeable = true,
            SelectedOnPlacement = false,
            DisablePlacementSound = true,
            SkinDisabled = true,
            AccessoryDisabled = true,
            CanRoam = false,
            CanRelocate = false,
            CanNeverRelocate = true,
            IsSubUnit = true,
            PassivesDisabled = true,
            AbilitiesDisabled = true
        })
        if not wolf then
            return
        end

        -- The wolf's GetDamage adds its own element / archetype bonuses on top of its
        -- Damage stat, so that's divided out for it to land on exactly {3}% of this
        -- unit's damage
        local function updateWolfStats()
            if not wolf or not next(wolf) then
                return
            end
            if not unit or not next(unit) then
                return
            end

            local wolfBonusMultiplier = wolf:GetDamage(1)
            if wolfBonusMultiplier <= 0 then
                wolfBonusMultiplier = 1
            end

            wolf:SetOverridedStats({
                Damage = unit:GetDamage() * wolfDamage / wolfBonusMultiplier,
                Range = unit:GetStat("Range")
            })
        end

        updateWolfStats()
        wolf:HideTraitAura()

        wolf.Maid:Add(unit.Upgraded:Connect(updateWolfStats))
        wolf.Maid:Add(unit.StatsChanged:Connect(updateWolfStats))

        local hitEnemies = {}

        -- The wolf runs at its target and explodes on arrival, so only hit where the
        -- target is then
        wolf.Maid:Add(wolf:BeforeAttackStarted(function(attackParams)
            attackParams.TrackTarget = true
            attackParams.IgnoreCachedHitbox = true

            -- Goes for the finisher's target (else this unit's current one), and keeps
            -- chasing it with infinite range if it walks out of his range. With neither,
            -- it searches his range (its Range is copied from his)
            if attackParams.TargetId then
                return
            end
            local targetId = if isValidTarget(wolf, finisherTargetId) then finisherTargetId else unit:GetTargetID()
            if not isValidTarget(wolf, targetId) then
                return
            end

            attackParams.TargetId = targetId
            attackParams.TargetRange = UnitClass.INFINITE_RANGE
        end))

        -- A target with no position left (e.g. gone as the attack starts) gives nothing
        -- to run at, so the wolf would run in place until the attack ends: remove it
        -- instead
        wolf.Maid:Add(wolf.AttackStarted:Connect(function(_skillName, attackType, attackInfo)
            if attackType ~= "Default" then
                return
            end
            local targetId = attackInfo and attackInfo.TargetId
            if targetId and Nodes.GET_ENEMY_CFRAME:InvokeSelf(targetId) then
                return
            end

            task.defer(function()
                if not wolf or not next(wolf) then
                    return
                end
                wolf:Destroy()
            end)
        end))

        wolf.Maid:Add(wolf:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "Default" then
                return
            end
            if not PassiveUtils:IsValidEnemy(damageInfo.Enemy) then
                return
            end
            if hitEnemies[damageInfo.Enemy] then
                return
            end

            hitEnemies[damageInfo.Enemy] = true
            wolf:ApplyStatusEffect(damageInfo.Enemy, "ManaBurn", {
                Damage = wolf:GetDamage(),
                Scaling = manaBurnDamage,
                IgnoreCooldown = true
            })
        end))

        wolf.Maid:Add(wolf.AttackEnded:Connect(function(_skillName, attackType)
            if attackType ~= "Default" then
                return
            end

            wolf:StopAttackLoop()
            wolf:ClearQueuedAttacks()

            task.delay(0, function()
                if not wolf or not next(wolf) then
                    return
                end

                wolf:Destroy()
            end)
        end :: UnitClass.AttackListener))

        wolf.Maid:Add(function()
            table.clear(hitEnemies)
            removeWolf(wolf)
        end)

        table.insert(activeWolves, wolf)
        maid:Add(wolf)
        setWolfCount()
    end

    maid:Add(StarrkKit.GetFinisherSignal(unit):Connect(function(finisherInfo)
        local finisherTargetId = finisherInfo and finisherInfo.TargetId
        for _ = 1, wolfCount do
            spawnWolf(finisherTargetId)
        end
    end))

    maid:Add(function()
        table.clear(activeWolves)
    end)
end
