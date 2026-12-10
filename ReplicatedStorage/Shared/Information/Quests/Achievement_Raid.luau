local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Raid",
    Gradient = Colors.Gradients.Raid,

    HideFromMenu = true,
    Repeatable = false,
    DataRequired = false,
    IsAchievement = true,
    ObtainmentSearch = "Quest"
}

Category.Quests = {}

function Category.GenerateQuest(mapName: string)
    local mapInfo = Maps.PreviewInfo[mapName]
    local mapDisplayName = mapInfo.DisplayName

    local questInfo = {
        DisplayName = `{mapDisplayName}`,
        Description = `Complete all acts of $Raid{mapName}.`,
        Repeatable = false,

        Objectives = {},
        Rewards = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "Gem", Amount = 500 }
        }
    }

    for act, actName in Maps:GetOrderedActs("Raid", mapName) do
        local compactActName = string.gsub(actName, " ", "")

        questInfo.Objectives[`Finish{compactActName}`] = {
            Type = "FinishMap",
            Description = `Complete {actName} of $Raid{mapName}.`,

            Goal = 1,
            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Raid", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                { CheckType = "Equals", Value = actName, ValueName = "ActName" }
            }
        }
    end

    return questInfo
end

function Category.AddSpecialRewards(mapName: string): boolean
    local Information = require(script:FindFirstAncestor("Information"))

    local questInfo = Category.Quests[mapName]
    local bannerAsset, titleAsset = `{mapName}Banner`, `{mapName}Title`
    local hasChanged = false

    for _, asset in { bannerAsset, titleAsset } do
        if not Information:GetAsset(asset) then
            continue
        end

        for _, rewardEntry in questInfo.Rewards do
            if rewardEntry.Asset == asset then
                asset = nil
            end
        end

        if asset then
            table.insert(questInfo.Rewards, { Asset = asset, Amount = 1 })
            hasChanged = true
        end
    end
    return hasChanged
end

function Category.UpdateQuests()
    local hasChanged = false

    for mapIndex, mapName in Maps:GetOrderedMaps("Raid") do
        if not Category.Quests[mapName] then
            Category.Quests[mapName] = Category.GenerateQuest(mapName)
        end
        if Category.AddSpecialRewards(mapName) then
            hasChanged = true
        end
    end
    if hasChanged then
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Category)
    end
end
Nodes.INFORMATION_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))
Nodes.ASSET_INFO_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))

return Category
