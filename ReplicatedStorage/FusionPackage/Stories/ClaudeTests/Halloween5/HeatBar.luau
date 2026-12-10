-- Soul Furnace heat bar (5.0 preview). New HUD piece built on Base.Bar: each bar fills in
-- its own colour over the last one.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Mock = require(script.Parent.Mock)
local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    Bars: Fusion.UsedAs<number>,
    BarSouls: Fusion.UsedAs<number>,
    Hidden: Fusion.UsedAs<boolean>?,
    [any]: any
}

local function barGradient(bar: number): ColorSequence
    return Mock.HeatPalette[(bar - 1) % #Mock.HeatPalette + 1]
end

local function nextBreakthrough(bars: number): (number?, string?)
    for bar = bars + 1, 10 do
        if Mock.Breakthroughs[bar] then
            return bar, Mock.Breakthroughs[bar]
        end
    end
    return nil, nil
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local fillingBar = scope:Computed(function(use)
        return use(props.Bars) + 1
    end)
    local required = scope:Output(Mock.SoulsForBar, fillingBar)
    local progress = scope:Computed(function(use)
        return math.clamp(use(props.BarSouls) / use(required), 0, 1)
    end)
    local soulsLeft = scope:Computed(function(use)
        return math.max(use(required) - use(props.BarSouls), 0)
    end)

    -- Styling
    local gradient = scope:Output(barGradient, fillingBar)
    local previousColor = scope:Computed(function(use)
        local bars = use(props.Bars)
        if bars < 1 then
            return Colors.Black
        end
        return barGradient(bars).Keypoints[1].Value
    end)

    return scope:BlackBlock({
        Size = UDim2.fromOffset(560, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Visible = scope:Not(props.Hidden),
        AutomaticSize = Enum.AutomaticSize.Y,
        Gradient = gradient,
        Padding = UDim.new(0, 6),

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 14)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                [Children] = {
                    scope:Icon_26px({
                        Icon = Images.Icons_26px.Flame,
                        ImageGradient = scope:Output(Utils.overlayGradient, gradient)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Heat",
                        TextSize = 24,
                        TextGradient = scope:Output(Utils.overlayGradient, gradient),
                        LayoutOrder = 1
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use)
                            return `{Utils.formatNumber(use(soulsLeft))} souls to next bar`
                        end),
                        TextSize = 18,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 2,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:DarkTag({
                        Text = scope:Computed(function(use)
                            return `x{use(props.Bars)}`
                        end),
                        TextSize = 18,
                        Gradient = gradient,
                        LayoutOrder = 3
                    })
                }
            }),
            Bar = scope:Bar({
                Size = UDim2.new(1, 0, 0, 14),
                Progress = progress,
                Gradient = gradient,
                BackgroundColor = previousColor,
                Divisions = 0,
                LayoutOrder = 10
            }),
            Next = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use)
                    local bar, text = nextBreakthrough(use(props.Bars))
                    if bar then
                        return `Next breakthrough at {bar} bars: {text}`
                    end
                    return "All breakthroughs reached"
                end),
                TextSize = 18,
                TextTransparency = 0.25,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 20
            })
        }
    })
end
