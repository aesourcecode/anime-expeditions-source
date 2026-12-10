local Codes = {}

Codes.Codes = {
    sorryforguilds = {
        ActiveFrom = 1784323091,
        ActiveUntil = 1784409499,
        Rewards = {
            { Asset = "TraitReroll", Amount = 250 }
        }
    }
}

--[[
    [codeName: string]: {
        LevelRequirement: number?,
        ActiveFrom: number?,
        ActiveUntil: number?,
        Rewards: {
            { Asset: string, Amount: number }
        },
    }

    Test = {
        LevelRequirement = nil,
        ActiveFrom = os.time(),
        ActiveUntil = os.time() + 10,
        Rewards = {
            {
                Asset = "TraitReroll",
                Amount = 10,
            }
        }
    }
]]

return Codes
