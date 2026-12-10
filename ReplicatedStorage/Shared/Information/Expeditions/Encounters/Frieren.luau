local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "FrierenEVO",
    Gradient = Colors.Gradients.Cyan,

    Weight = 19,
    Dialogue = "Sit with me a while. We have time.",

    Barter = {
        Currency = "Yen",
        Price = 500,
        Description = "I picked up a few things during my travels. $Price Yen, and I'll let you have one -- though I won't say which.",

        Result = {
            {
                Type = "GiveHotbarItem",
                Random = true,

                List = {
                    "ExpeditionHellfirePotion",
                    "ExpeditionReconstructionPotion",
                    "ExpeditionTimeStopPotion",
                    "ExpeditionWealthPotion",
                    "ExpeditionDestructionPotion",
                    "ExpeditionLuckPotion",
                    "ExpeditionStormPotion"
                }
            }
        }
    },

    Engage = {
        DC = 13,

        BonusValue = 5,
        Description = "Let's leave it to chance, then. Roll a $DC or better. If $FrierenEVO and $HimmelTheHero are already with you, I'll tip it in your favor by $BonusValue.",
        BonusCondition = { Type = "UnitsPlaced", Units = { "FrierenEVO", "HimmelTheHero" }, Value = 5 },

        Success = {
            Description = "Well then. $FrierenEVO grows to her fullest -- every strike will land true.",

            Result = {
                {
                    Type = "HireUnit",
                    Unit = "FrierenEVO",
                    Level = 50,
                    Buffs = {
                        { Stat = "CritChance", Value = 100, Type = "Add" }
                    }
                }
            }
        },

        Fail = {
            ItemCostIncrease = 20,
            HireCostIncrease = 20,

            Description = "Not this time. Prices will rise at your next stop -- $ItemCostIncrease% more for goods, $HireCostIncrease% more to hire help.",
            TargetNodeTypes = { "Checkpoint" },

            Result = {
                { Type = "IncreaseCheckpointCosts", ItemCostIncrease = 20, HireCostIncrease = 20 }
            }
        }
    },

    Speak = {
        Label = "Discuss",
        Description = "Would you help me with something?",

        Outcomes = {
            {
                Weight = 100,
                Description = "There's something I've been meaning to ask of you. Help me with it, and $FrierenEVO will grow stronger for it.",

                Result = {
                    {
                        Type = "StartUnitQuest",
                        Quest = "FrierenVisitNodes",
                        DisplayName = "$FrierenEVO's Journey",
                        Gradient = Colors.Gradients.Cyan,
                        Objectives = {
                            Progress = {
                                Type = "NodeVisited",
                                Description = "Visit 3 different node types with a $FrierenEVO placed (excluding Boss)",
                                Goal = 3,
                                CountMode = "Unique",
                                UniqueField = "NodeType",
                                Conditions = {
                                    { CheckType = "NotEquals", ValueName = "NodeType", Value = "Boss" },
                                    { CheckType = "AnyOf", ValueName = "PlacedUnitNames", Value = "FrierenEVO" }
                                }
                            }
                        },

                        Reward = {
                            Type = "PassiveCapacity",
                            Unit = "FrierenEVO",
                            Passive = "FrierenPassive2",
                            Capacity = 50
                        }
                    }
                }
            }
        }
    }
}
