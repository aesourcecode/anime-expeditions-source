local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    LeaderboardDisplay = require(FusionPackage.Components.Menu.LeaderboardDisplay)
}

local scope = scoped(Fusion, State, Components)
local displays = scope:Tagged("LeaderboardDisplay")

scope:ScreenGui({
    Name = "LeaderboardDisplay",
    DisplayOrder = 10,

    [Children] = {
        scope:ForValues(displays, function(use, scope: typeof(scope), display: BasePart)
            return scope:LeaderboardDisplay({
                Adornee = display,
                Parent = display
            })
        end)
    }
})
