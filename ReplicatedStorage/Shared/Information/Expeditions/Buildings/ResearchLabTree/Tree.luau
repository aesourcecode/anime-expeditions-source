local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Upgrades = {
    ButtonLayout = {
        "..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  E6  E5  ..  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  E4  ..  ..  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  E3  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  E2  ..  G2  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  E1  G1  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  XX  ..  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  P2  P1  T1  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  P4  P3  ..  ..  T2  T3  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  ..  T4  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  ..  T5  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ",
        "..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..",
        "  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  ..  "
    },
    UpgradeLayout = {
        XX = "MapUnlock1",
        E1 = "Economy1",
        E2 = "Economy2",
        E3 = "Economy3",
        E4 = "Economy4",
        E5 = "Economy5",
        E6 = "Economy6",
        P1 = "Power1",
        P2 = "Power2",
        P3 = "Power3",
        P4 = "Power4",
        T1 = "Payload1",
        T2 = "Payload2",
        T3 = "Payload3",
        T4 = "Payload4",
        T5 = "Payload5",
        G1 = "Progression1",
        G2 = "Progression2"
    },
    UpgradeInfo = {
        MapUnlock1 = {
            Name = "Research Center",
            Description = "The start of your Expedition Research Tree!",
            Icon = "rbxassetid://80288263656554",
            Root = true,
            Gradient = Colors.Gradients.Cyan
        },

        Economy1 = {
            Name = "Good Economy I",
            Description = "Defeated enemies provide 2.5% additional yen",
            Icon = "rbxassetid://122779019439205",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            EnemyAdditionalYen = 2.5,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightYellow
        },
        ["Economy1.2"] = {
            Name = "Good Economy II",
            Description = "Defeated enemies provide 5% additional yen",
            Icon = "rbxassetid://85784779998929",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            EnemyAdditionalYen = 5,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy1" }
        },

        Economy2 = {
            Name = "Starting Yen I",
            Description = "Begin each expedition with 50 additional yen",
            Icon = "rbxassetid://103214049868333",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            AdditionalStartingYen = 50,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightYellow
        },
        ["Economy2.2"] = {
            Name = "Starting Yen II",
            Description = "Begin each expedition with 100 additional yen",
            Icon = "rbxassetid://84201226614130",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            AdditionalStartingYen = 100,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy2" }
        },

        Economy3 = {
            Name = "Farm Yen Bonus",
            Description = "Farm units generate 5 yen per enemy spawned",
            Icon = "rbxassetid://78003051452579",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            YenPerEnemySpawn = 5,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightYellow
        },

        Economy4 = {
            Name = "Farm Efficiency I",
            Description = "Farm units generate 2% additional yen",
            Icon = "rbxassetid://123378399340882",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            FarmYenBonus = 2,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightYellow
        },
        ["Economy4.2"] = {
            Name = "Farm Efficiency II",
            Description = "Farm units generate 3% additional yen",
            Icon = "rbxassetid://113888820684747",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            FarmYenBonus = 3,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy4" }
        },
        ["Economy4.3"] = {
            Name = "Farm Efficiency III",
            Description = "Farm units generate 5% additional yen",
            Icon = "rbxassetid://87908151096295",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            FarmYenBonus = 5,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy4.2" }
        },

        Economy5 = {
            Name = "Farm Discount I",
            Description = "Reduce placement cost of farm units by 2%",
            Icon = "rbxassetid://86734378319329",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            FarmPriceReduction = 2,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy4" }
        },
        ["Economy5.2"] = {
            Name = "Farm Discount II",
            Description = "Reduce placement cost of farm units by 3%",
            Icon = "rbxassetid://85591805146209",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            FarmPriceReduction = 3,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy5" }
        },

        Economy6 = {
            Name = "Free Placement",
            Description = "The first farm unit placement every map is free",
            Icon = "rbxassetid://85880629074862",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            FirstFarmFree = 1,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightYellow,
            Requires = { "Economy4" }
        },

        Power1 = {
            Name = "Unit Damage I",
            Description = "Units deal 1% more damage",
            Icon = "rbxassetid://117878355179502",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            GeneralUnitDamage = 1,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightRed
        },
        ["Power1.2"] = {
            Name = "Unit Damage II",
            Description = "Units deal 2% more damage",
            Icon = "rbxassetid://87872714306966",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralUnitDamage = 2,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power1" }
        },
        ["Power1.3"] = {
            Name = "Unit Damage III",
            Description = "Units deal 3% more damage",
            Icon = "rbxassetid://115944544906962",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralUnitDamage = 3,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power1.2" }
        },

        Power2 = {
            Name = "Elemental Resistance I",
            Description = "Units ignore 5% elemental resistance",
            Icon = "rbxassetid://91202704228681",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            GeneralElementResistance = 5,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightRed
        },
        ["Power2.2"] = {
            Name = "Elemental Resistance II",
            Description = "Units ignore 15% elemental resistance",
            Icon = "rbxassetid://75017670505131",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralElementResistance = 15,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power2" }
        },
        ["Power2.3"] = {
            Name = "Elemental Resistance III",
            Description = "Units ignore 25% elemental resistance",
            Icon = "rbxassetid://74793429610467",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralElementResistance = 25,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power2.2" }
        },

        Power3 = {
            Name = "Enemy Nerf I",
            Description = "Enemies spawn in with 90% HP",
            Icon = "rbxassetid://138406911570417",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            GeneralEnemyHealthBonus = -10,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightRed
        },
        ["Power3.2"] = {
            Name = "Enemy Nerf II",
            Description = "Enemies spawn in with 80% HP",
            Icon = "rbxassetid://99367820946771",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralEnemyHealthBonus = -20,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power3" }
        },
        ["Power3.3"] = {
            Name = "Enemy Nerf III",
            Description = "Bosses now spawn in at 85% HP",
            Icon = "rbxassetid://86059461574235",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralBossHealthBonus = -25,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power3.2" }
        },

        Power4 = {
            Name = "Archetype Resistance I",
            Description = "Units ignore 5% archetype resistance",
            Icon = "rbxassetid://75409001025361",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            GeneralArchetypeResistance = 5,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightRed
        },
        ["Power4.2"] = {
            Name = "Archetype Resistance II",
            Description = "Units ignore 15% archetype resistance",
            Icon = "rbxassetid://72401409116050",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralArchetypeResistance = 15,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power4" }
        },
        ["Power4.3"] = {
            Name = "Archetype Resistance III",
            Description = "Units ignore 25% archetype resistance",
            Icon = "rbxassetid://132464607703884",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralArchetypeResistance = 25,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightRed,
            Requires = { "Power4.2" }
        },

        Payload1 = {
            Name = "Payload Placement Cap I",
            Description = "Increase payload unit cap by 1",
            Icon = "rbxassetid://109509586132115",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            PlacementCapIncrease = 1,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightBlue
        },
        ["Payload1.2"] = {
            Name = "Payload Placement Cap II",
            Description = "Increase payload unit cap by 1",
            Icon = "rbxassetid://88290117230603",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            PlacementCapIncrease = 1,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload1" }
        },
        ["Payload1.3"] = {
            Name = "Payload Placement Cap III",
            Description = "Increase payload unit cap by 1",
            Icon = "rbxassetid://87034857131236",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            PlacementCapIncrease = 1,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload1.2" }
        },

        Payload2 = {
            Name = "XP Orb I",
            Description = "Increase XP Orb pickup radius by 25%",
            Icon = "rbxassetid://89245176255524",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            OrbPickupRange = 25,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload1" }
        },
        ["Payload2.2"] = {
            Name = "XP Orb II",
            Description = "Increase XP Orb pickup radius by 50%",
            Icon = "rbxassetid://83792402968369",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            OrbPickupRange = 50,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload2" }
        },

        Payload3 = {
            Name = "Payload Turret I",
            Description = "Payload gains a turret that automatically attacks nearby enemies",
            Icon = "rbxassetid://95013711396556",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            BaseTurret = 1,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload2" }
        },
        ["Payload3.2"] = {
            Name = "Payload Turret II",
            Description = "Increase turret range and damage by 10%",
            Icon = "rbxassetid://113918475433123",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            TurretStatIncrease = 10,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload3" }
        },

        Payload4 = {
            Name = "Lucky Card I",
            Description = "Increase luck for level-up cards by 5%",
            Icon = "rbxassetid://140300121659102",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            CardLuck = 5,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload2" }
        },
        ["Payload4.2"] = {
            Name = "Lucky Card II",
            Description = "Increase luck for level-up cards by 10%",
            Icon = "rbxassetid://111634132868864",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            CardLuck = 5,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload4" }
        },

        Payload5 = {
            Name = "Level-Up Card Reroll I",
            Description = "Gain the ability to reroll level-up cards",
            Icon = "rbxassetid://104216260100634",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            CardReroll = 1,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload4" }
        },
        ["Payload5.2"] = {
            Name = "Level-Up Card Reroll II",
            Description = "Gain an additional reroll when choosing level-up cards",
            Icon = "rbxassetid://140376472178978",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            CardReroll = 1,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightBlue,
            Requires = { "Payload5" }
        },

        Progression1 = {
            Name = "Building Efficiency I",
            Description = "Resource generators provide 2% more materials",
            Icon = "rbxassetid://85030065066100",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            GeneralResourceEfficiency = 2,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightGreen
        },
        ["Progression1.2"] = {
            Name = "Building Efficiency II",
            Description = "Resource generators provide 3% more materials",
            Icon = "rbxassetid://133542762411553",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralResourceEfficiency = 3,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightGreen,
            Requires = { "Progression1" }
        },
        ["Progression1.3"] = {
            Name = "Building Efficiency III",
            Description = "Resource generators provide 5% more materials",
            Icon = "rbxassetid://80546686451323",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            GeneralResourceEfficiency = 5,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightGreen,
            Requires = { "Progression1.2" }
        },

        Progression2 = {
            Name = "Scrap I",
            Description = "Slightly increases luck when rolling equipment",
            Icon = "rbxassetid://98776704529760",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 }
            },
            EquipmentRollLuckPower = 25,
            RequiredBuildingUpgrade = 1,
            Gradient = Colors.Gradients.BrightGreen
        },
        ["Progression2.2"] = {
            Name = "Scrap II",
            Description = "Forging any equipment costs 1 less sprite",
            Icon = "rbxassetid://72019168769508",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            ForgeSpriteReduction = 1,
            RequiredBuildingUpgrade = 2,
            Gradient = Colors.Gradients.BrightGreen,
            Requires = { "Progression2" }
        },
        ["Progression2.3"] = {
            Name = "Scrap III",
            Description = "Scrapping any equipment has a 10% chance to give 1 random colored sprite",
            Icon = "rbxassetid://137637979821356",
            Requirements = {
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 20 },
                { Asset = "ExpeditionMaterial2", Amount = 20 }
            },
            ScrapSpriteChance = 10,
            RequiredBuildingUpgrade = 3,
            Gradient = Colors.Gradients.BrightGreen,
            Requires = { "Progression2.2" }
        }
    }
}

return Upgrades
