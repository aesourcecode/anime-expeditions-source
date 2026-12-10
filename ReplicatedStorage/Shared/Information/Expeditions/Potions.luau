return {
    -- Description: "Increases DOT damage by %sx for %s seconds."
    ExpeditionHellfirePotion = {
        Multiplier = 2, -- DOT damage multiplier (2 = double DOT damage)
        Duration = 15, -- how many seconds the buff lasts
        FormatArgs = { "Multiplier", "Duration" }
    },

    -- Description: "Heals %s payload HP"
    ExpeditionReconstructionPotion = {
        Health = 100, -- flat HP healed on the payload
        FormatArgs = { "Health" }
    },

    -- Description: "Stuns all enemies for %s seconds"
    ExpeditionTimeStopPotion = {
        Duration = 2, -- how many seconds every enemy is stunned for
        FormatArgs = { "Duration" }
    },

    -- Description: "Makes the next hireable unit free" (no tunable values)
    ExpeditionWealthPotion = {
        FormatArgs = {}
    },

    -- Description: "Increase all unit damage by %sx for %s seconds"
    ExpeditionDestructionPotion = {
        Multiplier = 1.5, -- unit damage multiplier (1.5 = +50% damage)
        Duration = 2, -- how many seconds the buff lasts
        FormatArgs = { "Multiplier", "Duration" }
    },

    -- Description: "Increase next dice roll by %s"
    ExpeditionLuckPotion = {
        Amount = 5, -- flat bonus added to the next Engage roll (d20)
        FormatArgs = { "Amount" }
    },

    -- Description: "Change all units element to storm for %s seconds"
    ExpeditionStormPotion = {
        Duration = 2, -- how many seconds units keep the Storm element
        FormatArgs = { "Duration" }
    }
}
