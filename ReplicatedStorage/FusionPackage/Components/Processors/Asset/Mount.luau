local Package = script:FindFirstAncestor("FusionPackage")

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
    AssetStates: AssetDataProcessor.State?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Mount"
        }))
    local mountModel = scope:AssetModel(assetStates.Asset)

    -- Equipped
    local equippedMounts = scope:KeyOf(Dependencies.PlayerData, "EquippedMounts")
    local equippedSlotIndex = scope:Computed(function(use, scope: typeof(scope))
        local mountId = use(assetStates.ID)
        if not mountId then
            return
        end

        local equippedMounts = use(equippedMounts) or {}

        for slotIndex, equippedMount in equippedMounts do
            if equippedMount == mountId then
                return slotIndex
            end
        end
    end)
    local _isEquipped = scope:IsValid(equippedSlotIndex)

    return Utils.merge(assetStates, {
        -- Info
        MountSpeed = scope:KeyOf(assetStates.Info, "MountSpeed"),
        SprintSpeed = scope:KeyOf(assetStates.Info, "SprintSpeed"),
        Model = mountModel,
        CameraOffset = scope:AttributeOf(mountModel, "ViewportCamera"),
        Animation = scope:ChildOf(scope:ChildOf(mountModel, "Animations"), "Idle")
    })
end

export type State = typeof(processor())
return processor
