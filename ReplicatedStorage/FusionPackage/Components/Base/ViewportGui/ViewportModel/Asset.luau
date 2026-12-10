local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX),
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

export type Properties = ViewportModel.Properties & {
    Asset: Fusion.UsedAs<string>?,
    AssetStates: AssetDataProcessor.State?,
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
    RarityAuraEnabled = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates = props.AssetStates or scope:AssetDataProcessor(props)

    return scope:ViewportModel(Utils.merge(props, {
        Model = scope:Computed(function(use, scope: typeof(scope))
            local _asset = use(assetStates.Asset)

            local part = scope:New "Part" {
                Size = Vector3.new(2.5, 2.5, 0.1),
                Transparency = 1,
                Anchored = true,
                CanCollide = false,
                CanQuery = false,
                CanTouch = false
            }
            local surfaceGui = scope:New "SurfaceGui" {
                PixelsPerStud = 80,
                Face = Enum.NormalId.Front,
                ZOffset = 1,
                Parent = part,

                [Children] = {
                    scope:AssetIcon({
                        Size = UDim2.fromScale(1, 1),
                        AssetStates = assetStates,
                        Amount = props.Amount,
                        StrokeThickness = 6,
                        IntroSpring = 1
                    })
                }
            }
            return scope:New "Model" {
                PrimaryPart = part,

                [Children] = part
            }
        end),
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),
        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or assetStates.ViewportOffset,
        CameraOffset = props.CameraOffset or assetStates.CameraOffset,
        CameraFOV = props.CameraFOV or assetStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = scope:RarityAura({
                    Rarity = assetStates.Rarity,
                    Scale = 1.25,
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
