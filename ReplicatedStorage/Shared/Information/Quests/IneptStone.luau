local Elements = require(script.Parent.Parent.Elements)

local objectives = {}
local elements = Elements:GetAllValid()
table.sort(elements)

for index, element in elements do
    objectives[element] = {
        Type = "IneptStoneElement",
        Description = element,
        Goal = 15,
        LayoutOrder = index
    }
end

return {
    CategoryInfo = {
        DisplayName = "Inept Stone",
        DataRequired = true,
        ServerControlled = true,
        HideFromMenu = true
    },
    Quests = {
        Charge = {
            DisplayName = "Charge the Inept Stone",
            Description = "Win stages with equipped units to earn 15 points in every element.",
            Claimable = false,
            ServerControlled = true,
            Objectives = objectives,
            Rewards = {
                { Asset = "PhilosophersStone", Amount = 1 }
            }
        }
    }
}
