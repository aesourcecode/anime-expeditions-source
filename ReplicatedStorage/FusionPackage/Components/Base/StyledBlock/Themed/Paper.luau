local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Noise = require(Package.Components.Patterns.Noise),
    Image = require(Package.Components.Base.Image)
}

export type Properties = StyledBlock.Properties & {
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HasDecal: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.PaperPrimary,
    StrokeColor = Colors.PaperHighlight,
    ShadowColor = Colors.PaperShadow,
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    StrokeThickness = 2,
    CornerRadius = Constants.CornerRadius.Block
}

local function Paper(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props)
            }
        },
        scope:Image({
            Size = UDim2.fromScale(1, 1),
            Image = Images.VignetteOverlay,
            ImageColor3 = props.ShadowColor,
            ImageTransparency = scope:Lerp(0.5, 1, props.BackgroundTransparency),
            ScaleType = Enum.ScaleType.Stretch,
            ZIndex = 5,

            [Children] = {
                scope:UICorner(props)
            }
        }),
        scope:Noise({
            Size = UDim2.fromScale(1, 1),
            ImageColor3 = props.BackgroundColor3,
            ImageTransparency = 0.85,
            ZIndex = 10
        }),
        OuterStroke = scope:Stroke({
            Thickness = props.StrokeThickness,
            Color = props.ShadowColor,
            StrokeTransparency = props.StrokeTransparency,
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius
        }),
        InnerStroke = scope:Stroke({
            Thickness = props.StrokeThickness,
            Inset = props.StrokeThickness,
            Color = props.StrokeColor,
            Transparency = scope:Lerp(0.5, 1, props.StrokeTransparency),
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius
        }),
        InnerStroke2 = scope:Stroke({
            Thickness = 4,
            Inset = 4 + props.StrokeThickness,
            Color = props.ShadowColor,
            Transparency = scope:Lerp(0.8, 1, props.StrokeTransparency),
            CornerRadius = props.CornerRadius,
            BottomLeftRadius = props.BottomLeftRadius,
            BottomRightRadius = props.BottomRightRadius,
            TopLeftRadius = props.TopLeftRadius,
            TopRightRadius = props.TopRightRadius
        }),

        Decal = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.HasDecal) then
                return
            end

            local intro = scope:Intro(8)

            return scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = scope:Lerp(UDim2.fromOffset(-8, -24), UDim2.fromOffset(-8, -8), intro),
                BackgroundTransparency = 1,
                ZIndex = -100,

                [Children] = Paper(
                    scope,
                    Utils.merge(props, {
                        BackgroundColor3 = Colors.PaperMedium,
                        HasDecal = false
                    })
                )
            }
        end)
    }
end
return Paper
