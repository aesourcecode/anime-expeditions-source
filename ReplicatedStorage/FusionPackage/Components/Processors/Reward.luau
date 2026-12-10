local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

local function processor(scope: Fusion.Scope, rewardEntry: Fusion.UsedAs<Types.RewardEntry?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local asset = scope:KeyOf(rewardEntry, "Asset")
    local data = scope:Fallback(scope:KeyOf(rewardEntry, "Data"), rewardEntry)
    local assetDataStates = scope:AssetDataProcessor({
        Asset = asset,
        Data = data
    })
    local optimizedType = scope:Switch(assetDataStates.Type)({
        Default = "Default",
        Equipment = "Equipment"
    })
    local gradient = scope:Computed(function(use, scope: typeof(scope))
        local optimizedType = use(optimizedType)

        if optimizedType == "Equipment" then
            local equipmentStates = scope:EquipmentProcessor({
                Asset = asset
            })
            return equipmentStates.Gradient
        end
        return assetDataStates.Gradient
    end)
    local enemyName = scope:KeyOf(rewardEntry, "EnemyName")
    local waveDropInterval = scope:KeyOf(rewardEntry, "WaveDropInterval")

    return Utils.merge(assetDataStates, {
        Entry = rewardEntry,
        Gradient = scope:Flatten(gradient),
        Data = data,
        Amount = scope:KeyOf(rewardEntry, "Amount"),
        Chance = scope:KeyOf(rewardEntry, "Chance"),
        MaxChance = scope:KeyOf(rewardEntry, "MaxChance"),
        Bonus = scope:KeyOf(rewardEntry, "Bonus"),
        FirstTimeReward = scope:KeyOf(rewardEntry, "FirstTimeReward"),

        EnemyName = enemyName,
        IsEnemyDrop = scope:IsValid(enemyName),

        WaveInterval = waveDropInterval,
        WaveStart = scope:KeyOf(rewardEntry, "WaveDropStart"),
        WaveCap = scope:KeyOf(rewardEntry, "WaveDropWaveCap"),
        IsWaveDrop = scope:IsValid(waveDropInterval),

        Buffed = scope:KeyOf(rewardEntry, "Buffed"),
        Sold = scope:KeyOf(rewardEntry, "Sold")
    })
end

export type State = typeof(processor())
return processor
