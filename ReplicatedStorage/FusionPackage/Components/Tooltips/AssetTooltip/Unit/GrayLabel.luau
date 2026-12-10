local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    FormattedStatName = require(Package.Components.Processors.String.FormattedStatName)
}

type Properties = StyledBlock.Properties & {
    Stat: Fusion.UsedAs<string>?,
    Value: Fusion.UsedAs<Types.UnitName>?,
    TextSize: Fusion.UsedAs<number>?,
    StrokeColor: Fusion.UsedAs<Color3>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 36),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0.5,
    TextSize = 18,
    StrokeColor = Colors.DarkGray,
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local statValue = scope:FormattedStat(props)
    local statLabel = scope:FormattedStatName(props)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            ValueLabel = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = statValue,
                TextSize = props.TextSize,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            })
        },

        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = props.StrokeColor,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius
            })
            -- scope:Stroke { Thickness = 3, Inset = 5, Color = Colors.White, Transparency =
            -- 0.95, CornerRadius = props.CornerRadius, },
        },
        Overlay = {
            props.Overlay,

            StatLabel = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.45),
                Text = statLabel,
                TextSize = scope:Computed(function(use, scope: typeof(scope))
                    local textSize = use(props.TextSize) or DefaultProperties.TextSize
                    return textSize * (16 / 18)
                end),
                TextColor3 = Color3.fromRGB(168, 168, 168),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            })
        }
    }))
end
