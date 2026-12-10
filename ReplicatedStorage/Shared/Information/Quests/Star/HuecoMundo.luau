local Parser = require(game.ReplicatedStorage.SheetSyncedModules.StarQuestData.Parser)

-- Map-specific missions from the Hueco Mundo design; shared sheet missions remain
-- unchanged.
local rows = {
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 1,
        Star = 2,
        QuestDescription = "Place fewer than 6 units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUnitsPlaced",
        ObjectiveRequiredValue = 5
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 1,
        Star = 3,
        QuestDescription = "Win while spending less than 65,000 Yen",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalYenSpent",
        ObjectiveRequiredValue = 64999
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 1,
        Star = 2,
        QuestDescription = "Place fewer than 3 units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUnitsPlaced",
        ObjectiveRequiredValue = 2
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 1,
        Star = 3,
        QuestDescription = "Win while spending less than 35,000 Yen",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalYenSpent",
        ObjectiveRequiredValue = 34999
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 2,
        Star = 2,
        QuestDescription = "Upgrade units fewer than 50 times",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUpgrades",
        ObjectiveRequiredValue = 49
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 2,
        Star = 3,
        QuestDescription = "Win with more than 2 stocks remaining",
        ObjectiveCheckType = "AtLeast",
        ObjectiveValueName = "Stocks",
        ObjectiveRequiredValue = 3
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 2,
        Star = 2,
        QuestDescription = "Upgrade units fewer than 25 times",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUpgrades",
        ObjectiveRequiredValue = 24
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 2,
        Star = 3,
        QuestDescription = "Win without losing any stocks",
        ObjectiveCheckType = "AtLeast",
        ObjectiveValueName = "Stocks",
        ObjectiveRequiredValue = 3
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 3,
        Star = 2,
        QuestDescription = "Place fewer than 5 different units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUniqueUnitsPlaced",
        ObjectiveRequiredValue = 4
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Normal",
        ActNumber = 3,
        Star = 3,
        QuestDescription = "Place no more than 2 Secret units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalSecretPlaced",
        ObjectiveRequiredValue = 2
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 3,
        Star = 2,
        QuestDescription = "Place fewer than 4 different units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalUniqueUnitsPlaced",
        ObjectiveRequiredValue = 3
    },
    {
        Gamemode = "Story",
        MapName = "HuecoMundo",
        Difficulty = "Hard",
        ActNumber = 3,
        Star = 3,
        QuestDescription = "Win without placing any Secret units",
        ObjectiveCheckType = "AtMost",
        ObjectiveValueName = "TotalSecretPlaced",
        ObjectiveRequiredValue = 0
    }
}

return function(quests)
    for questId, quest in Parser(rows) do
        quests[questId] = quest
    end
end
