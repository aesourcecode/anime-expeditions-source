local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "ItachiEVO",
    Gradient = Colors.Gradients.Red,

    Weight = 19,
    Dialogue = "You seek my flames? Choose wisely.",

    Speak = {
        Description = "All actions have consequences, choose wisely.",
        Outcomes = {
            {
                Weight = 50,
                Value = 10,

                Description = "The flames will spread further than you expect. DOT-aligned cards will surface more often now, by $Value%, while others fade from view.",

                Result = {
                    { Type = "CardWeightBoost", Set = "DOT", Value = 10 },
                    { Type = "HelperWeightBoost", Set = "DOT", Value = 10 }
                }
            },

            {
                Weight = 50,
                Description = "A price for greater power. Your Mythic set will now inflict a second random DOT -- but your coin will come 10% slower.",

                Result = {
                    { Type = "BuffCard", Card = "DOT4" },
                    { Type = "BuffStat", Stat = "YenGeneration", Value = -10 }
                }
            }
        }
    },

    Barter = {
        Currency = "Yen",

        Price = 500,
        Description = "Trade $Price Yen to apply a permanent Black Fire DOT on the map boss.",

        TargetNodeTypes = { "Boss" },
        Result = { { Type = "ApplyBossDOT", DOT = "BlackFire", Permanent = true, Damage = 1600 } }
    },

    Engage = {
        DC = 12,

        BonusThreshold = 3,
        BonusValue = 3,
        Description = "Let fate decide, then. Roll a $DC or higher -- and if $BonusThreshold burns already mark the field, fate will lean your way by $BonusValue.",

        BonusCondition = { Type = "DOTCount", Threshold = 3, Value = 3 },

        Success = {
            CritChance = 100,
            Description = "The flames sharpen. Your burns will strike true $CritChance% of the time.",

            Result = {
                { Type = "BuffStat", Stat = "BurnDoTCrit", Value = 100, BuffType = "Add" }
            }
        },

        Fail = {
            Description = "On the next Assault or Defense node, Crow appears as a miniboss, converting all burn applications into a healing flame DOT.",
            TargetNodeTypes = { "Assault", "Defense" },

            Result = {
                { Type = "ScheduleUnitMiniboss", Unit = "Crow (Boss)", Mechanics = { ItachiMiniboss = {} } }
            }
        }
    }
}
