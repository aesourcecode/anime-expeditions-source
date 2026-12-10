local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameUnitBuffsProcessor = require(Package.Components.Processors.GameUnit.GameUnitBuffs),
    CanScroll = require(Package.Components.Processors.CanScroll),
    BuffLabel = require(Package.Components.Prompts.UnitBuffs.BuffLabel)
}

type Properties = {
    GameUnitID: Fusion.UsedAs<string?>,
    [any]: any
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = innerScope(parentScope, Fusion, State, Components)

    local buffs = scope:GameUnitBuffsProcessor(props.GameUnitID)
    local buffCount = scope:Length(buffs)
    local isEmpty = scope:IsEqual(buffCount, 0)

    local scrollingFrame = scope:Value()
    local canScroll = scope:CanScroll(scrollingFrame)
    local scrollSpring = scope:Spring(
        scope:Switch(canScroll)({
            [false] = 0,
            [true] = 1
        }),
        25
    )

    scope:PromptWindow({
        Size = UDim2.fromOffset(480, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(),
        HideCloseButton = true,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Unit Buffs"
            }),
            Content = scope:Block({
                Size = UDim2.new(1, 0, 0, 400),
                AutomaticSize = Enum.AutomaticSize.None,
                ClipsDescendants = true,

                [Children] = scrollingFrame:set(scope:New "ScrollingFrame" {
                    Size = UDim2.fromScale(1, 1),
                    CanvasSize = UDim2.fromScale(1, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 8,
                    ScrollBarImageColor3 = Colors.White,
                    ScrollBarImageTransparency = scope:Lerp(1, 0, scrollSpring),
                    ClipsDescendants = false,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.None
                        },
                        scope:New "UIListLayout" {
                            SortOrder = Enum.SortOrder.LayoutOrder,
                            Padding = UDim.new(0, 12)
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = scope:Spring(
                                scope:Switch(canScroll)({
                                    [false] = UDim.new(0, 12),
                                    [true] = UDim.new(0, 12 + 8)
                                }),
                                25
                            )
                        },
                        Empty = scope:Computed(function(use, scope: typeof(scope))
                            if use(isEmpty) then
                                local cornerRadius = UDim.new(0, 6)

                                return scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12),
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingRight = UDim.new(0, 12)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "No Buffs",
                                            TextSize = 22,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            TextWrapped = true,
                                            LayoutOrder = 10
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "Received buffs will be displayed here!",
                                            TextSize = 18,
                                            TextTransparency = 0.5,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextWrapped = true,
                                            LayoutOrder = 20
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = scope:New "UICorner" {
                                                CornerRadius = cornerRadius
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.Gray,
                                            CornerRadius = cornerRadius
                                        }),
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Transparency = 0.5,
                                            CornerRadius = cornerRadius
                                        })
                                    }
                                })
                            end
                        end),
                        BuffLabels = scope:ForPairs(
                            buffs,
                            function(use, scope: typeof(scope), buffId: string, buffStates)
                                return buffId,
                                    scope:BuffLabel({
                                        BuffStates = buffStates
                                    })
                            end
                        )
                    }
                })
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(200, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
