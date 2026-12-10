local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local LobbyHotbars = {}

local Hotbar = {}

function Hotbar.GetCurrentHotbar(player: Player): HotbarClass.Class
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local gamePlayer = currentGame and currentGame.GamePlayers[player]
    local gameHotbar = gamePlayer and gamePlayer.HotbarClass
    return gameHotbar or LobbyHotbars[player]
end

function Hotbar.EquipUnit(player: Player, unitId: Types.UnitID, slotIndex: string?): boolean
    assert(not slotIndex or HotbarClass.IsSlotIndexValid(slotIndex), `invalid slotIndex {slotIndex}`)

    local hotbar = Hotbar.GetCurrentHotbar(player)
    if not hotbar:IsUnitManagementAllowed() then
        hotbar.PlayerClass:SendWarning("You cannot edit your team right now!")
        return
    end
    return hotbar:EquipUnit(unitId, slotIndex)
end

function Hotbar.UnequipUnit(player: Player, unitId: Types.UnitID): boolean
    local hotbar = Hotbar.GetCurrentHotbar(player)
    if not hotbar:IsUnitManagementAllowed() then
        hotbar.PlayerClass:SendWarning("You cannot edit your team right now!")
        return
    end
    return hotbar:UnequipFromAssetID(unitId)
end

function Hotbar.UnequipAll(player: Player, nonFarmsOnly: boolean?)
    local hotbar = Hotbar.GetCurrentHotbar(player)
    if not hotbar:IsUnitManagementAllowed() then
        hotbar.PlayerClass:SendWarning("You cannot edit your team right now!")
        return
    end
    return hotbar:UnequipAll(nonFarmsOnly)
end

function Hotbar.SwapSlots(player: Player, from: number, to: number)
    assert(HotbarClass.IsSlotIndexValid(from), `invalid slotIndex {from}`)
    assert(HotbarClass.IsSlotIndexValid(to), `invalid slotIndex {to}`)

    local hotbar = Hotbar.GetCurrentHotbar(player)
    if not hotbar:IsDragReorderAllowed() then
        hotbar.PlayerClass:SendWarning("You cannot edit your team right now!")
        return
    end

    return hotbar:SwapSlots(from, to)
end

-- SERVER ONLY
Nodes.PLAYER_CLASS_LOADED:IgnoreClient()
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
    local lobbyHotbar = HotbarClass.new(player, {
        UnitManagement = true,
        Priority = -1
    })
    lobbyHotbar:Initialize()
    LobbyHotbars[player] = lobbyHotbar

    playerClass.Maid:GiveTask(lobbyHotbar)
    lobbyHotbar.Maid:GiveTask(function()
        LobbyHotbars[player] = nil
    end)

    Nodes.PLAYER_LOBBY_HOTBAR_LOADED:FireSelf(player, lobbyHotbar)
end)

Nodes.PLAYER_GET_HOTBAR:IgnoreClient()
Nodes.PLAYER_GET_HOTBAR:Connect(Hotbar.GetCurrentHotbar)

-- SERVER / CLIENT
Nodes.HOTBAR_SLOT_EQUIP:Connect(Hotbar.EquipUnit)
Nodes.HOTBAR_SLOT_UNEQUIP:Connect(Hotbar.UnequipUnit)
Nodes.HOTBAR_SLOT_SWAP:Connect(Hotbar.SwapSlots)

Nodes.UNIT_EQUIP:Connect(Hotbar.EquipUnit)
Nodes.UNIT_UNEQUIP:Connect(Hotbar.UnequipUnit)
Nodes.UNIT_UNEQUIP_ALL:Connect(Hotbar.UnequipAll)
