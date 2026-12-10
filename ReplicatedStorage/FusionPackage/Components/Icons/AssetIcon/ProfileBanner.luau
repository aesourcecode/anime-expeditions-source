local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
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
    ImageTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local bannerStates = scope:ProfileBannerProcessor(props)

    return scope:Image(Utils.merge(props, {
        Size = UDim2.fromScale(1, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 0,
        BackgroundColor3 = Colors.Black,
        Image = scope:Fallback(bannerStates.Image, ""),

        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = UDim.new(0.1, 0)
            },
            scope:New "UIGradient" {
                Color = ColorSequence.new(Colors.White, Colors.Black),
                Rotation = 90
            },
            scope:ShineDecal({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = props.ImageTransparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0.1, 0)
                    },
                    scope:GradientShine({
                        Color = bannerStates.AssetGradient,
                        Speed = 0.25,
                        Interval = 1,
                        Rotation = 90
                    })
                }
            }),
            scope:Stroke({
                Inset = 3,
                Thickness = 6,
                Transparency = scope:Lerp(0.75, 1, props.ImageTransparency),
                Color = Colors.White,
                CornerRadius = UDim.new(0.1, 0),
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Color = bannerStates.AssetGradient
                }
            }),
            scope:Stroke({
                Inset = 1,
                Thickness = 2,
                Transparency = props.ImageTransparency,
                CornerRadius = UDim.new(0.1, 0),
                ZIndex = 20
            })
        }
    }))
end
