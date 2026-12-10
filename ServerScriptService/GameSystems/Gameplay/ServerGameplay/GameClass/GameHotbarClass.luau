local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local defaultParameters = {
    PlacementAllowed = true
}

local GameHotbar = {}
GameHotbar.__index = GameHotbar

type GameHotbar = typeof(setmetatable(
    {} :: {
        ItemAdded: Signal.Signal<string, {}>,
        ItemRemoved: Signal.Signal<string>
    },
    GameHotbar
))
export type Class = GameHotbar & HotbarClass.Class
export type Parameters = HotbarClass.Parameters

local selectExpeditionTome: ((Class, string) -> ())? = nil
local selectEquipmentTome: ((Class, string) -> ())? = nil

function GameHotbar.configureTomeSelection(
    onExpeditionSelected: (Class, string) -> (),
    onEquipmentSelected: (Class, string) -> ()
)
    assert(type(onExpeditionSelected) == "function", "Expedition tome selection must be a function.")
    assert(type(onEquipmentSelected) == "function", "Equipment tome selection must be a function.")
    selectExpeditionTome = onExpeditionSelected
    selectEquipmentTome = onEquipmentSelected
end

function GameHotbar.new(player: Player, params: HotbarClass.Parameters?): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(HotbarClass.new(player, params) :: any, GameHotbar) :: Class
    setmetatable(GameHotbar, HotbarClass)

    self.ItemAdded = Signal.new()
    self.ItemRemoved = Signal.new()

    for i, v in self do
        if Signal:Is(v) then
            self.Maid:Add(v)
        end
    end

    return self
end

function GameHotbar.GetItem(self: Class, assetId: string): Types.AssetData
    local slotData = self:GetSlotDataFromAssetID(assetId) or {}
    return slotData.Data
end

function GameHotbar.AddItem(self: Class, assetData: Types.AssetData, amount: number?)
    local assetName = assetData and assetData.Asset
    assert(assetName, `No AssetName specified to add to {self.Player.Name}'s Game Inventory!`)

    local amount: number = amount or 1
    local assetId = HttpService:JSONEncode(assetData)
    if self:GetItem(assetId) then
        self:IncrementItemAmount(assetId, amount)

        self.ItemAdded:Fire(assetId, self:GetItem(assetId))
        return assetId, self:GetItem(assetId)
    end

    if self:IsFull() then
        return
    end

    local emptySlot = self:GetEmptyIndex()
    if emptySlot then
        self.Replica:Set({ "Slots", tostring(emptySlot) }, {
            ID = assetId,
            AssetType = Information:GetAssetType(assetName),
            PlacementLimit = 1,
            Data = assetData
        })
    end

    self.ItemAdded:Fire(assetId, assetData)
    return assetId, assetData
end

function GameHotbar.RemoveItem(self: Class, assetId: string)
    assert(assetId, `No ItemId specified to remove from {self.Player.Name}'s Game Inventory!`)

    local slotIndex = self:GetIndexFromAssetID(assetId)

    if not slotIndex then
        return false
    end

    self.Replica:Set({ "Slots", slotIndex }, nil)
    self.ItemRemoved:Fire(assetId)

    return true
end

function GameHotbar.IncrementItemAmount(self: Class, assetId: string, amount: number)
    local item = self:GetItem(assetId)
    if not item then
        return
    end

    local newAmount = (item.Amount or 1) + amount
    if newAmount <= 0 then
        self:RemoveItem(assetId)
    else
        local slotIndex = self:GetIndexFromAssetID(assetId)
        self.Replica:Set({ "Slots", slotIndex, "Data", "Amount" }, newAmount)
    end
end

function GameHotbar.RemoveSlotWithId(self: Class, assetId: string)
    local slotIndex = self:GetIndexFromAssetID(assetId)
    if not slotIndex then
        return
    end
    self:ClearSlot(slotIndex)
end

function GameHotbar.SetTeam(self: Class, team)
    local slots = {}
    for slotIndex, unitInfo in team do
        local data = TableUtils.Merge(unitInfo.Data or {}, {
            Asset = unitInfo.Asset,
            Trait = unitInfo.Trait,
            Level = Information.UnitLevelInfo.MaxLevel,
            EquipmentData = unitInfo.EquipmentData
        })

        slots[tostring(slotIndex)] = {
            ID = data.MockUnit and HttpService:JSONEncode(data) or nil,
            Data = data
        }
    end
    self.Replica:Set({ "Slots" }, slots)
end

--

function GameHotbar.HasItem(self: Class, assetId: string): boolean
    return self:GetIndexFromAssetID(assetId) ~= nil
end

function GameHotbar.ApplyExpeditionTome(self: Class, unit: UnitClass.Class, itemId: string, traitName: string)
    if not self:HasItem(itemId) then
        self.PlayerClass:SendWarning("You don't have that item anymore!")
        return false
    end
    self:IncrementItemAmount(itemId, -1)
    unit.Replica:Set({ "UnitData", "Trait" }, traitName)
    unit:UpdateBaseStats()
    unit:UpdateStats()
    unit:UpdatePassives()

    for _, cloneUnit in unit.Clones do
        cloneUnit.Replica:Set({ "UnitData", "Trait" }, traitName)
        cloneUnit:UpdateBaseStats()
        cloneUnit:UpdateStats()
        cloneUnit:UpdatePassives()
    end

    local unitName = unit:GetUnitName()
    local displayName = Information:GetAssetDisplayName(unitName)
    self.PlayerClass:SendSuccess(`Successfully applied {traitName} to {displayName}!`)
    return true
end

function GameHotbar.OnExpeditionTomeSelected(self: Class, itemId: string)
    assert(selectExpeditionTome, "Expedition tome selection has not been configured.")(self, itemId)
end

function GameHotbar.ApplyEquipmentTome(
    self: Class,
    unit: UnitClass.Class,
    itemId: string,
    equipmentData: {},
    freeIndex: number
)
    if not self:HasItem(itemId) then
        self.PlayerClass:SendWarning("You don't have that item anymore!")
        return false
    end
    self:IncrementItemAmount(itemId, -1)

    local equipment = equipmentData.Asset
    local equipmentDisplayName = Information:GetAssetDisplayName(equipment)
    local currentEquipment = unit:GetEquipmentData() or {}
    local newEquipmentData = table.clone(currentEquipment)
    newEquipmentData[tostring(freeIndex)] = equipmentData
    unit:SetEquipmentData(newEquipmentData)

    unit:UpdateBaseStats()
    unit:UpdateStats()
    unit:UpdatePassives()
    unit:UpdateAbilities()

    local unitName = unit:GetUnitName()
    local displayName = Information:GetAssetDisplayName(unitName)
    self.PlayerClass:SendSuccess(`Successfully applied {equipmentDisplayName} Equipment to {displayName}!`)
    return true
end

function GameHotbar.OnEquipmentTomeSelected(self: Class, itemId: string)
    assert(selectEquipmentTome, "Equipment tome selection has not been configured.")(self, itemId)
end

return GameHotbar
