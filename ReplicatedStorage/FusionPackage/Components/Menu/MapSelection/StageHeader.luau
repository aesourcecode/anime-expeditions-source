local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    FlowLabel = require(Package.Components.Labels.FlowLabel)
}

type Properties = Block.Properties & {
    Header: Fusion.UsedAs<string>,
    Title: Fusion.UsedAs<string>,
    Subtitle: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    SubtitleGradient: Fusion.UsedAs<ColorSequence>,
    DisableIntro: boolean?,

    TextScale: Fusion.UsedAs<number>?,
    CompassSize: Fusion.UsedAs<UDim2>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 24),

    TextScale = 1,
    CompassSize = UDim2.fromOffset(64, 64)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local compassIntro = if props.DisableIntro then 1 else scope:Intro(12)
    local hasSubtitle = scope:IsValid(props.Subtitle)

    if not props.DisableIntro then
        scope:Observer(props.Title):onChange(function()
            compassIntro:setPosition(0)
        end)
        scope:Observer(props.Header):onChange(function()
            compassIntro:setPosition(0)
        end)
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:CompassHeader({
                Size = props.CompassSize,
                Intro = compassIntro,
                ImageGradient = props.Gradient,
                GradientRotation = 90,

                [Children] = scope:New "UIGradient" {}
            }),
            Labels = scope:Block({
                Size = UDim2.fromScale(0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Header = scope:FlowLabel({
                        Text = props.Header,
                        TextSize = scope:Lerp(0, 20, props.TextScale),
                        TextGradient = props.Gradient,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    Title = scope:SplitTextLabel({
                        Size = UDim2.new(1, 0, 0, 32),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Title,
                        TextSize = scope:Lerp(0, 32, props.TextScale),
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    }),
                    scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 4),
                        BackgroundTransparency = 1,
                        LayoutOrder = 15
                    },
                    Subtitle = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubtitle) then
                            return scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = props.Subtitle,
                                TextSize = scope:Lerp(0, 24, props.TextScale),
                                TextGradient = props.SubtitleGradient,
                                LayoutOrder = 20
                            })
                        end
                    end)
                }
            })
        }
    }))
end
