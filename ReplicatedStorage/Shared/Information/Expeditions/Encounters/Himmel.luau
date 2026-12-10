local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "HimmelTheHero",
    Gradient = Colors.Gradients.BrightBlue,

    Weight = 19,
    Dialogue = "A hero always has time to spare for a chat.",

    Speak = {
        Label = "Discuss",
        Description = "Every meeting is worth something.",
        Outcomes = { -- all done
            {
                Weight = 50,
                Description = "Here's something I've learned: magic can only carry you so far. I'll trim it back 10%, but your strength in a straight fight will grow the same.",

                Result = {
                    { Type = "BuffArchetypeDamage", Archetype = "Magical", Value = -10 },
                    { Type = "BuffArchetypeDamage", Archetype = "Physical", Value = 10 }
                }
            },
            {
                Weight = 35,
                Description = "Let's lean into it further. Magic falls by 25%, but physical strength rises by 25% in return.",

                Result = {
                    { Type = "BuffArchetypeDamage", Archetype = "Magical", Value = -25 },
                    { Type = "BuffArchetypeDamage", Archetype = "Physical", Value = 25 }
                }
            },
            {
                Weight = 15,
                Description = "All the way, then. Magic falls by 35%, but your physical might will rise to match.",

                Result = {
                    { Type = "BuffArchetypeDamage", Archetype = "Magical", Value = -35 },
                    { Type = "BuffArchetypeDamage", Archetype = "Physical", Value = 35 }
                }
            }
        }
    },

    Barter = {
        Currency = "Yen",
        Price = 500,
        Description = "I'm always happy to make a fair trade. Hand over $Price Yen, and $HimmelTheHero will stand ready to fight at full strength.",

        Result = {
            { Type = "HireUnit", Unit = "HimmelTheHero", Level = 50, Upgrade = -1 }
        }
    },

    Engage = {
        -- Label = "Discuss",
        Description = "Someone needs our help!", -- who need our help?

        DC = 1,

        Success = {
            Description = "There's someone out there who needs saving. Help me find them, and $HimmelTheHero will grow stronger for it.",

            Result = {
                { Type = "HireUnit", Unit = "HimmelTheHero", Level = 1 },

                {
                    Type = "StartUnitQuest",
                    Quest = "HimmelBuffEveryUnit",
                    DisplayName = "$HimmelTheHero's Guidance",
                    Gradient = Colors.Gradients.BrightBlue,
                    Objectives = {
                        Progress = {
                            Type = "AllUnitsHaveBuff",
                            Description = "Have a buff active on every unit on the payload",
                            Goal = 1,
                            Conditions = {
                                { CheckType = "Equals", ValueName = "BuffSource", Value = "$HimmelPassive" }
                            }
                        }
                    },

                    Reward = { Type = "BuffsCanCrit" }
                }
            }
        },

        Fail = {
            Description = "No luck this time, huh? That's alright. A hero knows not every story goes his way.",
            Result = {}
        }
    }
}
