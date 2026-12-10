local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local GameHotbarClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameHotbarClass)

local DefaultParameters = {
    PlacementAllowed = true,
    SlotDraggingEnabled = false,
    SlotLevels = {}
}

local HalloweenTrickHotbar = {}
HalloweenTrickHotbar.__index = HalloweenTrickHotbar

type HalloweenTrickHotbar = typeof(setmetatable(
    {} :: {
        TeamMode: string?
    },
    HalloweenTrickHotbar
))
export type Class = HalloweenTrickHotbar & GameHotbarClass.Class

function HalloweenTrickHotbar.new(player: Player, params: HotbarClass.Parameters?): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(DefaultParameters, params or {})
    local self = setmetatable(GameHotbarClass.new(player, params) :: any, HalloweenTrickHotbar) :: Class
    setmetatable(HalloweenTrickHotbar, GameHotbarClass)
    return self
end

-- The gamemode sets the team through SetTeamMode, so do not LoadTeam here. Only Own
-- follows equip/unequip, which keeps the preset slots out of reach of team edits.
function HalloweenTrickHotbar.Initialize(self: Class)
    self.Replica:Subscribe(self.Player)

    self.Maid:GiveTask(self.PlayerClass.UnitEquipped:Connect(function(assetId: string, slotIndex: number)
        if self.TeamMode == "Own" then
            self:SetSlot(slotIndex, assetId)
        end
    end))
    self.Maid:GiveTask(self.PlayerClass.UnitUnequipped:Connect(function(assetId: string, slotIndex: number)
        if self.TeamMode == "Own" then
            self:ClearSlot(slotIndex)
        end
    end))
end

function HalloweenTrickHotbar.SetTeamMode(self: Class, teamMode: string)
    self.TeamMode = teamMode
end

-- Pre-start: allow Units / inventory even on Preset. After Active: Own only.
function HalloweenTrickHotbar.SetUnitManagement(self: Class, isAllowed: boolean)
    local gameClass = self.Parameters and self.Parameters.GameClass
    local gameActive = gameClass ~= nil and gameClass:IsActive()
    if gameActive then
        self.Replica:Set({ "UnitManagement" }, isAllowed and self.TeamMode == "Own")
        return
    end
    self.Replica:Set({ "UnitManagement" }, isAllowed)
end

return HalloweenTrickHotbar
