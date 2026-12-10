-- 5.0 Halloween UI previews (Claude, 2026-10-28). Mock data only, taken from docs/5.0
-- specs; placeholder numbers.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Images = require(Package.Images)

local Mock = {}

-- Wandering Trader: one player's rolled shop for this rotation (personal stock, gem
-- prices).
const MYTHIC_PRICE = 5000
const SECRET_PRICE = 7500

local function shards(asset: string, offered: number, owned: number, needed: number, price: number)
    return { Name = asset, Price = price, Stock = offered, Shards = { Owned = owned, Needed = needed } }
end

Mock.TraderShopData = {
    WanderingTrader = {
        Shops = {
            Units = {
                Name = "Units",
                Index = 1,
                Currency = "Gem",
                Items = {
                    shards("GrimmjowEVO", 2, 1, 4, MYTHIC_PRICE),
                    shards("ItachiEVO", 1, 3, 6, SECRET_PRICE),
                    shards("HarribelEVO", 1, 0, 4, MYTHIC_PRICE)
                }
            },
            Items = {
                Name = "Items",
                Index = 2,
                Currency = "Gem",
                Items = {
                    { Name = "GrimmjowEquipment", Price = SECRET_PRICE, Stock = 1 },
                    { Name = "JudarEVOItem", Price = MYTHIC_PRICE, Stock = 1 },
                    { Name = "ZerefEquipment", Price = SECRET_PRICE, Stock = 1 },
                    { Name = "WeatherEVOItem", Price = MYTHIC_PRICE, Stock = 1 },
                    { Name = "SinbadEVOItem", Price = SECRET_PRICE, Stock = 1 }
                }
            },
            Resources = {
                Name = "Resources",
                Index = 3,
                Currency = "Gem",
                Items = {
                    { Name = "TraitReroll", Price = 50, Stock = 50 },
                    { Name = "StatReroll", Price = 50, Stock = 50 },
                    { Name = "EquipmentReroll", Price = 50, Stock = 50 },
                    { Name = "StatLock", Price = 75, Stock = 50 },
                    { Name = "EquipmentLock", Price = 75, Stock = 50 },
                    { Name = "SpriteGrey", Price = 15, Stock = 150 },
                    { Name = "SpriteRainbow", Price = 1500, Stock = 3 }
                }
            },
            Cosmetics = {
                Name = "Cosmetics",
                Index = 4,
                Currency = "Gem",
                Items = {
                    { Name = "GrimmjowVillain", Price = 3000, Stock = 1 },
                    { Name = "ItachiVillain", Price = 3000, Stock = 1 },
                    { Name = "OrangeJusticeEmote", Price = 1500, Stock = 1 }
                }
            }
        }
    }
}

-- Purchases this rotation: Harribel's shard, Weather's evo item and all Rainbow Sprites
-- are sold out.
Mock.TraderPlayerData = {
    ShopData = {
        PurchaseHistory = {
            WanderingTrader = {
                Units = { HarribelEVO = 1 },
                Items = { WeatherEVOItem = 1 },
                Resources = { TraitReroll = 12, SpriteRainbow = 3 },
                Cosmetics = {}
            }
        }
    }
}

Mock.TraderGems = 60000
Mock.TraderLeavesIn = 13 * 3600 + 42 * 60 + 7

-- Duckiez: 4 quest tiers, progress = ducks collected.
Mock.DuckTotal = 60
Mock.DuckiezEndsIn = 13 * 86400 + 6 * 3600
Mock.DuckTiers = {
    { Goal = 15, Rewards = { { Asset = "EventCoin", Amount = 25 } } },
    { Goal = 30, Rewards = { { Asset = "EventCoin", Amount = 50 } } },
    { Goal = 45, Rewards = { { Asset = "EventCoin", Amount = 75 } } },
    -- The Duckiez banner isn't in Asset Data yet; Sebby's spotlight banner stands in.
    { Goal = 60, Rewards = { { Asset = "SebbysBanner", Amount = 1 }, { Asset = "EventCoin", Amount = 100 } } }
}

function Mock.DuckQuestInfo(index: number)
    local tier = Mock.DuckTiers[index]
    return {
        LayoutOrder = index,
        DisplayName = `Duck Hunt #{index}`,
        Description = `Find {tier.Goal} hidden rubber duckies.`,
        Rewards = tier.Rewards,
        Objectives = {
            CollectDuckiez = {
                Type = "CollectDuckiez",
                Description = `Find {tier.Goal} hidden rubber duckies.`,
                Goal = tier.Goal
            }
        }
    }
end

function Mock.DuckQuestData(index: number, ducks: number, claimed: boolean?)
    local goal = Mock.DuckTiers[index].Goal
    return {
        Completed = ducks >= goal,
        Claimed = claimed == true,
        ObjectiveProgress = { CollectDuckiez = math.min(ducks, goal) }
    }
end

-- Soul Furnace: placeholder balance from docs/5.0/soul-furnace.md.
Mock.HeatPalette = {
    Colors.Gradients.Red,
    Colors.Gradients.Blue,
    Colors.Gradients.Purple,
    Colors.Gradients.Yellow,
    Colors.Gradients.Green,
    Colors.Gradients.Pink,
    Colors.Gradients.Cyan,
    Colors.Gradients.Orange,
    Colors.Gradients.BrightPurple,
    Colors.Gradients.Gold
}

function Mock.SoulsForBar(bar: number): number
    return math.floor(100 * 1.5 ^ (bar - 1))
end

Mock.Breakthroughs = {
    [2] = "Mini Bosses Every 5 Waves",
    [4] = "Forge Tier II Unlocked",
    [6] = "Elemental Resistances",
    [8] = "Forge Tier III Unlocked",
    [10] = "Archetype Resistances"
}

-- Icons: existing in-game icons. Items whose own icon isn't in the game yet use the
-- closest one (see report).
Mock.ForgeItems = {
    {
        Name = "DMG Boost",
        Icon = Images.StatIcons.Damage,
        Cost = 75,
        CraftTime = 5,
        Bars = 0,
        Gradient = Colors.Gradients.Red
    },
    {
        Name = "RNG Boost",
        Icon = Images.StatIcons.Range,
        Cost = 75,
        CraftTime = 5,
        Bars = 0,
        Gradient = Colors.Gradients.Yellow
    },
    {
        Name = "SPA Boost",
        Icon = Images.StatIcons.SPA,
        Cost = 75,
        CraftTime = 5,
        Bars = 0,
        Gradient = Colors.Gradients.Blue
    },
    {
        Name = "Random Unit",
        Icon = Images.Icons_26px.Question,
        Cost = 200,
        CraftTime = 25,
        Bars = 0,
        Gradient = Colors.Gradients.Grey
    },
    {
        Name = "Pumpkin Armor",
        Icon = Images.Icons_26px.Shield,
        Cost = 250,
        CraftTime = 30,
        Bars = 0,
        Gradient = Colors.Gradients.Orange
    },
    {
        Name = "Final Boss",
        Icon = Images.Icons_26px.Skull,
        Cost = 1500,
        CraftTime = 60,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    },
    {
        Name = "Unlock Path",
        Icon = Images.Icons_26px.Unlocked,
        Cost = 400,
        CraftTime = 15,
        Bars = 4,
        Gradient = Colors.Gradients.Cyan
    },
    {
        Name = "Close Path",
        Icon = Images.Icons_26px.Locked,
        Cost = 300,
        CraftTime = 15,
        Bars = 4,
        Gradient = Colors.Gradients.Cyan
    },
    {
        Name = "Brook Concert",
        Icon = Images.Icons_26px.Music,
        Cost = 600,
        CraftTime = 30,
        Bars = 8,
        Gradient = Colors.Gradients.Pink
    },
    {
        Name = "Monster Mash",
        Icon = Images.Icons_26px.Sparkles,
        Cost = 800,
        CraftTime = 30,
        Bars = 8,
        Gradient = Colors.Gradients.Purple
    },
    {
        Name = "Perona Equipment",
        Icon = Images.SlotDecals.UnitEquipmentIcon,
        Cost = 2000,
        CraftTime = 1,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    },
    {
        Name = "Brook Equipment",
        Icon = Images.SlotDecals.UnitEquipmentIcon,
        Cost = 2000,
        CraftTime = 1,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    },
    {
        Name = "Unohana Equipment",
        Icon = Images.SlotDecals.UnitEquipmentIcon,
        Cost = 2000,
        CraftTime = 1,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    },
    {
        Name = "Cid Equipment",
        Icon = Images.SlotDecals.UnitEquipmentIcon,
        Cost = 2000,
        CraftTime = 1,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    },
    {
        Name = "Alucard Equipment",
        Icon = Images.SlotDecals.UnitEquipmentIcon,
        Cost = 2000,
        CraftTime = 1,
        Bars = 0,
        Gradient = Colors.Gradients.Secret
    }
}

-- Forge queue for the preview: one item forging, one ready to use.
Mock.ForgeQueue = {
    ["Random Unit"] = { EndsIn = 12 },
    ["SPA Boost"] = { EndsIn = 0 }
}

Mock.FurnaceBars = 3
Mock.FurnaceBarSouls = 209
Mock.FurnaceSouls = 1240

return Mock
