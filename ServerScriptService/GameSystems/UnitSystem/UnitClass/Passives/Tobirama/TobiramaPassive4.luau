local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
Whenever a $FollowUpAttack happens in this unit's range:

- Place a $PaperBomb where the enemy was hit (Capacity: {1})

$PaperBomb:

- Acts as a $PathTrap

When an enemy is hit by $PaperBomb:

- Deal {2}% of this unit's current damage to that enemy
- Decrease this unit's SPA by {3}% (Capacity: {4}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local bombCapacity = parameters[1] or 5
    local bombDamage = parameters[2] and parameters[2] / 100 or 1
    local spaDecrease = parameters[3] and parameters[3] / 100 or 0.05
    local spaCapacity = parameters[4] and parameters[4] / 100 or 0.25

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local activeBombs = {}
    local trackedUnits = {}
    local triggeredBombs = 0
    local spaBuff = nil

    local function updateBuff()
        local value = -math.min(triggeredBombs * spaDecrease, spaCapacity)

        if value >= 0 then
            if spaBuff and next(spaBuff) then
                spaBuff:Destroy()
            end
            spaBuff = nil
            return
        end

        if spaBuff and next(spaBuff) then
            if spaBuff:GetValue() ~= value then
                spaBuff:SetValue(value)
            end
            return
        end

        spaBuff = unit:ApplyBuff(unit, {
            Stat = "SPA",
            Type = "Multiply",
            Value = value,
            SourceText = "$" .. script.Name,
            StackId = "TobiramaPassive4_SPA"
        })
        maid:Add(spaBuff)
    end

    local function removeBomb(bomb)
        local index = table.find(activeBombs, bomb)
        if not index then
            return
        end

        table.remove(activeBombs, index)
    end

    local function spawnBomb(enemy: UnitClass.Enemy)
        if #activeBombs >= bombCapacity then
            return
        end
        if not enemy or not next(enemy) then
            return
        end

        local enemyCFrame = enemy:GetCFrame()
        if not enemyCFrame then
            return
        end
        if not unit:IsPositionInRange(enemyCFrame.Position) then
            return
        end

        local bombMaid = Maid.new()
        local bomb = ZoneClass.New({
            Owner = unit,
            CFrame = enemyCFrame,
            Size = 5,
            Name = "Paper Bomb",
            Color = Color3.fromRGB(255, 225, 80)
        })
        bomb:ConnectTargets(gameClass)

        table.insert(activeBombs, bomb)
        maid:Add(bombMaid)
        bombMaid:Add(bomb)

        local triggered = false

        local function trigger(touchedEnemy)
            if triggered then
                return
            end
            if not PassiveUtils:IsValidEnemy(touchedEnemy) then
                return
            end

            triggered = true
            local damage = unit:GetDamage() * bombDamage
            unit:DamageEnemy(touchedEnemy, {
                Damage = damage,
                AttackType = "Extra",
                SkillName = script.Name
            })

            triggeredBombs += 1
            updateBuff()
            task.defer(bombMaid.Destroy, bombMaid)
        end

        bombMaid:Add(bomb.Entered:Connect(trigger))

        bombMaid:Add(function()
            removeBomb(bomb)
        end)
    end

    local function trackUnit(otherUnit: UnitClass.Class)
        if trackedUnits[otherUnit] then
            return
        end
        if not otherUnit or not next(otherUnit) then
            return
        end

        local unitMaid = Maid.new()
        trackedUnits[otherUnit] = unitMaid
        maid:Add(unitMaid)

        unitMaid:Add(otherUnit:AfterDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end

            spawnBomb(damageInfo.Enemy)
        end))

        unitMaid:Add(otherUnit.Destroying:Once(function()
            trackedUnits[otherUnit] = nil
        end))
    end

    local function untrackUnit(otherUnit: UnitClass.Class)
        local unitMaid = trackedUnits[otherUnit]
        if not unitMaid then
            return
        end

        unitMaid:Destroy()
        trackedUnits[otherUnit] = nil
    end

    for _, otherUnit in gameClass:GetGamePlayerUnits() do
        trackUnit(otherUnit)
    end

    maid:Add(gameClass.UnitAdded:Connect(trackUnit))
    maid:Add(gameClass.UnitRemoved:Connect(untrackUnit))

    maid:Add(function()
        table.clear(activeBombs)
        table.clear(trackedUnits)
    end)
end
