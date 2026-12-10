local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local BannerInfo = {}
BannerInfo.Odds = require(script.Odds)

BannerInfo.Styling = require(script.BannerStyling)
BannerInfo.Milestones = require(script.BannerMilestones)

BannerInfo.BaseShinyChance = 1
BannerInfo.BannerShinyEventMinimumRarity = "Mythic"
BannerInfo.BaseTraitChance = 0.75
BannerInfo.SummonMaxLimit = 50
BannerInfo.LevelRequirements = {
    Secret = 10
}

-- can also be part of specific banner info if not set then this value is used
BannerInfo.BoostableRarities = { "Legendary", "Mythic" }
BannerInfo.LuckDonorRarities = { "Rare", "Epic" }

BannerInfo.Banners = {
    Standard = {
        Currency = "Gem",
        Cost = 50,
        LayoutOrder = 10,

        Discount = true,
        LuckBoostAllowed = true,
        ShinyBoostAllowed = true,

        Offset = 1,
        RefreshTime = 30 * 60, --30 * 60,
        Init = true,

        Rates = {
            Rare = { Chance = 74.68 },
            Epic = { Chance = 15.06 },
            Legendary = { Chance = 10 },
            Mythic = { Chance = 0.25, Amount = 3 },
            Secret = { Chance = 0.01, Amount = 1 }
        },

        Pity = {
            Legendary = 50,
            Mythic = 400,
            Secret = 10000
        },

        FeaturedRarity = {
            Mythic = true
        },

        Styling = BannerInfo.Styling.Standard
    },

    Mini = {
        Currency = "Gem",
        Cost = 50,
        LayoutOrder = 20,

        Discount = true,
        LuckBoostAllowed = true,
        ShinyBoostAllowed = true,

        Offset = 2,
        RefreshTime = 15 * 60, --15 * 60,
        Init = true,

        Rates = {
            Rare = { Chance = 74.68 },
            Epic = { Chance = 15.06 },
            Legendary = { Chance = 10 },
            Mythic = { Chance = 0.25, Amount = 1 }
        },

        Pity = {
            Legendary = 50,
            Mythic = 400
            -- Secret = 10000,
        },

        Styling = BannerInfo.Styling.Mini
    },

    NewPlayerEvent = {
        Currency = "BeginnerTicket",
        Cost = 1,
        LayoutOrder = 5,

        Discount = false,
        LuckBoostAllowed = true,
        ShinyBoostAllowed = true,

        Offset = 3,
        Event = true,

        Rates = {
            Rare = { Chance = 85 },
            Epic = { Chance = 10 },
            Legendary = { Chance = 4.9 },
            Mythic = { Chance = 0.1 }
        },

        Pity = {
            Legendary = 20,
            Mythic = 50
        },

        Filter = function(unitName: string, unitInfo: {})
            local summonable = unitInfo.Summonable or {}
            return table.find(summonable, "Standard") and unitInfo.Update == 0
        end,

        Styling = BannerInfo.Styling.NewPlayerEvent
    },

    BeniBossRushBanner = {
        Currency = "BeniBossRushToken",
        Cost = 100,
        LayoutOrder = 5,
        Init = true,
        Hidden = true,

        Discount = false,
        LuckBoostAllowed = true,
        ShinyBoostAllowed = true,
        SkipSummonCutscene = true,

        Rates = {
            Legendary = { Chance = 99.75 },
            Secret = { Chance = 0.25, Amount = 1 }
        },
        ForcedPool = {
            Legendary = {
                [1] = {
                    Asset = "BeniBossRushBannerReward",
                    Chance = 100
                }
            },
            Secret = {
                [1] = {
                    Asset = "Benimaru",
                    Chance = 100
                }
            }
        },
        SummonMilestones = BannerInfo.Milestones.BeniBossRushBanner,

        Pity = {
            Secret = 300
        },

        Styling = BannerInfo.Styling.BeniBossRushBanner
    }
}

--[[
local ConfigService = game:GetService("ConfigService") local config =
ConfigService:GetConfigAsync() local BANNER_STANDARD_FORCED = "BANNER_STANDARD_FORCED"
local BANNER_STANDARD_FORCED = config:GetValue(BANNER_STANDARD_FORCED)
]]

--[[
    Forced/Boosted banners are NOT configured here - BannerClass reads them from
    ConfigService (dynamic config), keys `BANNER_<BannerId>_FORCED` and
    `BANNER_<BannerId>_BOOSTED` (e.g. BANNER_Standard_BOOSTED).

    Value shapes (note the field is `Assets`, and `EndTime` is required):

    BANNER_Standard_FORCED = {
        EndTime = 1769424537,
        Assets = {
            "Gabimaru"
        }
    }

    BANNER_Standard_BOOSTED = {
        -- percent chance for each asset to get moved to the top of the pool
        Chance = 20,
        EndTime = 1769424537,
        Assets = {
            "Gabimaru",
            "Frieren",
        }
    }
]]

-- Applies "luck" to the passed banner rates: boostable rarities are multiplied by (1 +
-- luck), the added chance is taken from the donor rarities, and every other rarity keeps
-- its chance
function BannerInfo:ApplyLuckToRates(
    rates: { [string]: number },
    luck: number,
    boostableRarities: { string }?,
    donorRarities: { string }?
)
    local boostableRarities = boostableRarities or self.BoostableRarities
    local donorRarities = donorRarities or self.LuckDonorRarities
    local output = TableUtils.Copy(rates, true)

    local totalChance = 0
    for _, rateInfo in output do
        totalChance += rateInfo.Chance
    end
    if totalChance <= 0 then
        return output
    end
    for _, rateInfo in output do
        rateInfo.Chance *= 100 / totalChance
    end

    local addedChance = 0
    local donorChance = 0
    for rarity, rateInfo in output do
        if table.find(boostableRarities, rarity) then
            addedChance += rateInfo.Chance * luck
        elseif table.find(donorRarities, rarity) then
            donorChance += rateInfo.Chance
        end
    end
    if addedChance <= 0 or donorChance <= addedChance then
        return output
    end

    for rarity, rateInfo in output do
        if table.find(boostableRarities, rarity) then
            rateInfo.Chance *= (1 + luck)
        elseif table.find(donorRarities, rarity) then
            rateInfo.Chance -= addedChance * rateInfo.Chance / donorChance
        end
    end
    return output
end

return BannerInfo
