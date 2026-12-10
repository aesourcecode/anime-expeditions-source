local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UnitInventory = require(FusionPackage.Components.Menu.UnitInventory)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("UnitInventory", isEnabled)

local unitInventory = scope:Computed(function(use, scope: typeof(scope))
    if use(isEnabled) then
        return scope:UnitInventory({})
    end
end)
local screenGui = scope:ScreenGui({
    Name = "UnitInventory",
    DisplayOrder = scope:Switch(Shared.IsInGame)({
        [false] = 10,
        [true] = 20
    }),

    [Children] = unitInventory
})

scope:BindAction("EquipUnit", function(unitId: string, slotIndex: number?)
    Nodes.UNIT_EQUIP:FireServer(unitId, slotIndex)
end)
scope:BindAction("UnequipUnit", function(unitId: string)
    Nodes.UNIT_UNEQUIP:FireServer(unitId)
end)
scope:BindAction("FavoriteUnit", function(unitId: string)
    Nodes.UNIT_FAVORITE:FireServer(unitId)
end)
scope:BindAction("LockUnit", function(unitId: string)
    Nodes.UNIT_LOCK:FireServer(unitId)
end)
scope:BindAction("SellUnit", function(unitId: string)
    Nodes.UNIT_SELL:FireServer(unitId)
end)
scope:BindAction("UnequipAll", function(nonFarmsOnly: boolean)
    Nodes.UNIT_UNEQUIP_ALL:FireServer(nonFarmsOnly)
end)
scope:BindAction("ViewUnit", function(unitId: string)
    Nodes.VIEW_UNIT_FROM_ID:InvokeSelf(unitId)
end)
scope:BindAction("FeedUnit", function(unitId: string, ...)
    Nodes.UNIT_FEED:FireServer(unitId, ...)
end)
scope:BindAction("EquipUnitCosmetic", function(unitId: string, cosmeticType: string)
    Nodes.COSMETIC_EQUIP:FireServer(unitId, string.upper(cosmeticType))
end)
scope:BindAction("UnequipUnitCosmetic", function(unitId: string, cosmeticType: string)
    Nodes.COSMETIC_UNEQUIP:FireServer(unitId, string.upper(cosmeticType))
end)
scope:BindAction("SellUnits", function(...)
    Nodes.UNIT_SELL_TABLE:FireServer(...)
end)

scope:BindAction("LoadUnitTeam", function(...)
    Nodes.UNIT_LOAD_TEAM:FireServer(...)
end)
scope:BindAction("SaveUnitTeam", function(...)
    Nodes.UNIT_SAVE_TEAM:FireServer(...)
end)
scope:BindAction("EditUnitTeamSlot", function(index: number, edit: {})
    local responded = Nodes.UNIT_EDIT_TEAM_SLOT:Request(index, edit)
    responded:Timeout(10)
    return responded:Wait()
end)
scope:BindAction("RenameUnitTeam", function(...)
    local responded = Nodes.UNIT_RENAME_TEAM:Request(...)
    responded:Timeout(10)
    return responded:Wait()
end)

scope:BindAction("EquipEquipment", function(...)
    Nodes.EQUIPMENT_EQUIP:FireServer(...)
end)
scope:BindAction("UnequipEquipment", function(...)
    Nodes.EQUIPMENT_UNEQUIP:FireServer(...)
end)

scope:BindAction("EquipSkin", function(...)
    Nodes.SKIN_EQUIP:FireServer(...)
end)
scope:BindAction("SellSkin", function(...)
    Nodes.SKIN_SELL:FireServer(...)
end)
scope:BindAction("SellSkins", function(...)
    Nodes.SKIN_SELL_TABLE:FireServer(...)
end)

scope:BindAction("UnequipSkinFromUnitId", function(...)
    Nodes.SKIN_UNEQUIP_FROM_UNIT_ID:FireServer(...)
end)
scope:BindAction("UnequipSkinFromSkinId", function(...)
    Nodes.SKIN_UNEQUIP_FROM_SKIN_ID:FireServer(...)
end)

scope:BindAction("EquipAccessory", function(...)
    Nodes.ACCESSORY_EQUIP:FireServer(...)
end)
scope:BindAction("UnequipAccessoryFromUnitId", function(...)
    Nodes.ACCESSORY_UNEQUIP_FROM_UNIT_ID:FireServer(...)
end)
scope:BindAction("UnequipAccessoryFromAccessoryId", function(...)
    Nodes.ACCESSORY_UNEQUIP_FROM_ACCESSORY_ID:FireServer(...)
end)

scope:BindAction("Navigation_EquipEquipment", function()
    Nodes.TOGGLE_MENU:FireSelf("UnitInventory", true)
end)

local function selectSlotFromUnitId(unitId: string)
    local thread = coroutine.running()
    Nodes.TOGGLE_MENU:FireSelf("UnitInventory", true)

    if not peek(unitInventory) then
        local cleanup
        cleanup = scope:Observer(unitInventory):onChange(function()
            if peek(unitInventory) then
                coroutine.resume(thread)
                cleanup()
            end
        end)
        coroutine.yield(thread)
    end

    if unitId then
        task.defer(Actions.UnitInventory_SelectSlotFromUnitID, unitId)
    end
end

scope:BindAction("SelectSlotFromUnitID", selectSlotFromUnitId)
Nodes.SELECT_SLOT_FROM_UNIT_ID:Connect(selectSlotFromUnitId)
