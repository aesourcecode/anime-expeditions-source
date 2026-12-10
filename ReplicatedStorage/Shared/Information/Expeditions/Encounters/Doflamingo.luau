local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "Doflamingo",
    Gradient = Colors.Gradients.Pink,

    Weight = 19,
    Dialogue = "Fufufu... let's see what strings you're attached to.",

    Speak = {
        Label = "Discuss",
        VisitCount = 3,
        Description = "Fufufu, I'm always looking for someone... useful.",

        Outcomes = {
            {
                Weight = 85, -- 85
                Description = "One of your little puppets will have to go. Don't worry -- I'll make it worth your while.",

                Result = {
                    { Type = "RemovePayloadUnit", Random = true },
                    { Type = "BuffStat", Stat = "Damage", Value = 20, SourceText = "String Demon's Sacrifice" }
                }
            },

            {
                Weight = 15, -- 15
                Description = "Or cut every string at once, and I'll take the stage myself. The more you sacrifice, the stronger I become.",

                Result = {
                    { Type = "RemovePayloadUnit", Asset = "All" },
                    { Type = "SpawnPayloadUnit", Unit = "DoflamingoEVO", StatsIncrease = "Sacrifices" }
                }
            }
        }
    },

    Barter = {
        Currency = "Yen",

        Price = 500,
        Rate = 6,

        Description = "Business first, questions later. $Price Yen, and Toy Maker will turn one in every $Rate of your enemies into a harmless little toy.",

        Result = {
            { Type = "ToyifyEnemies", Rate = 6 }
        }
    },

    Engage = {
        DC = 12,

        BonusValue = 5,
        Description = "Take the gamble… if you dare. Roll $DC or Higher. Having String Demon placed gives +$BonusValue",
        BonusCondition = { Type = "UnitsPlaced", Units = { "Doflamingo" }, Value = 5 },

        Success = {
            Description = "Fufufu... seems my strings snapped first this time. Take this as your prize.",

            Result = {
                { Type = "KillEncounterNPCClient" },
                { Type = "GiveTraitTome" }
            }
        },

        Fail = {
            TargetNodeTypes = { "Assault", "Defense" },
            Description = "Not today, it seems. The String Demon will make his entrance at your next battle -- and my strings will bind your enemies tighter.",
            -- TargetNodeTypes = {"Checkpoint"},

            Result = {
                {
                    Type = "ScheduleUnitMiniboss",
                    Unit = "Doflamingo (Boss)",
                    UnitDisplayName = "String Demon",
                    Mechanics = { DoflamingoMiniboss = {} }
                }
                -- also "empowering enemies w string idk what it means" so ill do it later
            }
        }
    }
}
