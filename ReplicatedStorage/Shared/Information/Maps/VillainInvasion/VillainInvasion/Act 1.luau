local Act = {}

Act.ProgressionIndex = 1

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } }
    },

    [2] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } }
    },

    [4] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [5] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [7] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } }
    },

    [8] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Armored" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [10] = {
        { Type = "Basic 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [12] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Armored" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Armored" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [14] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Armored" } }
    }
}

for waveIndex, batch in Act.Waves do
    for _, enemyInfo in batch do
        enemyInfo.Path = 2
        if string.find(enemyInfo.Type, "Elite") then
            table.insert(enemyInfo.Modifiers, "Death")
        end
    end
end

return Act
