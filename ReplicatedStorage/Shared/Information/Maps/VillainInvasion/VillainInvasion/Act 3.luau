local Act = {}

Act.ProgressionIndex = 3

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [2] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [4] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [5] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [8] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [10] = {
        { Type = "Basic 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Explosive", "Sprinter" } }
    },

    [12] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Explosive", "Sprinter" } }
    },

    [14] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Explosive", "Sprinter" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Explosive", "Sprinter" } }
    }
}

for waveIndex, batch in Act.Waves do
    for _, enemyInfo in batch do
        enemyInfo.Path = 3
        if enemyInfo.Modifiers then
            table.insert(enemyInfo.Modifiers, "Sword")
        end
    end
end

return Act
