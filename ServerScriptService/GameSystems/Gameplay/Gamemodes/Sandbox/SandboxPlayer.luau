local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitPlacement)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

export type SandboxUnitInfo = {
    Asset: string?,
    Level: number?,
    MaxPlacements: number?,
    Shiny: boolean?,
    Trait: string?,
    Ascension: number?,

    Equipment1: {}?,
    Equipment2: {}?,
    Equipment3: {}?,

    StatPotential: {
        Damage: {
            Potential: string,
            Range: number
        },
        Range: {
            Potential: string,
            Range: number
        },
        SPA: {
            Potential: string,
            Range: number
        }
    }?
}

local SandboxPlayer = {}
SandboxPlayer.__index = SandboxPlayer

type SandboxPlayer = typeof(setmetatable({} :: {}, SandboxPlayer))
export type Class = SandboxPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function SandboxPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, SandboxPlayer) :: Class
    setmetatable(SandboxPlayer, GamePlayerClass)

    self.Replica:Set({ "PlacementLimits" }, {})

    return self
end

function SandboxPlayer.StartSandboxUnitPlacement(self: Class, sandboxUnitInfo: SandboxUnitInfo)
    if self.GameClass:GetGamemode() ~= "Sandbox" then
        self:WarnWrongPlacementGamemode("Sandbox")
        return
    end
    local unitData = self:GetMockUnitData(sandboxUnitInfo)
    local displayName = Information:GetAssetDisplayName(sandboxUnitInfo.Asset)
    local placementInput = UnitPlacementClass.new({
        Player = self.Player,
        GameClass = self.GameClass,
        UnitData = self:GetMockUnitData(sandboxUnitInfo),
        QuickPlacementAllowed = true,
        Title = `{displayName} Placement`
    } :: UnitPlacementClass.Parameters)
    self.Maid.UnitPlacement = placementInput :: any

    if unitData.MaxPlacements then
        self.Replica:Set({ "PlacementLimits", unitData.Asset }, unitData.MaxPlacements)
    end

    placementInput:OnResponse(function(inputValue: CFrame?)
        if inputValue then
            local newUnit = self:PlaceUnit(unitData, nil, inputValue, nil, true)

            if not newUnit or not sandboxUnitInfo.OverrideStats then
                return
            end
            newUnit:SetOverridedStats(sandboxUnitInfo.OverrideStats)
        else
            self.Maid.UnitPlacement = nil
        end
    end)
end

function SandboxPlayer.GetMockUnitData(self: Class, sandboxUnitInfo: SandboxUnitInfo)
    local trait = if Information.Traits:GetTraitInfo(sandboxUnitInfo.Trait) then sandboxUnitInfo.Trait else nil

    -- Validate Stat Potential values
    local statPotentialInfo = sandboxUnitInfo.StatPotential or {}

    for _, stat in { "Damage", "Range", "SPA" } do
        local potentialInfo = statPotentialInfo[stat] or {}
        local success, result = pcall(
            Information.StatPotential.GetStatValue,
            Information.StatPotential,
            stat,
            potentialInfo.Potential,
            potentialInfo.Range
        )
        if not success or not result then
            statPotentialInfo[stat] = Information.StatPotential:GetPotentialFromValue(stat, 0)
        end
    end

    -- Equipment
    local unitRarity = Information:GetAssetRarity(sandboxUnitInfo.Asset)
    local isEvolved = Information.Evolutions:IsEvolvedUnit(sandboxUnitInfo.Asset)
    local slotCount = Information.Equipment:GetTotalSlots(unitRarity, isEvolved)
    local equipmentData = {}

    if slotCount > 0 then
        for index = 1, slotCount do
            equipmentData[tostring(index)] = sandboxUnitInfo[`Equipment{index}`]
        end
    end

    return {
        Asset = sandboxUnitInfo.Asset,
        Equipped = true,

        Level = sandboxUnitInfo.Level or 1,
        MaxPlacements = sandboxUnitInfo.MaxPlacements,
        Shiny = sandboxUnitInfo.Shiny == true,
        Trait = trait,
        Ascension = sandboxUnitInfo.Ascension,
        EquipmentData = equipmentData,

        StatPotential = {
            Damage = {
                Potential = statPotentialInfo.Damage.Potential,
                Range = statPotentialInfo.Damage.Range
            },
            Range = {
                Potential = statPotentialInfo.Range.Potential,
                Range = statPotentialInfo.Range.Range
            },
            SPA = {
                Potential = statPotentialInfo.SPA.Potential,
                Range = statPotentialInfo.SPA.Range
            }
        }
    }
end

function SandboxPlayer.CanPlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?
): (boolean, string?)
    if self.GameClass:GetGamemode() ~= "Sandbox" then
        self:WarnWrongPlacementGamemode("Sandbox")
        return GamePlayerClass.CanPlaceUnit(self, unitData, unitId, placementCFrame, forcePlace)
    end

    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local unitName = unitData.Asset
    local placementStats = UnitUtils:GetUpgradeStats(unitName, 0) or {}
    if not forcePlace and placementStats.Unplaceable then
        return false, "Unplaceable"
    end

    local extraPlacementData = {
        Player = self.Player,
        GameID = self:GetGameID(),
        MapId = self.MapID
    }

    if not forcePlace and not UnitUtils:IsPlacementAllowed(unitName, placementCFrame, extraPlacementData) then
        return false, "InvalidPosition"
    end

    if not self:IsPlacementLimitAllowed(unitName, unitData) then
        return false, "MaxPlacement"
    end

    local canPlace, reason = self.GameClass.GameModifiers:CanPlaceUnit({
        Player = self.Player,
        UnitName = unitName,
        UnitID = unitId,
        PlacementCFrame = placementCFrame,
        GameID = self:GetGameID(),
        MapID = self.MapID
    })

    if not canPlace then
        return false, reason
    end
    return true
end

-- Override default GamePlayerClass.CreateUnit behavior
function SandboxPlayer.CreateUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    params: {}?
): UnitClass.Class
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local params = params or {}
    local dataCopy = table.clone(unitData)
    local skinName = self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    -- Traitless
    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
    dataCopy.Trait = if isTraitless then nil else dataCopy.Trait

    return UnitClass.new({
        Owner = self.Player,
        GamePlayerID = tostring(self.Replica.Id),
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,

        EquipmentData = unitData.EquipmentData,

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,
        GamePlayerClass = self :: {},

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = params.SelectedOnPlacement,
        CanRelocate = if params.CanRelocate ~= nil then params.CanRelocate else true,
        CanNeverRelocate = params.CanNeverRelocate,
        IsSubUnit = params.IsSubUnit
    })
end

-- Override default GamePlayerClass.IsPlacementLimitAllowed
function SandboxPlayer.IsPlacementLimitAllowed(self: Class, unitName: string, unitData: {}?): boolean
    if self.GameClass:GetGamemode() ~= "Sandbox" then
        self:WarnWrongPlacementGamemode("Sandbox")
        return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
    end
    local unitData = unitData or {}
    if unitData.MaxPlacements then
        local placementCount = self:GetUnitPlacementCount(unitName)
        local canPlace = placementCount < unitData.MaxPlacements
        if not canPlace then
            self.PlayerClass:SendWarning(`You've reached the max placements set for this unit!`)
        end
        return canPlace
    end
    return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
end

function SandboxPlayer.IsUnitAllowed(self: Class, unitName: string, unitData: Types.UnitData): boolean?
    local playerClass = self.PlayerClass
    local unitInfo = Information:GetAsset(unitName)
    if not unitInfo then
        return false
    end

    local hasObtained = playerClass:HasIndex("Unit", unitName)
        or playerClass:HasIndex("Unit", unitName, { Shiny = true })
    if hasObtained then
        return true
    end

    if unitInfo.Hidden and not Information:IsTestPlace() then
        return false
    end

    if Information:HasCommandAccess(self.Player) then
        return true
    end

    local hasObtained = playerClass:HasIndex("Unit", unitName)
        or playerClass:HasIndex("Unit", unitName, { Shiny = true })

    if hasObtained then
        return true
    end

    local unitUpdate = unitInfo.Update or 0
    return (unitUpdate + Information.SandboxUpdateOffset) <= Information.Update
end

-- function SandboxPlayer.IsUnitAllowed(self: Class, unitName: string, unitData:
-- Types.UnitData): boolean? local playerClass = self.PlayerClass local unitInfo =
-- Information:GetAsset(unitName) if not unitInfo then return end

--  local currentUpdate = Information.Update local isHidden = unitInfo.Hidden local
--  unitUpdate = unitInfo.Update or currentUpdate local hasObtained =
--  playerClass:HasIndex("Unit", unitName) or playerClass:HasIndex("Unit", unitName, {
--  Shiny = true })

--  if isHidden and not Information:IsTestPlace() then return false end

--  print('hasObtained', hasObtained, 'unitUpdate', unitUpdate, 'current update',
--  currentUpdate, 'sandbox offset', Information.SandboxUpdateOffset) return hasObtained
--  or (unitUpdate + Information.SandboxUpdateOffset) >= currentUpdate end

-- Override default GamePlayerClass.PlaceUnit behavior
function SandboxPlayer.PlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    selectedOnPlacement: boolean?,
    params: {}?
)
    if self.GameClass:GetGamemode() ~= "Sandbox" then
        self:WarnWrongPlacementGamemode("Sandbox")
        return GamePlayerClass.PlaceUnit(
            self,
            unitData,
            unitId,
            placementCFrame,
            forcePlace,
            selectedOnPlacement,
            params
        )
    end
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end
    local params = params or {}

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    if not self:IsUnitAllowed(unitName, unitData) then
        return nil, "You can't use this unit in sandbox yet!"
    end

    local canPlace, reason = self:CanPlaceUnit(unitData, unitId, placementCFrame, forcePlace)
    if not canPlace then
        return nil, reason
    end

    if unitId then
        local placementCost = self:GetPlacementCost(unitData)
        if not placementCost or not self:HasSufficientYen(placementCost) then
            return nil, "InsufficientYen"
        end
        self:RemoveYen(placementCost)
    end

    local newUnit = self:CreateUnit(unitData, unitId, placementCFrame, forcePlace, {
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = selectedOnPlacement
    })

    if params.AutoAbilities ~= nil then
        self.AutoAbilityOverrides[newUnit.ID] = params.AutoAbilities == true
    end

    self:AddGameUnit(newUnit, {
        Init = true,
        AutoUpgradeDisabled = params.AutoUpgradeDisabled
    })

    self.PlayerClass:IncrementQuestObjective("PlaceUnit", 1, {
        AssetName = unitName,
        Gamemode = self.GameClass:GetGamemode()
    })

    return newUnit
end

return SandboxPlayer
