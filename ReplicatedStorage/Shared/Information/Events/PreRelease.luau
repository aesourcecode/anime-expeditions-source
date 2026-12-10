local BaseEvent = require(script.Parent.QuestBase)

local totalTime = 48 * 60 * 60
local Event = {
    DataKey = script.Name,
    -- Hidden = true,
    HideFromMenu = true,

    Schedule = {
        {
            StartUpdate = 0,
            EndUpdate = 1
        }
    },

    -- Config
    RewardInterval = 120, -- Seconds
    BaseRewards = {
        { Asset = "Gem", Amount = 10 },
        { Asset = "Gold", Amount = 10 },

        { Asset = "TraitReroll", Amount = 1, Chance = 1 },
        { Asset = "StatReroll", Amount = 1, Chance = 2.5 },
        { Asset = "StatLock", Amount = 1, Chance = 3 }
    },

    Milestones = {
        { Time = 0.5 * 60 * 60, Reward = { Asset = "Gem", Amount = 500 } },
        { Time = 1 * 60 * 60, Reward = { Asset = "Gold", Amount = 1000 } },
        { Time = 2 * 60 * 60, Reward = { Asset = "Gem", Amount = 1000 } },
        { Time = 3.5 * 60 * 60, Reward = { Asset = "TraitReroll", Amount = 5 } },
        { Time = 5.5 * 60 * 60, Reward = { Asset = "SpriteRainbow", Amount = 3 } },
        { Time = 8 * 60 * 60, Reward = { Asset = "SwingArmsEmote", Amount = 1 } },
        { Time = 10 * 60 * 60, Reward = { Asset = "Gem", Amount = 2500 } },
        { Time = 12 * 60 * 60, Reward = { Asset = "Gold", Amount = 2500 } },
        { Time = 14 * 60 * 60, Reward = { Asset = "TraitReroll", Amount = 20 } },
        { Time = 16 * 60 * 60, Reward = { Asset = "TwoTails", Amount = 1 } },
        { Time = 18 * 60 * 60, Reward = { Asset = "Hinata", Amount = 1, Data = { Shiny = true } } },
        { Time = 24 * 60 * 60, Reward = { Asset = "EarlyAccessTitle", Amount = 1 } }
    }
}

Event.__index = BaseEvent
setmetatable(Event, Event)

return Event
