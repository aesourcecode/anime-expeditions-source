local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitTrials = require(ReplicatedStorage.Shared.Information.UnitTrials)

local defaultParameters = {
    PlacementAllowed = true,
    SlotLevels = {}
}

local TrialHotbar = {}
TrialHotbar.__index = TrialHotbar

type TrialHotbar = typeof(setmetatable(
    {} :: {
        TrialInfo: UnitTrials.TrialInfo
    },
    TrialHotbar
))
export type Class = TrialHotbar & HotbarClass.Class

function TrialHotbar.new(player: Player, params: HotbarClass.Parameters?): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(HotbarClass.new(player, params) :: any, TrialHotbar) :: Class
    setmetatable(TrialHotbar, HotbarClass)

    return self
end

function TrialHotbar.Initialize(self: Class)
    self:SetTrial(self.Parameters.GameClass:GetTrialInfo())
    self.Replica:Subscribe(self.Player)

    self.Maid:GiveTask(self.PlayerClass.UnitEquipped:Connect(function(assetId: string, slotIndex: number)
        if not self:ShouldUnitManage() and not self.TrialInfo.FillEmptySlots then
            return
        end

        local slotData = self:GetSlotData(slotIndex) or {}
        if slotData.Data then
            return
        end

        self:SetSlot(slotIndex, assetId)
    end))
    self.Maid:GiveTask(self.PlayerClass.UnitUnequipped:Connect(function(assetId: string, slotIndex: number)
        if not self:ShouldUnitManage() and not self.TrialInfo.FillEmptySlots then
            return
        end

        local slotData = self:GetSlotData(slotIndex) or {}
        if slotData.Data then
            return
        end

        self:ClearSlot(slotIndex)
    end))
end

function TrialHotbar.GetTrialUnitData(self: Class, unitInfo: UnitTrials.TrialUnitInfo): Types.UnitData?
    local asset = unitInfo.Asset
    if not asset then
        return
    end

    local data
    if unitInfo.UseOwnedUnit then
        local candidates = {}
        for id, ownedData in self.PlayerClass:Get({ "UnitData" }) or {} do
            if ownedData.Asset == asset then
                table.insert(candidates, id)
            end
        end
        table.sort(candidates)
        local owned = candidates[1] and self.PlayerClass:GetUnitData(candidates[1])
        assert(owned, `Required trial unit {asset} is no longer owned`)
        data = TableUtils.Copy(owned, true)
        data.EquipmentData = TableUtils.Copy(self.PlayerClass:GetUnitEquipmentData(owned) or {}, true)
        data.Equipment = nil
    else
        data = {
            Asset = asset,
            Trait = unitInfo.Trait,
            SkinName = unitInfo.Skin,
            Level = Information.UnitLevelInfo.MaxLevel,
            EquipmentData = TableUtils.Copy(unitInfo.EquipmentData or {}, true)
        }
    end

    for slot, equipmentName in unitInfo.TrialEquipment or {} do
        local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
        assert(equipmentInfo, `Trial equipment {equipmentName} is not configured`)
        data.EquipmentData[tostring(slot)] = self.PlayerClass:GetEquipmentDataTemplate(
            equipmentName,
            equipmentInfo,
            self.TrialInfo.TrialEquipmentQuality
        )
    end
    return data
end

function TrialHotbar.UpdateTrialTeamData(self: Class)
    local output = {}
    local teamPreset = self.TrialInfo.TeamPreset

    if self:ShouldUnitManage() then
        HotbarClass.Reset(self)
        return
    end

    for slotIndex = 1, self:GetMaxSlots() do
        local unitInfo = teamPreset[tostring(slotIndex)] or teamPreset[slotIndex] or {}
        local unitData = self:GetTrialUnitData(unitInfo)
        local slotKey = tostring(slotIndex)
        if unitData then
            output[slotKey] = { Data = unitData }
            continue
        end

        if self.TrialInfo.FillEmptySlots then
            local unitId = self.PlayerClass:GetHotbarUnit(slotKey)

            output[slotKey] = {
                ID = unitId,
                AssetType = "Unit"
            }
        end
    end
    self.Replica:Set({ "Slots" }, output)
    return output
end

function TrialHotbar.SetTrial(self: Class, trialInfo: UnitTrials.TrialInfo)
    self.TrialInfo = trialInfo
    self:UpdateTrialTeamData()
    self:SetUnitManagement(self.Parameters.UnitManagement == true)
end

function TrialHotbar.Reset(self: Class)
    self:UpdateTrialTeamData()
end

-- Whether to force set unit management depending on team preset Also determines whether
-- to load hotbar slots or not
function TrialHotbar.ShouldUnitManage(self: Class): boolean
    local teamPreset = self.TrialInfo.TeamPreset
    -- keys are STRING KEYS. do not treat the index as a number, it is a string. { ["1"] =
    -- {data} }
    if not teamPreset or next(teamPreset) == nil then
        return true
    end
    return false
end

function TrialHotbar.SetUnitManagement(self: Class, isAllowed: boolean)
    if self:ShouldUnitManage() then
        return HotbarClass.SetUnitManagement(self, isAllowed)
    end
    self.Replica:Set({ "UnitManagement" }, false)
end

return TrialHotbar
