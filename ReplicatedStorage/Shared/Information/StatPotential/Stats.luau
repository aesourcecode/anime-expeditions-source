local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

local StatMultipliers = {
    Damage = {
        ["Z"] = { 17.5, 20 },

        ["SSS"] = { 14.9, 17.4 },
        ["SS"] = { 11.1, 14.8 },
        ["S"] = { 9.1, 11.0 },

        ["A+"] = { 8.1, 9.0 },
        ["A"] = { 7.1, 8.0 },
        ["A-"] = { 6.1, 7.0 },

        ["B+"] = { 5.1, 6.0 },
        ["B"] = { 4.1, 5.0 },
        ["B-"] = { 3.1, 4.0 },

        ["C+"] = { 2.1, 3.0 },
        ["C"] = { 0.1, 2.0 },
        ["C-"] = { -2.6, 0.0 },

        ["F"] = { -5, -2.5 }
    },

    Range = {
        ["Z"] = { 12.5, 15.0 },

        ["SSS"] = { 9.9, 12.4 },
        ["SS"] = { 6.1, 9.8 },
        ["S"] = { 4.1, 6.0 },

        ["A+"] = { 3.1, 4.0 },
        ["A"] = { 2.1, 3.0 },
        ["A-"] = { 1.1, 2.0 },

        ["B+"] = { 0.1, 1.0 },
        ["B"] = { -0.9, 0.0 },
        ["B-"] = { -1.9, -1.0 },

        ["C+"] = { -2.9, -2.0 },
        ["C"] = { -4.9, -3.0 },
        ["C-"] = { -7.6, -5.0 },

        ["F"] = { -10.0, -7.5 }
    },

    SPA = {
        ["Z"] = { -12.5, -15.0 },

        ["SSS"] = { -9.9, -12.4 },
        ["SS"] = { -6.1, -9.8 },
        ["S"] = { -4.1, -6.0 },

        ["A+"] = { -3.1, -4.0 },
        ["A"] = { -2.1, -3.0 },
        ["A-"] = { -1.1, -2.0 },

        ["B+"] = { -0.1, -1.0 },
        ["B"] = { 0.9, 0.0 },
        ["B-"] = { 1.9, 1.0 },

        ["C+"] = { 2.9, 2.0 },
        ["C"] = { 4.9, 3.0 },
        ["C-"] = { 7.6, 5.0 },

        ["F"] = { 10.0, 7.5 }
    }
}

local PotentialGrades = {
    ["Z"] = {
        Chance = 0.15,
        Special = true,
        Order = 1
    },
    ["SSS"] = {
        Chance = 0.8,
        Special = true,
        Order = 2
    },
    ["SS"] = {
        Chance = 1.75,
        Special = true,
        Order = 3
    },
    ["S"] = {
        Chance = 2.2,
        Special = true,
        Order = 4
    },

    ["A+"] = {
        Chance = 3.25,
        Order = 5
    },
    ["A"] = {
        Chance = 4,
        Order = 6
    },
    ["A-"] = {
        Chance = 5.25,
        Order = 7
    },

    ["B+"] = {
        Chance = 8.75,
        Order = 8
    },
    ["B"] = {
        Chance = 10,
        Order = 9
    },
    ["B-"] = {
        Chance = 13,
        Order = 10
    },

    ["C+"] = {
        Chance = 15.5,
        Order = 11
    },
    ["C"] = {
        Chance = 23.5,
        Order = 12
    },
    ["C-"] = {
        Chance = 7.55,
        Order = 13
    },

    ["F"] = {
        Chance = 4.3,
        Order = 14
    }
}

-- Types
export type StatType = keyof<typeof(StatMultipliers)>
export type PotentialGrade = keyof<typeof(PotentialGrades)>
export type GradeInfo = {
    Chance: number,
    Multiplier: { number },
    Order: number
}
export type Stats = {
    [StatType]: {
        [PotentialGrade]: GradeInfo
    }
}

-- Initialize
local PotentialStats = {}

for stat, gradeMultipliers in StatMultipliers do
    local info = {}
    PotentialStats[stat] = info

    for grade, gradeInfo in PotentialGrades do
        info[grade] = TableUtils.Merge(gradeInfo, {
            Multiplier = gradeMultipliers[grade]
        })
    end
end

return PotentialStats :: Stats
