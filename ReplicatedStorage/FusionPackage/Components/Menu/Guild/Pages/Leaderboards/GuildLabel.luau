local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    GuildProcessor = require(Package.Components.Processors.Guild)
}

type Properties = {
    Index: Fusion.UsedAs<number>,
    Value: Fusion.UsedAs<number>,
    GuildData: Fusion.UsedAs<{}>,
    DisplayedStat: Fusion.UsedAs<string>,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)

    -- States
    local guildStates = scope:GuildProcessor({
        GuildData = props.GuildData
    })
    local statValue = scope:Fallback(props.Value, 0)
    local valueLabelConstructor = scope:Switch(props.DisplayedStat)({
        Default = Components.StyledTextLabel,
        Gold = Components.ItemLabel
    })

    -- Styling
    local gradient = scope:Switch(props.Index)({
        Default = Colors.Gradients.SolidWhite,
        [1] = Colors.Gradients.First,
        [2] = Colors.Gradients.Second,
        [3] = Colors.Gradients.Third
    })
    local isTopRank = scope:Switch(props.Index)({
        Default = false,
        [1] = true,
        [2] = true,
        [3] = true
    })

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 54),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:GuildIcon({
                Size = UDim2.fromScale(1, 1),
                GuildStates = guildStates,
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.5,
                StrokeColor3 = scope:Switch(isTopRank)({
                    Default = Colors.DarkGray,
                    [true] = Colors.Black
                }),
                CornerRadius = UDim.new(0, 6)
            }),
            Name = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local name = use(guildStates.Name)
                    return `[{name}]`
                end),
                TextSize = 22,
                TextTransparency = scope:Switch(isTopRank)({
                    [false] = 0.25,
                    [true] = 0
                }),
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = gradient
                }),
                GradientRotation = 0,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Rank = scope:StyledTextLabel({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local rank = use(props.Index)
                    return `#{rank}`
                end),
                TextSize = scope:Switch(isTopRank)({
                    [false] = 18,
                    [true] = 24
                }),
                TextTransparency = scope:Switch(isTopRank)({
                    [false] = 0.5,
                    [true] = 0
                }),
                TextGradient = gradient,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 20
            }),
            Stat = scope:Computed(function(use, scope: typeof(scope))
                local constructor = use(valueLabelConstructor)
                return constructor(scope, {
                    Size = UDim2.fromOffset(160, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = scope:Output(Utils.formatNumber, statValue),
                    TextSize = 18,
                    TextTransparency = scope:Switch(isTopRank)({
                        [false] = 0.5,
                        [true] = 0
                    }),
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    Item = "Gold",
                    LayoutOrder = 30
                })
            end)
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = scope:Switch(props.Index)({
                Default = Colors.DarkerGray,
                [1] = Colors.White,
                [2] = Colors.White,
                [3] = Colors.White
            }),
            BackgroundTransparency = scope:Switch(props.Index)({
                Default = 0,
                [1] = 0.5,
                [2] = 0.5,
                [3] = 0.5
            }),

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                },
                UIGradient = scope:Computed(function(use, scope: typeof(scope))
                    if use(isTopRank) then
                        return {
                            scope:New "UIGradient" {
                                Color = gradient
                            },
                            scope:DirectionalSpecks({
                                Size = UDim2.fromScale(1, 0.9),
                                Gradient = gradient,
                                Direction = Vector2.xAxis,
                                Count = scope:Switch(props.Index)({
                                    [1] = 12,
                                    [2] = 6,
                                    [3] = 3
                                }),
                                ClipsDescendants = true,
                                ZIndex = -10
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = scope:Switch(props.Index)({
                                    Default = Colors.DarkerGray,
                                    [1] = Colors.White,
                                    [2] = Colors.White,
                                    [3] = Colors.White
                                }),
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient
                                }
                            })
                        }
                    end
                end)
            }
        }
    })
end
