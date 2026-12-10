local Act = {}

Act.ProgressionIndex = 2

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } }
    },

    [2] = {
        { Type = "Basic 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } }
    },

    [3] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } }
    },

    [4] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } }
    },

    [5] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } }
    },

    [7] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } }
    },

    [8] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Reinforced" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } }
    },

    [10] = {
        { Type = "Basic 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } }
    },

    [12] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Reinforced" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Reinforced" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } }
    },

    [14] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Veil" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Boss 1", Count = 1, Modifiers = { "Reinforced" } }
    }
}

for waveIndex, batch in Act.Waves do
    for _, enemyInfo in batch do
        enemyInfo.Path = 1
        if not enemyInfo.Modifiers then
            continue
        end
        if string.find(enemyInfo.Type, "Boss") or string.find(enemyInfo.Type, "Elite") then
            table.insert(enemyInfo.Modifiers, "Tartaros")
        end
    end
end

return Act
