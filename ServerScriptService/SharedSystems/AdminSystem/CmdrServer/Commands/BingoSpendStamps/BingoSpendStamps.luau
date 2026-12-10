return {
    Name = "BingoSpendStamps",
    Aliases = { "BingoSpendStamps" },
    Description = "Test spending Stamps on the Bingo board",
    Group = "Custom",
    Args = {
        {
            Type = "integer",
            Name = "Amount",
            Description = "Stamps to spend"
        }
    },
    ClientRun = function(_context, stampAmount: number)
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
        local Actions = require(FusionPackage:WaitForChild("Actions"))

        Actions.FireEventReplica("BingoEvent", "SpendStamps", stampAmount)
        return `Requested Bingo spend of {stampAmount} Stamp(s)`
    end
}
