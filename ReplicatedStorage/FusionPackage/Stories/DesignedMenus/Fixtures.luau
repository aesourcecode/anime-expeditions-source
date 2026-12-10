local Reducer = require(script.Parent.Reducer)
local Fixtures = {}

local function reward(asset, amount)
    return { Asset = asset, Amount = amount }
end

local function quest(id, title, description, progress, goal, category)
    return {
        Id = id,
        Category = category or "Daily",
        Title = title,
        Description = description,
        Progress = progress,
        Goal = goal,
        Rewards = { reward("Gem", 500), reward("BattlepassEXP", 200), reward("Gold", 250) }
    }
end

local Default = {
    Quests = {
        ResetLabel = "2h 49m",
        Quests = {
            quest("stages", "Complete Stages", "Complete any 10 stages.", 10, 10),
            quest("mastery", "Mastery Training", "Complete any 10 Mastery stages.", 7, 10),
            quest("infinite", "Endless Challenge", "Complete 100 Infinite waves.", 64, 100),
            quest("gold", "Golden Opportunity", "Earn 50,000 Gold from stages.", 32500, 50000),
            quest("weekly", "Weekly Challenge", "Complete 50 stages this week.", 38, 50, "Weekly")
        }
    },
    Equipment = { Entries = {}, Capacity = 200 },
    Crafting = { Recipes = {} },
    Battlepass = {
        Season = "Season 2",
        Level = 18,
        Maximum = 50,
        EXP = 1250,
        NextEXP = 2000,
        Timer = "18d 6h Left",
        Premium = false,
        FeaturedUnit = "Kite",
        Levels = {}
    },
    HeadlinerHunt = {
        Events = {
            {
                Id = "BingoEvent",
                Name = "Kitsune Bingo",
                Label = "Limited Event",
                Gradient = "BrightPurple",
                Category = "Featured Events",
                Timer = "4d 12h Left",
                Map = "FlowerForest"
            },
            {
                Id = "KaijuEvent",
                Name = "Monster Clash",
                Label = "Limited Event",
                Gradient = "BrightBlue",
                Category = "Featured Events",
                Timer = "8d 6h Left",
                Map = "KaijuEvent"
            },
            {
                Id = "SummerFishingEvent",
                Name = "Summer Fish Fest",
                Label = "Seasonal Event",
                Gradient = "Green",
                Category = "Featured Events",
                Timer = "12d 4h Left",
                Map = "Summer2026Event"
            },
            {
                Id = "InfernalHunt",
                Name = "Infernal Hunt",
                Label = "Boss Event",
                Gradient = "Orange",
                Category = "Active Events",
                Timer = "Always Available",
                Map = "BeniBossRush"
            },
            {
                Id = "HeadlinerHunt",
                Name = "Headliner Hunt",
                Label = "Unit Event",
                Gradient = "Red",
                Category = "Active Events",
                Timer = "Always Available",
                Map = "BeniBossRush"
            }
        },
        Targets = {
            {
                Id = "Sho",
                Asset = "Sho",
                Obtained = true,
                Level = 50,
                Goal = 50,
                Rewards = { reward("EventCoin", 100), reward("TraitReroll", 3) }
            },
            {
                Id = "Burns",
                Asset = "Burns",
                DisplayName = "Commander",
                Obtained = true,
                Level = 32,
                Goal = 50,
                Rewards = { reward("EventCoin", 100), reward("TraitReroll", 3) }
            },
            {
                Id = "Benimaru",
                Asset = "Benimaru",
                DisplayName = "Captain",
                Obtained = true,
                Level = 42,
                Goal = 50,
                Rewards = { reward("EventCoin", 100), reward("TraitReroll", 3) }
            },
            {
                Id = "Unknown",
                Asset = "Sho",
                Obtained = false,
                Locked = true,
                Level = 0,
                Goal = 50,
                Rewards = {}
            }
        }
    },
    RelicCollection = {
        Found = 18,
        Total = 36,
        Sets = {
            {
                Id = "Skybound",
                Name = "Skybound Set",
                Map = "FlowerForest",
                Origin = "Forged in the City of Gold",
                Relics = {
                    { Asset = "EnelEVOItem", Owned = true },
                    { Asset = "SinbadEVOItem", Owned = true },
                    { Asset = "EnelFragment", Owned = false }
                },
                Bonuses = {
                    { Count = 2, Description = "+5% Gold Earned" },
                    { Count = 3, Description = "+8% Expedition Damage" }
                }
            },
            {
                Id = "Tidekeeper",
                Name = "Tidekeeper Set",
                Map = "Summer2026Event",
                Origin = "Recovered from the summer islands",
                Relics = {
                    { Asset = "CrowRelic", Owned = true },
                    { Asset = "EnelEVOItem", Owned = false },
                    { Asset = "SinbadEVOItem", Owned = false }
                },
                Bonuses = {
                    { Count = 2, Description = "+5% Gold Earned" },
                    { Count = 3, Description = "+8% Expedition Damage" }
                }
            },
            {
                Id = "Ember King",
                Name = "Ember King Set",
                Map = "BeniBossRush",
                Origin = "Discovered in District 7",
                Relics = {
                    { Asset = "CrowRelic", Owned = true },
                    { Asset = "EnelFragment", Owned = true },
                    { Asset = "EnelEVOItem", Owned = true }
                },
                Bonuses = {
                    { Count = 2, Description = "+5% Gold Earned" },
                    { Count = 3, Description = "+8% Expedition Damage" }
                }
            },
            {
                Id = "Wildwood",
                Name = "Wildwood Set",
                Map = "FairyKingForest",
                Origin = "Found in the ancient forest",
                Relics = {
                    { Asset = "SinbadEVOItem", Owned = false },
                    { Asset = "EnelFragment", Owned = false },
                    { Asset = "CrowRelic", Owned = false }
                },
                Bonuses = {
                    { Count = 2, Description = "+5% Gold Earned" },
                    { Count = 3, Description = "+8% Expedition Damage" }
                }
            }
        }
    },
    ExpeditionPlanner = {
        Stages = {
            {
                Id = "school",
                Map = "SchoolGrounds",
                Name = "School Grounds",
                Description = "6 Waves"
            },
            {
                Id = "forest",
                Map = "FlowerForest",
                Name = "Flower Forest",
                Description = "8 Waves"
            },
            {
                Id = "kingdom",
                Map = "Dressrosa",
                Name = "Rose Kingdom",
                Description = "Boss Stage"
            }
        },
        Team = {
            { Asset = "Benimaru", Data = { Level = 50 } },
            { Asset = "Sho", Data = { Level = 48 } },
            { Asset = "Burns", Data = { Level = 46 } },
            { Asset = "Sho", Data = { Level = 44 } },
            { Asset = "Benimaru", Data = { Level = 42 } },
            { Asset = "Burns", Data = { Level = 40 } }
        },
        Rewards = { reward("Gem", 300), reward("Gold", 1500), reward("ExpeditionGeode", 1) },
        EstimatedTime = "18 min",
        EntryCost = "1 Key",
        CanStart = true,
        Difficulty = "Standard"
    },
    GuildOperations = {
        Name = "Astral Vanguard",
        Motto = "Together, beyond the horizon.",
        Level = 12,
        MemberCount = 28,
        MemberLimit = 30,
        Role = "Officer",
        Rank = 142,
        BannerMap = "SchoolGrounds",
        ResetLabel = "3d 14h",
        Contracts = {},
        Members = {
            { Name = "Ricky", Role = "Officer" },
            { Name = "Vanguard Captain", Role = "Leader" },
            { Name = "Expedition Scout", Role = "Member" }
        },
        Vault = { reward("Gem", 3000), reward("Gold", 150000), reward("ExpeditionGeode", 12) }
    },
    BossIntel = {
        Bosses = {
            {
                Id = "Burns",
                Asset = "Burns",
                DisplayName = "Commander",
                Map = "BeniBossRush",
                Stage = "District 7",
                Briefing = {
                    { Title = "Weakness", Description = "Ice damage is especially effective." },
                    {
                        Title = "Stage Effect",
                        Description = "Burning ground remains after attacks."
                    },
                    { Title = "Enrage", Description = "Attack speed rises below 30% HP." }
                },
                Attacks = {
                    {
                        Title = "Flame Sweep",
                        Description = "A wide frontal attack. Place units outside the marked area."
                    },
                    {
                        Title = "Burning Ground",
                        Description = "Leaves a hazard zone after the strike."
                    }
                },
                TeamTip = "Bring an ice unit and a support.",
                Rewards = {
                    reward("MegumiEquipment", 1),
                    reward("TraitReroll", 3),
                    reward("Gold", 1500)
                }
            },
            {
                Id = "Sho",
                Asset = "Sho",
                Map = "BeniBossRush",
                Stage = "District 7",
                Locked = true,
                Briefing = {},
                Attacks = {},
                Rewards = {},
                TeamTip = "Defeat the previous boss."
            },
            {
                Id = "Benimaru",
                Asset = "Benimaru",
                Map = "BeniBossRush",
                Stage = "District 7",
                Locked = true,
                Briefing = {},
                Attacks = {},
                Rewards = {},
                TeamTip = "Defeat the previous boss."
            }
        }
    },
    UnitMastery = { Asset = "Benimaru", Level = 50, Points = 3, Paths = {} }
}

for index, asset in
    {
        "MegumiEquipment",
        "Katana",
        "WarriorsAxe",
        "Orb",
        "Bottle",
        "SaboEquipment",
        "Accursed",
        "YutaEquipment",
        "FrierenEquipment",
        "EnelEquipment",
        "GowtherEquipment",
        "Grimoire"
    }
do
    table.insert(Default.Equipment.Entries, {
        Id = "equipment" .. index,
        Asset = asset,
        Category = "Equipment",
        Amount = if index == 1 then 2 else 1,
        Stats = { { "Damage", "+1–10%" }, { "Range", "+1–5%" }, { "Equipment Type", "Unit" } },
        Passive = "Winged Spirit",
        PassiveDescription = "Summons a spirit on Upgrade 3."
    })
    if index <= 9 then
        table.insert(Default.Crafting.Recipes, {
            Id = "recipe" .. index,
            Asset = asset,
            Category = "Equipment",
            Stats = { { "Damage", "+1–10%" }, { "Range", "+1–5%" } },
            Passive = "Winged Spirit",
            PassiveDescription = "Summons a spirit on Upgrade 3.",
            Requirements = {
                { Asset = "SpriteBlue", Owned = 30, Amount = 5 },
                { Asset = "SpriteGreen", Owned = 32, Amount = 5 },
                { Asset = "SpriteRed", Owned = 28, Amount = 5 },
                { Asset = "Gold", Owned = 125000, Amount = 10000 }
            }
        })
    end
end
for _, asset in { "Gem", "Gold", "TraitReroll", "EquipmentReroll", "CrowRelic", "EnelEVOItem" } do
    table.insert(Default.Equipment.Entries, { Id = asset, Asset = asset, Category = "Items", Amount = 10 })
end
for _, asset in { "SpriteRed", "SpriteGreen", "SpriteBlue" } do
    table.insert(Default.Crafting.Recipes, {
        Id = asset,
        Asset = asset,
        Category = "Materials",
        Requirements = { { Asset = "Gold", Owned = 125000, Amount = 1000 } }
    })
end
for level = 16, 50 do
    local items = { "EquipmentReroll", "Gem", "TraitReroll", "EquipmentLock", "StatReroll" }
    local asset = items[(level - 16) % #items + 1]
    table.insert(Default.Battlepass.Levels, {
        Level = level,
        Free = reward(asset, if asset == "Gem" then 300 else 3),
        Premium = if level == 50
            then { Asset = "Kite", Data = { Asset = "Kite", Shiny = true } }
            else reward(asset, if asset == "Gem" then 600 else 6),
        FreeClaimed = level < 18,
        PremiumClaimed = false
    })
end
for index, entry in
    {
        { "line", "Hold the Line", "Clear 50 stages together.", 38, 50, "SchoolGrounds" },
        { "endless", "Endless Front", "Defeat 500 waves together.", 320, 500, "FlowerForest" },
        { "expeditions", "Expedition Crew", "Finish 20 expeditions.", 20, 20, "Dressrosa" }
    }
do
    local contract = quest(entry[1], entry[2], entry[3], entry[4], entry[5], "Guild")
    contract.Map = entry[6]
    contract.Contribution = if index == 3 then "4 Expeditions" else "12 Stages"
    table.insert(Default.GuildOperations.Contracts, contract)
end
for _, pathInfo in
    {
        { "power", "Power", "Red", "Fire", "Damage", "Power Strike" },
        { "technique", "Technique", "BrightBlue", "Target", "Damage to Elites", "Focused Strike" },
        { "support", "Support", "Green", "Shield", "Support Range", "Rallying Presence" }
    }
do
    local path = {
        Id = pathInfo[1],
        Name = pathInfo[2],
        Gradient = pathInfo[3],
        Icon = pathInfo[4],
        Nodes = {}
    }
    for tier = 1, 4 do
        table.insert(path.Nodes, {
            Id = path.Id .. tier,
            Name = pathInfo[6],
            Tier = tier,
            Stat = pathInfo[5],
            Current = "5%",
            Next = "10%",
            Description = "Improve this unit's effectiveness in battle.",
            Cost = 2,
            RequiredLevel = if tier <= 3 then 50 else 60,
            Unlocked = tier <= 2
        })
    end
    table.insert(Default.UnitMastery.Paths, path)
end

function Fixtures.Create(name, scenario)
    local data = Reducer.Copy(assert(Default[name], "Unknown menu fixture: " .. name))
    if scenario == "Empty" then
        for _, field in
            {
                "Quests",
                "Entries",
                "Recipes",
                "Targets",
                "Sets",
                "Stages",
                "Contracts",
                "Bosses",
                "Paths",
                "Levels"
            }
        do
            if data[field] then
                data[field] = {}
            end
        end
    elseif scenario == "Ready" then
        for _, field in { "Quests", "Contracts" } do
            for _, entry in data[field] or {} do
                entry.Progress = entry.Goal
                entry.Claimed = false
            end
        end
        for _, target in data.Targets or {} do
            target.Level = target.Goal
        end
        if name == "Battlepass" then
            data.Premium = true
            data.Level = 50
        end
        if name == "UnitMastery" then
            data.Level = 100
            data.Points = 20
        end
    elseif scenario == "Long Content" then
        for _, field in { "Quests", "Contracts" } do
            local rows = data[field]
            if rows then
                local original = Reducer.Copy(rows)
                for index = 1, 32 do
                    local row = Reducer.Copy(original[(index - 1) % #original + 1])
                    row.Id = row.Id .. index
                    row.Title = "A Particularly Long Mission Title for the Expedition Team"
                    table.insert(rows, row)
                end
            end
        end
        if data.Entries then
            local original = Reducer.Copy(data.Entries)
            for index = 1, 160 do
                local entry = Reducer.Copy(original[(index - 1) % #original + 1])
                entry.Id = entry.Id .. index
                table.insert(data.Entries, entry)
            end
        end
        -- Exercise wrapping and both ends of native requirement/reward scrollers.
        for _, field in { "Entries", "Recipes" } do
            for _, entry in data[field] or {} do
                entry.PassiveDescription =
                    "Summons a spirit on Upgrade 3. The spirit follows its assigned unit and keeps assisting through each wave until the expedition is complete."
            end
        end
        for _, recipe in data.Recipes or {} do
            for _, asset in
                {
                    "Gem",
                    "TraitReroll",
                    "EquipmentReroll",
                    "SpriteBlue",
                    "SpriteGreen",
                    "SpriteRed"
                }
            do
                table.insert(recipe.Requirements, { Asset = asset, Owned = 12000, Amount = 2500 })
            end
        end
        for _, field in { "Quests", "Contracts" } do
            for _, entry in data[field] or {} do
                for _, asset in { "TraitReroll", "EquipmentReroll", "Gold", "Gem" } do
                    table.insert(entry.Rewards, reward(asset, 12500))
                end
            end
        end
        if name == "GuildOperations" then
            data.Name = "The Extraordinary Astral Vanguard Expedition Guild"
        end
        if name == "UnitMastery" then
            data.Paths[2].Nodes[3].Name = "Extraordinarily Focused Celestial Strike"
        end
    end

    return data
end

return Fixtures
