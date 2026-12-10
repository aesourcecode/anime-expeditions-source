local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledBlock.Properties & ButtonBase.Properties & {
    Player: Fusion.UsedAs<Player>,
    Leaderstats: Fusion.UsedAs<{ string }>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local hasLeaderstats = scope:IsFilled(props.Leaderstats)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(0, 16),
                AutomaticSize = Enum.AutomaticSize.None,
                Text = "Players",
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                StrokeThickness = 0,
                FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            -- PlayerIconPadding = scope:New "Frame" { Size = UDim2.fromOffset(24, 0),
            -- BackgroundTransparency = 1, LayoutOrder = 10, },
            IconPadding = scope:New "Frame" {
                Size = UDim2.fromOffset(18, 0),
                BackgroundTransparency = 1,
                LayoutOrder = 20
            },
            Leaderstats = scope:Computed(function(use, scope: typeof(scope))
                if use(hasLeaderstats) then
                    return scope:ForPairs(
                        scope:StableKeys(props.Leaderstats),
                        function(use, scope: typeof(scope), index: number)
                            local statName = scope:KeyOf(props.Leaderstats, index)

                            return index,
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = statName,
                                    TextSize = 14,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    StrokeThickness = 0,
                                    FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                                    LayoutOrder = 100 + index,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                        end
                    )
                end
            end),
            Overhead = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasLeaderstats) then
                    return scope:ForPairs(
                        { "Level", "Guild" },
                        function(use, scope: typeof(scope), index: number, statName: string)
                            return index,
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = statName,
                                    TextSize = 14,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    StrokeThickness = 0,
                                    FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                                    LayoutOrder = 100 + index,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = scope:Switch(statName)({
                                            Default = 0.5,
                                            Guild = 1.2
                                        })
                                    }
                                })
                        end
                    )
                end
            end)
        },
        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                ZIndex = -10
            }))),
            Fill = scope:RoundFrame({
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.75,
                CornerRadius = props.CornerRadius,
                CornerPosition = Vector2.new(0.5, 0)
            }),
            Highlight = scope:Computed(function(use, scope: typeof(scope))
                if use(buttonStates.Hovering) and not use(buttonStates.Pressing) then
                    return scope:RoundFrame({
                        BackgroundColor3 = Colors.RobloxHighlight,
                        BackgroundTransparency = 0.92,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 0)
                    })
                end
            end)
        }
    }))
end
