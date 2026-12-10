local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local Battlepass = {
    DisplayName = "Season 1",
    Gradient = Colors.Gradients.BrightYellow,

    Rewards = {}
}

for index = 1, 50 do
    Battlepass.Rewards[index] = {
        Free = { Asset = "Gem", Amount = 1 },
        Premium = { Asset = "Gem", Amount = 1 }
    }
end

return Battlepass
