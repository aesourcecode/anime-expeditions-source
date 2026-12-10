local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local function createBat(unit: UnitClass.Class, damageMulti: number, cloneCFrame: CFrame)
    local newData = table.clone(unit.Replica.Data.UnitData)
    newData.Asset = "YutaBatSpirit"

    local batUnit: UnitClass.Class = unit:Clone({
        UnitData = newData,
        CFrame = cloneCFrame,

        HiddenUnitManager = true,
        Unsellable = true,
        Unupgradeable = true,
        SelectedOnPlacement = false,

        AccessoryDisabled = true,
        SkinDisabled = true,
        DisablePlacementSound = true,

        PassivesDisabled = true,
        AbilitiesDisabled = true,

        BaseStatDerivations = {
            Damage = damageMulti,
            SPA = 1,
            Range = 1
        }
    })

    unit.GamePlayerClass:AddGameUnit(batUnit, {
        Init = true,
        IgnorePlacementCount = true
    })

    return batUnit
end

const offsets = {
    CFrame.new(0, 0, 2),
    CFrame.new(-2, 0, 0),
    CFrame.new(2, 0, 0),
    CFrame.new(-2, 0, 2),
    CFrame.new(2, 0, 2)
}

--[[
    Every {1} total stacks of $Bleed in this unit's range:
    - Summon a $YutaBatSpirit at this unit's position (Capacity: {2})
    - $YutaBatSpirits will deal {3}% of this unit's current damage per attack
    - $YutaBatSpirits despawn after {4} attacks
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    const _owner = unit:GetOwner()
    const gameClass: Types.GameClass = unit.GameClass

    const stacksRequirered = parameters[1] or 5
    const batCapacity = parameters[2] or 3

    const batDamageMulti = parameters[3] and parameters[3] / 100 or 1
    const batAttacks = parameters[4] or 5

    local activeBats = {}
    local enemyCleanups = {}

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Stacks",
        MaxValue = stacksRequirered,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    local newZone = PassiveUtils:CreateZone(unit, {
        SizeMultiplier = 1,
        Hidden = true
    })
    maid:Add(newZone)

    local function findEmptyIndex(): number
        for offsetIndex in offsets do
            local occupied = false

            for _, data in activeBats do
                if data.OffsetIndex == offsetIndex then
                    occupied = true
                    break
                end
            end

            if not occupied then
                return offsetIndex
            end
        end
        return 1
    end

    -- Track bleed stacks
    maid:Add(newZone.Entered:Connect(function(enemy: UnitClass.Enemy)
        if not enemy or not next(enemy) then
            return
        end
        if enemyCleanups[enemy] then
            return
        end

        enemyCleanups[enemy] = enemy.StatusEffectAdded:Connect(function(effectName, _, statusEffect)
            if effectName ~= "Bleed" then
                return
            end
            -- A Bleed changing owner (e.g. $AlucardPassive2) isn't a new Bleed
            if statusEffect and statusEffect.Parameters.Transferred then
                return
            end
            newCounter:Add(1)
        end)
    end))

    maid:Add(newZone.Exited:Connect(function(enemy: UnitClass.Enemy)
        if enemyCleanups[enemy] then
            enemyCleanups[enemy]:Disconnect()
            enemyCleanups[enemy] = nil
        end
    end))
    maid:Add(enemyCleanups)

    -- On meter maxed
    maid:Add(newCounter.Maxed:Connect(function()
        newCounter:Empty()
        if #activeBats >= batCapacity then
            return
        end

        local emptyIndex = findEmptyIndex()
        local offset = offsets[emptyIndex]

        local cloneCFrame = unit:GetCFrame() * offset
        local newBat = createBat(unit, batDamageMulti, cloneCFrame)
        local batData = {
            Unit = newBat,
            OffsetIndex = emptyIndex
        }
        table.insert(activeBats, batData)
        maid:Add(newBat)

        maid:Add(PassiveUtils:OnAttackInterval(newBat, batAttacks, function()
            PassiveUtils:RemoveFromArray(activeBats, batData)
            newBat:Destroy()
        end))
    end))
end
