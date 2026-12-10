local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
    On activation:
    Summon {1} $MiniBioinsect at this unit's position (Capacity: {2})
    $MiniBioinsect will:
    - Take {3}% of this unit's current damage as its own damage
    - Have {4}% of this unit's current SPA
    - Have {5}% of this unit's current range as its range
    - Increase the damage of strongest unit in range by {6}%
    $MiniBioinsect is permanently in Imperfect form, and does not have passives or abilities.
]]

local Ability = {}

local offsets = {
    CFrame.new(0, 0, 2),
    CFrame.new(-2, 0, 0),
    CFrame.new(2, 0, 0),
    CFrame.new(-2, 0, 2),
    CFrame.new(2, 0, 2)
}

local function findEmptyIndex(activeCells: {}): number
    for offsetIndex in offsets do
        local occupied = false

        for _, data in activeCells do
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

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local activeCells = {}
    local cellJrCap = parameters[2] or 2
    local damageMulti = parameters[3] and parameters[3] / 100 or 0.1
    local SPAMulti = parameters[4] and parameters[4] / 100 or 0.1
    local RangeMulti = parameters[5] and parameters[5] / 100 or 0.1

    local playerClass = unit.PlayerClass -- or unit.GamePlayerClass.PlayerClass
    local disabledVFX = playerClass:Get({ "Settings", "DisabledVFX" }) or {}

    local parentName = unit:GetUnitName() -- "Cell" or "CellEVO"
    local parentVFXDisabled = disabledVFX[parentName] == true or disabledVFX.CellEVO == true or disabledVFX.Cell == true

    if parentVFXDisabled and disabledVFX.MiniCell ~= true then
        playerClass:Set({ "Settings", "DisabledVFX", "MiniCell" }, true)
    end

    local emptyIndex = findEmptyIndex(activeCells)
    local offset = offsets[emptyIndex]
    local newUnit: UnitClass.Class = PassiveUtils:SpawnClone(unit, {
        UnitName = "MiniCell",
        Offset = offset,

        -- HiddenUnitManager = true,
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
            SPA = SPAMulti,
            Range = RangeMulti
        }
    })
    newUnit.FollowUnit = unit
    newUnit.FollowOffset = offset
    table.insert(activeCells, newUnit)

    abilityMaid:Add(newUnit)
end

return Ability
