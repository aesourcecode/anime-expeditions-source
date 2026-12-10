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

local TutorialHotbar = {}
TutorialHotbar.__index = TutorialHotbar

type TutorialHotbar = typeof(setmetatable({} :: {}, TutorialHotbar))
export type Class = TutorialHotbar & GameHotbarClass.Class

function TutorialHotbar.new(player: Player, params: HotbarClass.Parameters?): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(DefaultParameters, params or {})
    local self = setmetatable(GameHotbarClass.new(player, params) :: any, TutorialHotbar) :: Class
    setmetatable(TutorialHotbar, GameHotbarClass)
    return self
end

-- The gamemode sets a loaned team, so the saved team is never loaded or followed.
function TutorialHotbar.Initialize(self: Class)
    self.Replica:Subscribe(self.Player)
end

function TutorialHotbar.SetUnitManagement(self: Class, isAllowed: boolean)
    self.Replica:Set({ "UnitManagement" }, false)
end

return TutorialHotbar
