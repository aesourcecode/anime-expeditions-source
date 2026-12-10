local Act = {}

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } }
    },

    [2] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } }
    },

    [4] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [5] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Elite 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } }
    },

    [8] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [10] = {
        { Type = "Basic 2", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Boss 1", Count = 1, Modifiers = {} }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } }
    },

    [12] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Splitter" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Splitter" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } }
    },

    [14] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Splitter" } },
        { Type = "Elite 2", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Splitter" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Boss 1", Count = 1, Modifiers = {} }
    }
}

for waveIndex, batch in Act.Waves do
    for _, enemyInfo in batch do
        enemyInfo.Path = 4
        if enemyInfo.Modifiers then
            table.insert(enemyInfo.Modifiers, "Dawn")
        end
    end
end

return Act
