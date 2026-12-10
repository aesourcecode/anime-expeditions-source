local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local Maid = require("@packages/Maid")
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
const CooldownClass = require("@game/ServerScriptService/GameSystems/CooldownSystem/CooldownClass")

--[[
    On activation:
    - Select another unit on the map to summon a $KhunCube
    - Decrease $KhunMeter by {1}
    - Only {2} $KhunCubes can be active at once (per unit).
    - Only {3} $KhunCubes can be active at once (globally).
]]

local Ability = {}
local CUBE_RADIUS = 4

local function getCubeSpawnCFrame(unit: UnitClass.Class, targetUnit: UnitClass.Class): CFrame
    local sameTargetCubes = 0

    for _, cubeData in unit.ActiveCubes do
        if cubeData.TargetUnit ~= targetUnit then
            continue
        end
        sameTargetCubes += 1
    end

    local angle = math.rad(sameTargetCubes * 90)
    local offset = CFrame.new(math.cos(angle) * CUBE_RADIUS, 0, math.sin(angle) * CUBE_RADIUS)
    return targetUnit:GetCFrame() * offset
end

local function filter(unitClass, otherUnitClass): boolean
    if unitClass.ID == otherUnitClass.ID then
        return
    end
    if otherUnitClass:IsClone() then
        return
    end
    if otherUnitClass:IsFarm() then
        return
    end
    if otherUnitClass:GetUnitName() == "KhunCube" then
        return
    end
    if otherUnitClass:GetUnitName() == "ExpeditionTurret" then
        return
    end
    if otherUnitClass:HasTag("CubeAttached") then
        return
    end
    return true
end

local function getSelectionBlacklist(unit: UnitClass.Class): { [number]: string }
    local list = {}
    local gameClass = unit.GameClass
    if not gameClass then
        return list
    end

    local unitList = gameClass:GetGamePlayerUnits()
    for otherUnitId, otherUnitClass: UnitClass.Class in unitList do
        if filter(unit, otherUnitClass) then
            continue
        end
        table.insert(list, otherUnitId)
    end
    return list
end

local function getAutoSelectionBlacklist(unit: UnitClass.Class): { UnitClass.Class }
    local list = {}
    local gameClass = unit.GameClass
    if not gameClass then
        return list
    end

    local unitList = gameClass:GetGamePlayerUnits()
    for otherUnitId, otherUnitClass: UnitClass.Class in unitList do
        if filter(unit, otherUnitClass) then
            continue
        end
        table.insert(list, otherUnitClass)
    end
    return list
end

local function getTotalCubesCount(unit: UnitClass.Class): number
    local count = 0
    local gameClass = unit.GameClass
    if not gameClass then
        return count
    end

    local unitList = gameClass:GetGamePlayerUnits()
    for otherUnitId, otherUnitClass: UnitClass.Class in unitList do
        if otherUnitClass.ActiveCubes then
            count += #otherUnitClass.ActiveCubes
        end
    end

    return count
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local chargeCost = parameters[1] or 1
    local localCubeCount = parameters[2] or 2
    local globalCubeCap = parameters[3] or 6

    unit.ActiveCubes = unit.ActiveCubes or {}

    local passive1Params = unit:GetPassiveParameters("KhunPassive1")
    local cubeDamageMulti = passive1Params[4] and passive1Params[4] / 100 or 1
    local playerClass = unit.PlayerClass

    local chargeMeter = unit:WaitForMeter("KhunPassive1")
    if not playerClass or playerClass.SelectingKhunAbility1 then
        return
    end
    if chargeMeter:GetValue() < chargeCost then
        return "Not enough Ability charge!"
    end
    if getTotalCubesCount(unit) >= globalCubeCap then
        return "Global Cube cap reached!"
    end
    if #unit.ActiveCubes >= localCubeCount then
        return "Local Cube cap reached!"
    end

    local targetUnit: UnitClass.Class

    if parameters.AutoUsed then
        local blacklist = getAutoSelectionBlacklist(unit)
        targetUnit = unit:GetClosestUnitInRange(999_999, blacklist)
    else
        local blacklist = getSelectionBlacklist(unit)
        playerClass.SelectingKhunAbility1 = true

        targetUnit = AbilityUtils:UnitSelection({
            Ability = parameters.Ability,
            UnitClass = unit,
            SelectionBlacklist = blacklist,
            Maid = abilityMaid
        })
        playerClass.SelectingKhunAbility1 = nil
    end

    if not targetUnit then
        return "No unit selected!"
    end

    chargeMeter:Remove(chargeCost)

    local newData = table.clone(unit.Replica.Data.UnitData)
    newData.Asset = "KhunCube"

    local cubeUnit = unit:Clone({
        UnitData = newData,
        CFrame = getCubeSpawnCFrame(unit, targetUnit),

        BaseStatDerivations = {
            Damage = cubeDamageMulti
        },

        HiddenUnitManager = true,
        Unsellable = true,
        Unupgradeable = true,
        SelectedOnPlacement = false,

        AccessoryDisabled = true,
        SkinDisabled = true,
        DisablePlacementSound = true,

        PassivesDisabled = true,
        AbilitiesDisabled = true
    })

    unit.GamePlayerClass:AddGameUnit(cubeUnit, {
        Init = true,
        IgnorePlacementCount = true
    })

    local cubeData = {
        SourceUnit = unit,
        TargetUnit = targetUnit,
        CubeUnit = cubeUnit
    }

    table.insert(unit.ActiveCubes :: { typeof(cubeData) }, cubeData);
    (unit:GetSignal("CubeAdded") :: UnitClass.Signal<typeof(cubeData)>):Fire(cubeData)
    targetUnit:AddTag("CubeAttached")

    local targetConnection = targetUnit.Destroying:Once(function()
        if cubeUnit and next(cubeUnit) and cubeUnit.Destroy then
            cubeUnit:Destroy()
        end
    end)

    cubeUnit.Maid:Add(targetConnection)
    cubeUnit.Destroying:Once(function()
        targetUnit:RemoveTag("CubeAttached")
        PassiveUtils:RemoveFromArray(unit.ActiveCubes, cubeData);
        (unit:GetSignal("CubeRemoved") :: UnitClass.Signal<typeof(cubeData)>):Fire(cubeData)
    end)
end

return Ability
