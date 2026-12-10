local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = {
    Label: Fusion.UsedAs<string>,
    Remaining: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3>,
    Impact: Fusion.UsedAs<boolean>?,
    Transparency: Fusion.UsedAs<number>?,
    UIScale: Fusion.UsedAs<number>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    Parent: Instance?
}

local DisplayNames = {
    ERUPTION = "Eruption",
    ROAR = "Roar",
    ["BREAK GAZE"] = "Break Gaze"
}
local ImpactColor = Color3.fromRGB(255, 246, 191)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Warning state
    local label = scope:Computed(function(use)
        local text = use(props.Label)
        return DisplayNames[text] or text
    end)
    local countdown = scope:Computed(function(use)
        if use(props.Impact) then
            return "Impact"
        end
        return string.format("%.1fs", math.max(0, use(props.Remaining)))
    end)

    -- Styling
    local transparency = props.Transparency or 0
    local titleGradient = scope:Computed(function(use)
        local color = if use(props.Impact) then ImpactColor else use(props.Color)
        return ColorSequence.new(color:Lerp(Colors.White, 0.8), color)
    end)
    local timerColor = scope:Computed(function(use)
        local urgent = use(props.Impact) or use(props.Remaining) <= 0.5
        return if urgent then ImpactColor else Colors.White
    end)

    return scope:ThemedBlock({
        Name = "AttackWarning",
        Size = UDim2.fromOffset(190, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 2),
        Theme = "Black",
        CornerRadius = UDim.new(0, 8),
        BackgroundTransparency = scope:Lerp(0.18, 1, transparency),
        StrokeTransparency = scope:Lerp(0.3, 1, transparency),
        Interactable = false,
        Parent = props.Parent,

        [Children] = {
            scope:New "UIScale" {
                Scale = props.UIScale or 1
            }
        },

        Styling = scope:Stroke({
            Thickness = 2,
            Inset = 1,
            CornerRadius = UDim.new(0, 8),
            Color = props.Color,
            Transparency = scope:Lerp(0.65, 1, transparency),
            ZIndex = -90
        }),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 10),
                PaddingRight = UDim.new(0, 10),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8)
            },
            AttackName = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = label,
                TextSize = 24,
                TextWrapped = true,
                TextGradient = titleGradient,
                FontFace = Font.fromName("FredokaOne"),
                TextTransparency = transparency,
                StrokeTransparency = transparency,
                StrokeThickness = 2.5,
                RichText = false,
                LayoutOrder = 10
            }),
            Countdown = scope:Block({
                Size = UDim2.fromOffset(0, 26),
                AutomaticSize = Enum.AutomaticSize.X,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 6),
                LayoutOrder = 20,

                [Children] = {
                    scope:Icon_26px({
                        Icon = Images.Icons_26px.Clock,
                        ImageColor3 = timerColor,
                        ImageTransparency = transparency,
                        LayoutOrder = 10
                    }),
                    Time = scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 26),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = countdown,
                        TextSize = 20,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextColor3 = timerColor,
                        TextTransparency = transparency,
                        StrokeTransparency = transparency,
                        StrokeThickness = 2,
                        RichText = false,
                        LayoutOrder = 20
                    })
                }
            })
        }
    })
end
