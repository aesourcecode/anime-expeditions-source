local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local BaseEvent = require(script.Parent.WeekendBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    -- Styling
    DisplayName = "Weekend Surge",
    Frame = "Outlined",
    Descriptions = {
        [1] = {
            Text = "A surge of momentum sweeps across the battlefield, pushing every challenge toward even greater rewards."
        },
        [2] = {
            Text = "During this event, conquering Challenges yields double the usual rewards, helping you grow stronger and climb faster than ever.",
            Item = "TraitReroll"
        }
    },
    Effects = {
        [1] = {
            Text = "Earn +100% Challenge rewards and +100% Battlepass EXP during the weekend!"
        }
    },
    AllowedChallengeTypes = {
        "Regular",
        "Daily"
    },
    Boosts = {
        ChallengeRewardBoost = 100,
        BattlepassEXPBoost = 100
    },
    BlacklistedAssets = {
        PlayerEXP = true,
        UnitEXP = true
    },

    Schedule = {},

    MapName = "FairyKingForest",
    Unit = "HinataEVO",
    Gradient = Colors.Gradients.Rainbow,
    Label = "Weekend Event",
    LayoutOrder = 12
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetBuffedRewardEntries(rewardEntries: { Types.RewardEntry }): { Types.RewardEntry }
    local blacklistedAssets = self.BlacklistedAssets or {}
    local multiplier = 1 + (self.Boosts.ChallengeRewardBoost / 100)

    for index, rewardEntry in rewardEntries do
        if blacklistedAssets[rewardEntry.Asset] then
            continue
        end

        local modifiedEntry = TableUtils.Copy(rewardEntry, true)
        modifiedEntry.Amount *= multiplier
        modifiedEntry.Buffed = true
        rewardEntries[index] = modifiedEntry
    end
    return rewardEntries
end

return Event
