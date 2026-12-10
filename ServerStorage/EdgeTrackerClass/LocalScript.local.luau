local trackerClass = require(game:GetService("ReplicatedStorage"):WaitForChild("EdgeTrackerClass"))

local newTracker = trackerClass.new({
    Player = game.Players.LocalPlayer
})
newTracker:Track(game.Workspace:WaitForChild("Part"))
