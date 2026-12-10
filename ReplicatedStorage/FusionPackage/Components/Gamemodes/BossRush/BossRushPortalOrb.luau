local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UICorner = require(Package.Components.Base.UICorner),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Chain = require(Package.Components.Decals.Chain),
    DarkTag = require(Package.Components.Labels.DarkTag),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UIParticles = require(Package.Components.UIParticles.UIParticles)
}

export type Properties = Frame.Properties & {
    Index: Fusion.UsedAs<number>,
    IsFilled: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(0.3, 0.3),
    BackgroundTransparency = 0,
    BackgroundColor3 = Colors.Black,
    Gradient = Colors.Gradients.EclipseCorruption,
    IsFilled = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local gradient = props.Gradient

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = UDim.new(1, 0)
            },
            scope:Stroke({
                Inset = 5,
                Thickness = 3,
                Color = Colors.White,
                CornerRadius = UDim.new(1, 0),

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = 45
                }
            }),

            Index = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = props.Index,
                TextSize = 24,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                ZIndex = 10
            }),

            Filled = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.IsFilled) then
                    return
                end

                return {
                    scope:UIParticles({
                        Size = UDim2.fromScale(1.25, 1.25),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Preset = "BossRushPortalIndicator_Portal",
                        Gradient = gradient
                    })
                }
            end)
        }
    }))
end
