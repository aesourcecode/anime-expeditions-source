local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",

    QuestCategories = { script.Name },

    -- Actions = { [1] = { Text = "View Gamemode", Action = "ViewGamemode", Arguments =
    -- {"Expedition", "SchoolGroundsExpedition"}, }, },

    QueueData = {
        Event = "MASTRR",
        Gamemode = "Expedition",
        MapName = "WestCityExpedition",

        Difficulty = "Hard",

        DifficultyLevel = 3,
        MaxPlayers = 4,

        GameModifiers = {
            NoFarms = true,
            Traitless = true,

            ExpeditionCardsDisabled = true,
            NoResearchTree = true,
            NoAnvils = true,
            NoTomes = true,
            NoRepair = true
        }
    },

    -- Styling
    Unit = "GohanEVO",
    Skin = "GohanMangaSkin",

    DisplayName = "M.A.S.T.R.R: Beyond Pain",
    Frame = "Ink",
    Layout = script.Name,
    Content = script.Name,
    Background = "ShenronEvent",
    Descriptions = {
        [1] = {
            Text = "The mystic energies deep within Expedition are surging out of control, awakening a latent, lost variant hidden within your units."
        },
        [2] = {
            Text = "They offer an opportunity: No Money units, All Skulls, no Stat Anvils, no Tomes, no Research Tree, and no Repairing. Clear the first Boss node of the map to win. The M.A.S.T.R.R challenge, will you prevail?"
        },
        [3] = {
            Text = "The lands have chosen their first champion. Complete the M.A.S.T.R.R: Beyond Pain achievement to obtain the first reward: the exclusive Prodigy (Manga) skin."
        }
    },

    Schedule = {
        {
            StartUpdate = 0,
            EndUpdate = 1
        },
        {
            StartUpdate = 1,
            EndUpdate = 2
        }
    },

    MapName = "WestCityExpedition",

    Gradient = Colors.Gradients.White,
    Label = "Limited Event",
    LayoutOrder = 12
}
Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
