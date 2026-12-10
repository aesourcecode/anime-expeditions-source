local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 0,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name, `{script.Name}_Daily` },
    Banner = script.Name,
    ShopKey = script.Name,
    BattlepassKey = script.Name,

    Boosts = {
        UnitUnevo = 25,
        UnitEvo = 50,
        SkinRare = 25,
        SkinEpic = 30,
        SkinLegendary = 40,
        MVP = 25
    },

    -- CurrencyPerFaction = CURRENCY_PER_FACTION, CurrencyFactionDescription =
    -- `Earn +{CURRENCY_PER_FACTION}x per Enemy Faction you challenge at once!`,

    QueueData = {
        MapName = "VillainInvasion",
        Gamemode = "VillainInvasion",
        ActName = "Act 1",
        Difficulty = "Hard",
        Factions = { "Tartaros" },
        Type = "Event"
    },

    -- Styling
    DisplayName = "Villain Invasion",
    Frame = "Crow",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "The Villains are invading! Fend off against multiple paths at once, collect Crow Relics and take on the final Villain, Crow!"
        }
    },

    Schedule = {
        {
            StartUpdate = 0.5,
            EndUpdate = 2
        }
    },

    BackgroundImage = Images.Thumbnails.Itachi,
    Gradient = Colors.Gradients.BrightRed,
    Label = "Major Event",
    HideQuests = true,
    LayoutOrder = -5
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetCurrencyPerFaction(mode: string)
    if mode == "Infinite" then
        return 35
    end
    return 50
end

function Event:GetCurrencyFactionDescription(mode: string)
    local amount = self:GetCurrencyPerFaction(mode)
    return `Earn +{amount}x per Enemy Faction you challenge at once!`
end

-- function Event:IsBannerVisible(playerData: {}?) return false end

return Event
