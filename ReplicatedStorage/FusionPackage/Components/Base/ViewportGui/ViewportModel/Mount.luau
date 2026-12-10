local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MountProcessor = require(Package.Components.Processors.Asset.Mount)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MountProcessor = require(Package.Components.Processors.Asset.Mount),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = MountProcessor.Properties & ViewportModel.Properties & {
    MountStates: MountProcessor.State?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    RarityAuraEnabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(600, 600),
    Distance = 5.5,
    Scale = 0.1,
    MaxScale = 0.1,
    RarityAuraEnabled = true,
    ReverseCameraFacing = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mountStates = props.MountStates or scope:MountProcessor(props)

    return scope:ViewportModel(Utils.merge(props, {
        Model = mountStates.Model,
        Animation = mountStates.Animation,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),

        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or mountStates.ViewportOffset,
        CameraOffset = props.CameraOffset or scope:Computed(function(use)
            local cameraOffset = use(mountStates.CameraOffset)
            if use(mountStates.Asset) ~= "Crab" or not cameraOffset then
                return cameraOffset
            end

            local cameraInverse = cameraOffset:Inverse()
            return (CFrame.new(0, 0, -cameraOffset.Position.Magnitude) * cameraInverse.Rotation):Inverse()
        end),
        CameraFOV = props.CameraFOV or mountStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            -- Center only the Crab preview clone; the riding model keeps its authored
            -- pivot.
            if peek(mountStates.Asset) == "Crab" and model.PrimaryPart then
                local pivot = model:GetPivot()
                local bounds = model:GetBoundingBox()
                model.PrimaryPart.PivotOffset =
                    model.PrimaryPart.CFrame:ToObjectSpace(CFrame.new(bounds.Position) * pivot.Rotation)
                model:PivotTo(pivot)
            end

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = scope:RarityAura({
                    Rarity = mountStates.Rarity,
                    Scale = 2,
                    WeldTo = model,
                    Disabled = scope:Not(props.RarityAuraEnabled)
                })
            }
            scope:ScaleVFX(model, props.Scale)

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    }))
end
