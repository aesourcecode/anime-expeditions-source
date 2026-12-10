local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Images = require(FusionPackage:WaitForChild("Images"))

local Buildings = {
    Upgrades = require(script.Upgrades),
    BuildingInfo = {

        ExpeditionCenter = {
            Name = "Expedition Center",
            Type = "Expedition",
            Description = "The start of your Expedition journey! Upgrade your Expedition Center to unlock new upgrades for your other buildings!",
            Icon = Images.Icons_26px.Compass,

            PreviewImages = {
                "rbxassetid://86317858390106",
                "rbxassetid://120425662866863"
            }
        },

        GoldMine = {
            Name = "Gold Mine",
            Type = "Resource",
            Description = "Put Fuel into the Gold Mine to start generating Gold!",
            Icon = Images.Icons_26px.Pickaxe,

            PreviewImages = {
                "rbxassetid://107133990605657",
                "rbxassetid://139102716746894"
            },

            FuelItem = "ExpeditionFuel",
            MaxFuel = 100
        },

        -- CoinCollector = { Name = "Coin Collector", Type = "Resource", Description =
        -- "Run a pump & farm Expedition Coins!", Icon = Images.Icons_26px.Coins,

        --  PreviewImages = { "rbxassetid://136243853078480",
        --  "rbxassetid://121488207407066", "rbxassetid://90841938074907", },

        --  FuelItem = "ExpeditionFuel", MaxFuel = 100, },

        ResourceDrill = {
            Name = "Resource Drill",
            Type = "Resource",
            Description = "Put Fuel into the Resource Drill to start mining for Geodes. Open Geodes for a chance at various valuable resources!",
            Icon = Images.Icons_26px.Pickaxe,

            PreviewImages = {
                "rbxassetid://117310859477817",
                "rbxassetid://83364978394832",
                "rbxassetid://105274784757730",
                "rbxassetid://122860440917362"
            },

            FuelItem = "ExpeditionFuel",
            MaxFuel = 100
        },

        ResearchLab = {
            Name = "Research Lab",
            Type = "Functional",
            Description = "Invest Expedition Coins & Materials to unlock permanent upgrades to your Expedition gameplay!",
            Icon = Images.Icons_26px.Search,
            Tree = require(script.ResearchLabTree),

            PreviewImages = {
                "rbxassetid://98841245756077",
                "rbxassetid://98423049445922",
                "rbxassetid://83660622579198"
            }

            -- Projects = require(script.ResearchProjects),
        },

        -- ResearchProjects = { Name = "Research Projects", Type = "Functional",
        -- Description = "Experiment with research projects to award yourself with
        -- rewards!", Icon = Images.Icons_26px.Search,

        --  PreviewImages = { "rbxassetid://136243853078480",
        --  "rbxassetid://121488207407066", "rbxassetid://90841938074907", },

        --  Projects = require(script.ResearchProjects), },

        TrainingGrounds = {
            Name = "Training Grounds",
            Type = "Functional",
            Description = "Assign units into the Training Grounds to collect Unit EXP and Worthiness over time. Once a Unit has been assigned, they’re unable to be used elsewhere!",
            Icon = Images.Icons_26px.Upgrade,

            PreviewImages = {
                "rbxassetid://113917699840850",
                "rbxassetid://126735090944460"
            },

            TimePerTick = 1.5 * 60,
            MaxTime = 24 * 60 * 60
        },

        ExpeditionShop = {
            Name = "Expedition Shop",
            Type = "Shop",
            Description = "Spend Expedition Coins on valuable resources, with refreshing stock!",
            Icon = Images.Icons_26px.Coins,

            PreviewImages = {
                "rbxassetid://113969729492255",
                "rbxassetid://96282184502267",
                "rbxassetid://88906966313055"
            }
        },

        Armory = {
            Name = "Armory",
            Type = "Functional",
            Description = "Reroll equipment stats, craft new equipment, and scrap unwanted equipment!",
            Icon = Images.Icons_26px.Sword,

            PreviewImages = {
                "rbxassetid://108721758360454",
                "rbxassetid://107720705274261",
                "rbxassetid://70838765230709",
                "rbxassetid://133682237199637",
                "rbxassetid://121739458277927"
            },

            Functions = {
                RerollEquipment = {
                    RequiredUpgrade = 1
                },
                ForgeEquipment = {
                    RequiredUpgrade = 2
                },
                ScrapEquipment = {
                    RequiredUpgrade = 3
                }
            }
        },

        QuestBoard = {
            Name = "Quest Board",
            Type = "Functional",
            Description = "Offers a variety of weekly quests related to Payload gamemode. Finish games and complete quests to earn points towards weekly milestones, granting an abundant resources!",
            Icon = Images.Icons_26px.Quests,

            PreviewImages = {
                "rbxassetid://74904584631717",
                "rbxassetid://118835591610853"
            },

            Functions = {
                RerollQuest = {
                    RequiredUpgrade = 2
                }
            }
        }
    }
}

return Buildings
