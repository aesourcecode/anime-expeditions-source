local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local replicaToken = ReplicaService.Token("HotbarData")

local defaultParameters = {
    MaxSlots = Information.MaxHotbarSlots,
    SlotLevels = Information.PlayerLevelInfo.SlotLevels,
    PlacementAllowed = false,
    SlotDraggingEnabled = false,
    UnitManagement = false,
    HideHitboxIndicator = false,
    HideRangeIndicator = false
}
export type Parameters = typeof(defaultParameters)
export type SlotIndex = number | string
export type SlotData = {
    ID: Types.AssetID?,
    Data: Types.AssetData?
}

local HotbarClass = {}
HotbarClass.__index = HotbarClass

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Player: Player,
        Priority: number?,
        PlayerClass: PlayerClass.Class,
        UnitAdded: Signal.Signal<string>,
        UnitRemoved: Signal.Signal<string>,
        Maid: Maid.Class
    },
    HotbarClass
))

function HotbarClass.new(player: Player, params: Parameters?)
    local params: Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                MaxSlots = params.MaxSlots,
                SlotLevels = params.SlotLevels,
                PlacementAllowed = params.PlacementAllowed,
                SlotDraggingEnabled = params.SlotDraggingEnabled,
                UnitManagement = params.UnitManagement,
                HideHitboxIndicator = params.HideHitboxIndicator,
                HideRangeIndicator = params.HideRangeIndicator,

                Slots = {},
                Priority = params.Priority or 0
            }
        }),

        Player = player,
        PlayerClass = PlayerClasses[player],
        Parameters = params,

        UnitAdded = Signal.new(),
        UnitRemoved = Signal.new(),
        Maid = Maid.new()
    }, HotbarClass)

    self.Maid:GiveTask(self.UnitAdded)
    self.Maid:GiveTask(self.UnitRemoved)

    -- Requests
    self.Replica.OnServerEvent:Connect(function(requestingPlayer: Player, requestName: string, ...)
        if requestingPlayer ~= player then
            return
        end
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown inventory request: {requestName}`)
            return
        end
        self[index](self, ...)
    end)

    return self
end

function HotbarClass.Initialize(self: Class)
    self:LoadTeam()
    self.Replica:Subscribe(self.Player)

    self.Maid:GiveTask(self.PlayerClass.UnitEquipped:Connect(function(assetId: string, slotIndex: number)
        self:SetSlot(slotIndex, assetId)
    end))
    self.Maid:GiveTask(self.PlayerClass.UnitUnequipped:Connect(function(assetId: string, slotIndex: number)
        self:ClearSlot(slotIndex)
    end))
end

function HotbarClass.LoadTeam(self: Class)
    for slotIndex, assetId in self.PlayerClass:GetHotbarData() do
        self:SetSlot(slotIndex, assetId)
    end
end

function HotbarClass.GetSlots(self: Class): { [string]: SlotData }
    return self.Replica.Data.Slots
end

function HotbarClass.GetMaxSlots(self: Class): number
    return self.Replica.Data.MaxSlots
end

function HotbarClass.GetSlotData(self: Class, slotIndex: SlotIndex): SlotData
    local hotbarSlots = self.Replica.Data.Slots
    local slotData = hotbarSlots[tostring(slotIndex)]
    return slotData
end

function HotbarClass.GetSlotDataFromAssetID(self: Class, assetId: Types.AssetID): SlotData
    local slotIndex = self:GetIndexFromAssetID(assetId)
    return self:GetSlotData(slotIndex)
end

function HotbarClass.GetAssetDataFromSlotIndex(self: Class, slotIndex: SlotIndex): Types.AssetData?
    local slotData = self:GetSlotData(slotIndex) or {}
    if slotData.ID then
        return self.PlayerClass:GetUnitData(slotData.ID) or slotData.Data
    end
    return slotData.Data
end

function HotbarClass.GetAssetDataFromAssetID(self: Class, assetId: Types.AssetID): Types.AssetData?
    local slotIndex = self:GetIndexFromAssetID(assetId)
    return self:GetAssetDataFromSlotIndex(slotIndex) or {}
end

function HotbarClass.GetAssetIDFromSlotIndex(self: Class, slotIndex: SlotIndex): Types.AssetID?
    local slotData = self:GetSlotData(slotIndex) or {}
    return slotData.ID
end

function HotbarClass.GetIndexFromAssetID(self: Class, assetId: Types.AssetID): string?
    local hotbarSlots = self:GetSlots()
    local maxSlots = self:GetMaxSlots()

    for index = 1, maxSlots do
        local slotIndex = tostring(index)
        local slotData = hotbarSlots[slotIndex] or {}
        local slotUnitId = slotData.ID

        if slotUnitId and slotUnitId == assetId then
            return slotIndex
        end
    end
    return nil
end

function HotbarClass.SetSlot(self: Class, slotIndex: SlotIndex, assetId: string)
    self.Replica:Set({ "Slots", tostring(slotIndex) }, {
        ID = assetId,
        AssetType = "Unit"
    })
    self.UnitAdded:Fire(assetId)
end

function HotbarClass.ClearSlot(self: Class, slotIndex: SlotIndex)
    local oldUnitId = self:GetAssetIDFromSlotIndex(slotIndex)
    if oldUnitId then
        self.Replica:Set({ "Slots", tostring(slotIndex) }, nil)
        self.UnitRemoved:Fire(oldUnitId)
    end
end

function HotbarClass.SetMaxSlots(self: Class, maxSlots: number)
    self.Replica:Set({ "MaxSlots" }, maxSlots)
end

function HotbarClass.SetSlotValue(self: Class, slotIndex: SlotIndex, name: string, value: any)
    self.Replica:Set({ "Slots", tostring(slotIndex), name }, value)
end

function HotbarClass.SetUnitManagement(self: Class, isAllowed: boolean)
    self.Replica:Set({ "UnitManagement" }, isAllowed)
end

function HotbarClass.IsDragReorderAllowed(self: Class): boolean
    return self:IsUnitManagementAllowed() or self.Replica.Data.SlotDraggingEnabled
end

function HotbarClass.IsUnitManagementAllowed(self: Class): boolean
    return self.Replica.Data.UnitManagement
end

function HotbarClass.GetEmptyIndex(self: Class): SlotIndex?
    local maxSlots = self:GetMaxSlots()
    for slotIndex = 1, maxSlots do
        if not self:GetSlotData(slotIndex) then
            return slotIndex
        end
    end
end

function HotbarClass.IsFull(self: Class): boolean?
    return self:GetEmptyIndex() == nil
end

function HotbarClass.IsAssetEquipped(self: Class, assetName: string): boolean
    local assetType = Information:GetAssetType(assetName)
    local hotbarSlots = self:GetSlots()
    local maxSlots = self:GetMaxSlots()

    for index = 1, maxSlots do
        local slotIndex = tostring(index)
        local slotData = hotbarSlots[slotIndex] or {}
        local slotUnitId = slotData.ID
        if not slotUnitId then
            continue
        end

        if assetType == "Unit" then
            local unitName = self.PlayerClass:GetUnitName(slotUnitId)
            if unitName == assetName then
                return true
            end
        elseif assetType == "Skin" then
            local skinData = self.PlayerClass:GetUnitEquippedSkinData(slotUnitId) or {}
            if skinData.Asset == assetName then
                return true
            end
        end
    end
    return false
end

function HotbarClass.EquipUnit(self: Class, assetId: string, slotIndex: SlotIndex?): boolean?
    local oldUnitId = self:GetAssetIDFromSlotIndex(slotIndex)
    if assetId == oldUnitId then
        return
    end

    local equippedIndex = self.PlayerClass:EquipUnit(assetId, slotIndex)
    return equippedIndex ~= nil
end

function HotbarClass.UnequipFromAssetID(self: Class, assetId: string): boolean
    local slotIndex = self:GetIndexFromAssetID(assetId)
    if not slotIndex then
        return
    end

    local success = self.PlayerClass:UnequipUnit(assetId)
    return success
end

function HotbarClass.UnequipFromIndex(self: Class, slotIndex: SlotIndex): boolean?
    local assetId = self:GetAssetIDFromSlotIndex(slotIndex)
    if assetId then
        return self:UnequipFromAssetID(assetId)
    end
end

function HotbarClass.UnequipAll(self: Class, nonFarmsOnly: boolean?)
    local maxSlots = self:GetMaxSlots()

    for slotIndex = 1, maxSlots do
        if not self:GetSlotData(slotIndex) then
            continue
        end

        if nonFarmsOnly then
            local assetId = self:GetAssetIDFromSlotIndex(slotIndex)
            local unitInfo = self.PlayerClass:GetUnitInfo(assetId) or {}
            if unitInfo.Element == "Farm" then
                continue
            end
        end
        self:UnequipFromIndex(slotIndex)
    end
end

function HotbarClass.SwapSlots(self: Class, from: number, to: number)
    local fromUnitId = self:GetAssetIDFromSlotIndex(tostring(from))
    local toUnitId = self:GetAssetIDFromSlotIndex(tostring(to))
    if not fromUnitId and not toUnitId then
        return
    end

    if fromUnitId then
        self:UnequipFromAssetID(fromUnitId)
    end
    if toUnitId then
        self:UnequipFromAssetID(toUnitId)
    end

    if fromUnitId then
        self:EquipUnit(fromUnitId, tostring(to))
    end
    if toUnitId then
        self:EquipUnit(toUnitId, tostring(from))
    end
end

-- Clears all slots and reloads team
function HotbarClass.Reset(self: Class)
    self.Replica:Set({ "Slots" }, {})
    self:LoadTeam()
end

function HotbarClass.Request_SelectSlot(self: Class, slotIndex: SlotIndex, ...)
    assert(HotbarClass.IsSlotIndexValid(slotIndex), `invalid slotIndex {slotIndex}`)

    local slotData = self:GetSlotData(slotIndex) or {}
    local assetId = self:GetAssetIDFromSlotIndex(slotIndex)

    local assetData = slotData.Data or {}
    local selectId = assetData.Asset or assetId
    local selectIndex = `On{selectId}Selected`

    -- if self[selectIndex] and not self.PlayerClass:Debounce("HotbarSelectSlot",
    -- math.max(self.Player:GetNetworkPing(), 0.1) or 0.05) then return end

    self.Maid.Selection = nil
    self.Maid.SelectionCancel = nil

    if self[selectIndex] then
        self[selectIndex](self, assetId, ...)
    end
end

function HotbarClass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

-- Shared
function HotbarClass.IsSlotIndexValid(slotIndex: SlotIndex): boolean
    local slotIndex = tonumber(slotIndex)
    if typeof(slotIndex) ~= "number" then
        return false
    end
    if not Utils:VerifyNumber(slotIndex, nil, nil, true) then
        return false
    end
    return true
end

return HotbarClass
