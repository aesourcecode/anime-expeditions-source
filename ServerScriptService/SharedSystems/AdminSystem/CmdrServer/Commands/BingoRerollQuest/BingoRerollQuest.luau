return {
    Name = "BingoRerollQuest",
    Aliases = { "BingoRerollQuest" },
    Description = "Test rerolling a Bingo quest slot for Gold",
    Group = "Custom",
    Args = {
        {
            Type = "integer",
            Name = "Slot",
            Description = "Bingo slot to reroll (1-25)"
        }
    },
    ClientRun = function(_context, slotIndex: number)
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
        local Actions = require(FusionPackage:WaitForChild("Actions"))

        Actions.FireEventReplica("BingoEvent", "RerollQuest", slotIndex)
        return `Requested Bingo reroll of slot {slotIndex}`
    end
}
