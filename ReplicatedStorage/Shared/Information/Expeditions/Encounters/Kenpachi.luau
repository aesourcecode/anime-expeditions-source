local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "KenpachiEVO",
    Gradient = Colors.Gradients.Crimson,

    Weight = 19,
    Dialogue = "Finally, someone worth cutting.",

    Speak = {
        Description = "Talk fast, don't bore me.",
        Outcomes = {
            {
                Weight = 65,
                Description = "Small fry get tougher -- 15% more health, so they don't die too easy. But the real prey? Minibosses will bleed 20% faster under your blade.",

                Result = {
                    {
                        Type = "BuffEnemyByType",
                        TargetType = "Miniboss",
                        DamageTakenBonus = 20,
                        NormalHealthBonus = 15
                    }
                }
            },
            {
                Weight = 25,
                Description = "Same deal, bigger prey. Bosses take 20% more from you, and I'll toughen the small fry by 15% to keep you warmed up.",

                Result = {
                    { Type = "BuffEnemyByType", TargetType = "Boss", DamageTakenBonus = 20, NormalHealthBonus = 15 }
                }
            },
            {
                Weight = 10,
                Description = "One fighter, no backup -- that's a real battle. I'll pick one at random and cut it loose. No limits.",

                Result = {
                    { Type = "RemovePayloadUnit", KeepOne = true },
                    { Type = "GiveTrait", Trait = "Unbound", Asset = "All" }
                }
            }
        }
    },

    Engage = {
        DC = 14,

        BonusValue = 5,
        Description = "Heh… let's see what you've got. Roll $DC or Higher. Having an Unbound gives +$BonusValue",
        BonusCondition = { Type = "HasTrait", Trait = "Unbound", Value = 5 },

        Success = {
            Description = "Not bad. Your hardest hitter just earned the right to cut deep -- Dismember, every hit.",

            Result = {
                { Type = "ApplyOnHitEffect", Effect = "Dismember" }
            }
        },

        Fail = {
            TargetNodeTypes = { "Assault", "Defense" },
            Description = "On the next Assault or Defense node, 8th Sword appears as a miniboss, occasionally performing his final attack and stunning all units on the map",

            Result = {
                {
                    Type = "ScheduleUnitMiniboss",
                    Unit = "Kenpachi (Boss)",
                    UnitDisplayName = "Berserker",
                    Mechanics = { KenpachiMiniboss = {} }
                }
            }
        }
    },

    Barter = {
        Label = "Discuss",
        Description = "Help me find a good fight.",

        Result = {
            {
                Type = "StartUnitQuest",
                Quest = "KenpachiKillMinibosses",
                DisplayName = "$KenpachiEVO's Bloodlust",
                Gradient = Colors.Gradients.Crimson,
                Objectives = {
                    Progress = {
                        Type = "EnemyKilled",
                        Description = "Kill mini bosses",
                        Goal = 5,
                        Conditions = {
                            { CheckType = "Equals", ValueName = "EnemyType", Value = "Miniboss" }
                        }
                    }
                },

                Reward = {
                    Type = "HireUnit",
                    Unit = "KenpachiEVO",
                    Level = 50,
                    ForceSingleTarget = true,

                    Buffs = {
                        Damage = {
                            Stat = "Damage",
                            Value = 4
                        },
                        SPA = {
                            Stat = "SPA",
                            Value = 1
                        }
                    }
                }
            }
        }
    }
}
