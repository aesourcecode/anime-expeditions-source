local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.Base)

local Event = {
    DataKey = script.Name,
    Version = 1,
    Hidden = true,

    ProgressDisplay = "Progress",

    -- Config
    SpawnInterval = 30, -- boss spawns every x mins
    DespawnInterval = 5, -- staging area opens x mins before teleport

    -- Actions = { [1] = { Text = "View Boss Info", Action = "OpenMenu", Arguments =
    -- {"WorldBoss"}, } },

    -- Styling
    DisplayName = "World Boss",
    Descriptions = {
        [1] = {
            Text = "A mighty boss descends upon the lobby, threatening all who stand in its path."
        },
        [2] = {
            Text = "Every 30 minutes a staging area opens in the lobby — enter it before time runs out to be teleported into the boss fight and earn exclusive rewards.",
            Item = "SpriteWarning"
        }
    },
    Effects = {
        [1] = {
            Text = "Defeat the World Boss to earn exclusive rewards and event currency."
        }
    },

    Permanent = true,
    Schedule = {
        {
            StartUpdate = -2,
            EndUpdate = -1
        }
    },

    Gradient = Colors.Gradients.Purple,
    Label = "World Boss",
    LayoutOrder = 20
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
