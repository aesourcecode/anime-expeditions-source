local ReplicatedFirst = game:GetService("ReplicatedFirst")

local Package = script:FindFirstAncestor("FusionPackage")

local PreloadedAnimations = ReplicatedFirst:FindFirstChild("PreloadedAnimations") or script
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    IsIndexed: Fusion.UsedAs<boolean>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Enemy"
        }))
    local enemyModel = scope:AssetModel(assetStates.Asset)
    local cameraOffset = scope:AttributeOf(enemyModel, "ViewportCamera")
    local autoFrame = scope:AttributeOf(enemyModel, "ViewportAutoFrame")
    local maps = scope:KeyOf(assetStates.Info, "Maps")
    local mapGamemodes = scope:KeyOf(assetStates.Info, "MapGamemodes")
    local enemyType = scope:KeyOf(assetStates.Info, "EnemyType")
    local typeKey = scope:KeyOf(assetStates.Info, "TypeKey")

    local animations = scope:ChildOf(enemyModel, "Animations")
    local animation = scope:Fallback(
        scope:ChildOf(animations, "Walk"),
        scope:ChildOf(animations, "Idle"),
        PreloadedAnimations:FindFirstChild("Walk")
    )

    local isUnlocked = props.IsIndexed
    if isUnlocked == nil then
        local indexData = scope:KeyOf(Dependencies.PlayerData, "Index", "Enemy", assetStates.Asset)
        isUnlocked = scope:KeyOf(indexData, "Obtained")
    end
    local indexChance = scope:Computed(function(use, scope: typeof(scope))
        local typeKey = use(typeKey)
        return Dependencies.Information.Enemies:GetIndexChance(typeKey)
    end)

    return Utils.merge(assetStates, {
        ModelName = assetStates.Asset,
        DisplayName = assetStates.Name,
        Model = enemyModel,
        Animation = animation,

        HasEnemy = assetStates.HasAsset,
        EnemyType = enemyType,
        TypeKey = typeKey,
        Maps = maps,
        MapGamemodes = mapGamemodes,

        AutoFrame = scope:Computed(function(use)
            return use(autoFrame) == true and use(cameraOffset) == nil
        end),
        CameraOffset = cameraOffset,
        Scale = scope:AttributeOf(enemyModel, "Scale"),

        IsIndexed = isUnlocked,
        IndexChance = indexChance
    })
end

export type State = typeof(processor())
return processor
