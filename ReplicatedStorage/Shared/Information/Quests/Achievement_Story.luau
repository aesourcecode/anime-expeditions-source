local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))
local ProfileBanners = require(Shared:WaitForChild("Information"):WaitForChild("ProfileBanners"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Story",
    Gradient = Colors.Gradients.Story,

    HideFromMenu = true,
    Repeatable = false,
    DataRequired = false,
    IsAchievement = true,
    ObtainmentSearch = "Quest"
}

Category.Quests = {}

function Category.UpdateQuests()
    local quests = {}

    for mapIndex, mapName in Maps:GetOrderedMaps("Story") do
        local mapInfo = Maps.PreviewInfo[mapName]
        if not mapInfo then
            continue
        end

        quests[mapName] = {
            DisplayName = mapInfo.DisplayName,
            Description = `Complete all acts of $Story{mapName} on Hard difficulty.`,
            Repeatable = false,

            Objectives = {},
            Rewards = {
                { Asset = "TraitReroll", Amount = 5 },
                { Asset = "Gem", Amount = 500 }
            }
        }

        if ProfileBanners[`{mapName}Banner`] then
            table.insert(quests[mapName].Rewards, { Asset = `{mapName}Banner`, Amount = 1 })
        end

        for act, actName in Maps:GetOrderedActs("Story", mapName) do
            local compactActName = string.gsub(actName, " ", "")
            quests[mapName].Objectives[`Finish{compactActName}`] = {
                Type = "FinishMap",
                Description = `Complete {actName} of $Story{mapName} on Hard difficulty.`,

                Goal = 1,
                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Story", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                    { CheckType = "Equals", Value = actName, ValueName = "ActName" },
                    { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" }
                }
            }
        end
    end
    if not TableUtils.DeepCompare(Category.Quests, quests) then
        Category.Quests = quests
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Category)
    end
end
Nodes.INFORMATION_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))
Nodes.ASSET_INFO_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))

return Category
