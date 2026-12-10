local Act = {}

Act.ProgressionIndex = 4
Act.RequiredAssets = {
    { Asset = "CrowRelic", Amount = 1 }
}

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [2] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [4] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [5] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [6] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [7] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [8] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [9] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [10] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Death" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Boss 1", Count = 1, Modifiers = { "Death" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Tartaros" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },
    [12] = {
        { Type = "Basic 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },
    [13] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [14] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Tartaros" } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [15] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Boss 2", Count = 1, Modifiers = { "Tartaros" } }
    },

    [16] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Sword" } }
    },
    [17] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [18] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Sword" } }
    },
    [19] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },
    [20] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Boss 3", Count = 1, Modifiers = { "Sword" } }
    },

    [21] = {
        { Type = "Basic 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },
    [22] = {
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },
    [23] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = {} }
    },
    [24] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },
    [25] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { "Splitter" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Boss 4", Count = 1, Modifiers = { "Summoner" } }
    }
}

for waveIndex, batch in Act.Waves do
    local pathIndex = 1

    if waveIndex <= 10 then
        pathIndex = 1
    elseif waveIndex <= 15 then
        pathIndex = 2
    elseif waveIndex <= 20 then
        pathIndex = 3
    elseif waveIndex <= 25 then
        pathIndex = 4
    end

    for _, enemyInfo in batch do
        enemyInfo.Path = pathIndex
        if
            enemyInfo.Modifiers
            and (table.find(enemyInfo.Modifiers, "Splitter") or table.find(enemyInfo.Modifiers, "Summoner"))
        then
            table.insert(enemyInfo.Modifiers, "Dawn")
        end
    end
end

return Act
