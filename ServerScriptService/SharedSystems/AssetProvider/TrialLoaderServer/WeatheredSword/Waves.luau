local Act = {}

-- Opening: build the economy and keep enemies in the featured unit's close-range zone.
-- Middle: introduce runners and controlled stun opportunities separately. Finale: combine
-- those lessons around the existing Spirit City boss. Every batch is Armored for this
-- trial.
Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } }
    },
    [2] = {
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    },
    [3] = {
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    },
    [4] = {
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    },
    [5] = {
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 1, Modifiers = { "Armored", "Tank", "Stunner" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Armored" } }
    },
    [6] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },
    [7] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Armored", "Stunner" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } }
    },
    [8] = {
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } }
    },
    [9] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored", "Explosive" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored", "Sprinter" } }
    },
    [10] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Armored", "Tank", "Stunner" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    },
    [11] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } }
    },
    [12] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Armored", "Stunner" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } }
    },
    [13] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored", "Explosive" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    },
    [14] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Elite 1", Count = 1, Modifiers = { "Armored", "Stunner" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } }
    },
    [15] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } },
        { Type = "Boss 3", Count = 1, Modifiers = { "Armored", "Stunner" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored", "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Armored" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Armored" } }
    }
}

return Act
