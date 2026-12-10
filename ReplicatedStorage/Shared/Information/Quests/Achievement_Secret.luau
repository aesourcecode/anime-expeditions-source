local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Category = {}
local blacklistedUnits = { "Griffith" }
local forcedUnits = { "GriffithSilver", "GriffithFemto", "IchigoVasto" }

Category.CategoryInfo = {
    DisplayName = "Secrets",
    Gradient = Colors.Gradients.Secret,

    HideFromMenu = true,
    Repeatable = false,
    DataRequired = false,
    IsAchievement = true,
    ObtainmentSearch = "Quest"
}

Category.Quests = {
    SecretManiac = {
        DisplayName = `Secret Maniac`,
        Repeatable = false,

        Objectives = {
            DuplicateSecret = {
                Type = "Summon",
                Description = "Summon the same Secret-rarity unit $Goal times.",

                Goal = 3,
                CountMode = "MaxDuplicates",
                GroupField = "AssetName",

                Conditions = {
                    { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" },
                    { CheckType = "Equals", Value = "Secret", ValueName = "AssetRarity" }
                }
            }
        },
        Rewards = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "Gem", Amount = 500 },
            { Asset = "SecretManiacTitle", Amount = 1 }
        }
    }
}

local StaticQuests = {
    SecretManiac = {
        DisplayName = `Secret Maniac`,
        Repeatable = false,

        Objectives = {
            DuplicateSecret = {
                Type = "Summon",
                Description = "Summon the same Secret-rarity unit $Goal times.",

                Goal = 3,
                CountMode = "MaxDuplicates",
                GroupField = "AssetName",

                Conditions = {
                    { CheckType = "Equals", Value = "Unit", ValueName = "AssetType" },
                    { CheckType = "Equals", Value = "Secret", ValueName = "AssetRarity" }
                }
            }
        },
        Rewards = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "Gem", Amount = 500 },
            { Asset = "SecretManiacTitle", Amount = 1 }
        }
    }
}

function Category.GenerateQuest(unitName: string)
    local Information = require(Shared:WaitForChild("Information"))
    local unitInfo = Information:GetAsset(unitName)
    if not unitInfo then
        warn(`Unit info not found for {unitName}`)
        return
    end

    local questInfo = {
        DisplayName = `Obtain {unitInfo.DisplayName}`,
        Description = `Obtain the Secret-rarity ${unitName} for exclusive rewards!`,
        Repeatable = false,

        Objectives = {
            ObtainAsset = {
                Type = "OwnAsset",
                Description = `Obtain ${unitName}`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", Value = unitName, ValueName = "Asset" }
                }
            }
        },
        Rewards = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "Gem", Amount = 500 }
        }
    }
    Category.AddSpecialRewards(unitName, questInfo)
    return questInfo
end

function Category.AddSpecialRewards(unitName: string, questInfo: {})
    local Information = require(script:FindFirstAncestor("Information"))

    local bannerAsset, titleAsset = `{unitName}Banner`, `{unitName}Title`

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
        end
    end
end

function Category.UpdateQuests()
    local Information = require(Shared:WaitForChild("Information"))
    local quests = table.clone(StaticQuests)

    for unitName, unitInfo in Information.AssetTypes.Unit.Info do
        if not table.find(forcedUnits, unitName) then
            if unitInfo.Rarity ~= "Secret" or unitInfo.Hidden then
                continue
            end
            if Information.Evolutions:IsEvolvedUnit(unitName) then
                continue
            end
            if table.find(blacklistedUnits, unitName) then
                continue
            end
        end

        local update = unitInfo.Update or 0
        if update > Information.Update then
            continue
        end

        quests[unitName] = Category.GenerateQuest(unitName)
    end

    if not TableUtils.DeepCompare(Category.Quests, quests) then
        Category.Quests = quests
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Category)
    end
end
Nodes.INFORMATION_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))
Nodes.ASSET_INFO_LOADED:Connect(Utils:GetDeferredCallback(Category.UpdateQuests, 0.1))

return Category
