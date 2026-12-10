local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {}

local function processor(scope: Fusion.Scope, rewards: Fusion.UsedAs<{ Types.RewardEntry }?>, ignoreChance: boolean?)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetTypes = Dependencies.Information.AssetTypes
    local stackedRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards) or {}
        if next(rewards) then
            local assetTypes = use(assetTypes) or {}
            local stackableEntries = {}
            local output = {}

            for _, rewardEntry: Types.RewardEntry in rewards do
                -- Enemy drops keep their own source, chance, and amount in reward
                -- previews.
                if rewardEntry.EnemyName ~= nil then
                    table.insert(output, table.clone(rewardEntry))
                    continue
                end

                local assetName = rewardEntry.Asset
                local stackedEntry = stackableEntries[assetName]

                if not stackedEntry then
                    local newEntry = table.clone(rewardEntry)
                    table.insert(output, newEntry)

                    local isStackable = Actions.IsAssetStackable(assetName)
                    if not isStackable then
                        continue
                    end
                    if not ignoreChance and newEntry.Chance and newEntry.Chance < 100 then
                        continue
                    end

                    stackableEntries[assetName] = newEntry
                    stackedEntry = newEntry
                else
                    local currentAmount = stackedEntry.Amount or 1
                    local toAdd = rewardEntry.Amount or 1
                    stackedEntry.Amount = currentAmount + toAdd
                end

                if rewardEntry.FirstTimeReward then
                    stackedEntry.FirstTimeReward = true
                end
            end
            return output
        end
        return rewards
    end)

    return stackedRewards
end

export type State = typeof(processor())
return processor
