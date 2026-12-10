local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    MusicProcessor = require(Package.Components.Processors.Asset.Music),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

export type Properties = Image.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string?>,
    Shining: Fusion.UsedAs<boolean>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?
}
local DefaultProperties = {
    ScaleType = Enum.ScaleType.Crop,
    ImageTransparency = 0,

    RecordImage = "rbxassetid://100371408474629",
    CenterImage = "rbxassetid://116515531423127"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local musicStates = scope:MusicProcessor(props)

    return scope:Image(Utils.merge(props, {
        Size = UDim2.fromScale(3 / 2, 3 / 2),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Image = DefaultProperties.CenterImage,

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},

            scope:New "UIGradient" {
                Color = scope:ScrollingGradient({
                    ColorSequence = musicStates.AssetGradient
                }),
                Rotation = 45
            },
            scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = DefaultProperties.RecordImage
            })
        }
    }))
end
