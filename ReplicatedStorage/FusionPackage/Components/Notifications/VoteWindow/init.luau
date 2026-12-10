local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Background = require(Package.Components.Prompts.Styling.Background),
    PlayerIcon = require(script.PlayerIcon)
}

type Properties = {
    Title: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    AcceptText: Fusion.UsedAs<string>?,
    DeclineText: Fusion.UsedAs<string>?,
    DisableDecline: Fusion.UsedAs<boolean>?,
    Players: Fusion.UsedAs<{ Player }>,
    PlayerResponses: Fusion.UsedAs<{
        [Player]: boolean
    }>,
    EndTime: Fusion.UsedAs<number>,
    OnResponse: ((response: boolean) -> nil)?,

    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 8)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = scope:Intro(12)
    local personalResponse = scope:KeyOf(props.PlayerResponses, Players.LocalPlayer)

    local hasTitle = scope:IsValid(props.Title, "string")
    local hasText = scope:IsValid(props.Text, "string")
    local hasEndTime = scope:IsValid(props.EndTime, "number")
    local hasResponded = scope:IsValid(personalResponse, "boolean")

    return scope:New "Frame" {
        Size = UDim2.fromOffset(400, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position or scope:Lerp(UDim2.new(0.5, 0, 0.2, 0), UDim2.new(0.5, 0, 0.15, 0), intro),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    Header = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasTitle) then
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,

                                [Children] = {
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 12),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12),
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 12)
                                            },
                                            Title = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = props.Title,
                                                TextSize = 20,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            })
                                        }
                                    }),
                                    Styling = scope:Sizeless({
                                        ZIndex = -100,

                                        [Children] = scope:RoundFrame({
                                            Size = UDim2.fromScale(1, 1),
                                            CornerRadius = CORNER_RADIUS,
                                            CornerPosition = Vector2.new(0.5, 0),
                                            BackgroundTransparency = 0,
                                            BackgroundColor3 = Colors.DarkerGray
                                        })
                                    })
                                }
                            })
                        end
                    end),

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Labels = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                [Children] = {
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasText) then
                                            return scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = props.Text,
                                                TextSize = 18,
                                                TextTransparency = 0.5,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            })
                                        end
                                    end),
                                    EndTimer = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasEndTime) then
                                            local osTime = scope:ServerTime()
                                            local text = scope:Computed(function(use, scope: typeof(scope))
                                                local osTime = use(osTime)
                                                local endTime = use(props.EndTime) or 0
                                                local timeLeft = math.max(endTime - osTime, 0)
                                                return Utils.formatTimeHMS(timeLeft)
                                            end)

                                            return scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = text,
                                                TextSize = 20,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 5,

                                                [Children] = scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = text,
                                                    TextSize = 20,
                                                    TextTransparency = 0,
                                                    StrokeThickness = 0,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                                                    [Children] = {
                                                        scope:GradientShine({
                                                            Speed = 1,
                                                            Interval = 2
                                                        })
                                                    }
                                                })
                                            })
                                        end
                                    end)
                                }
                            }),
                            PlayerIcons = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 2),
                                Wraps = true,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:Fallback(props.Players, {}),
                                        function(use, scope: typeof(scope), index: number, player: Player)
                                            return index,
                                                scope:PlayerIcon({
                                                    Size = UDim2.fromOffset(56, 56),
                                                    Player = player,
                                                    Response = scope:KeyOf(props.PlayerResponses, player)
                                                })
                                        end
                                    )
                                }
                            })
                        }
                    }),

                    Footer = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 10),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 6),
                                        PaddingRight = UDim.new(0, 6),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 6)
                                    },
                                    Responses = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasResponded) then
                                            return {
                                                Accept = scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(0, 48),
                                                    Text = scope:Fallback(props.AcceptText, "Accept"),
                                                    TextSize = 20,
                                                    Color = Colors.Green,

                                                    [OnEvent("Activated")] = function()
                                                        props.OnResponse(true)
                                                    end
                                                }),
                                                Decline = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(props.DisableDecline) then
                                                        return scope:PrimaryButton({
                                                            Size = UDim2.fromOffset(0, 48),
                                                            Text = scope:Fallback(props.DeclineText, "Decline"),
                                                            TextSize = 20,
                                                            Color = Colors.Red,
                                                            LayoutOrder = 10,

                                                            [OnEvent("Activated")] = function()
                                                                props.OnResponse(false)
                                                            end
                                                        })
                                                    end
                                                end)
                                            }
                                        end
                                    end),
                                    Cancel = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasResponded) then
                                            return scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 48),
                                                Text = "Cancel",
                                                TextSize = 20,
                                                Color = Colors.Gray,

                                                [OnEvent("Activated")] = function()
                                                    props.OnResponse()
                                                end
                                            })
                                        end
                                    end)
                                }
                            }),
                            Styling = scope:Sizeless({
                                ZIndex = -100,

                                [Children] = scope:RoundFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    CornerRadius = CORNER_RADIUS,
                                    CornerPosition = Vector2.new(0.5, 1),
                                    BackgroundTransparency = 0,
                                    BackgroundColor3 = Colors.DarkerGray
                                })
                            })
                        }
                    })
                }
            }),

            Styling = scope:Background({})
        }
    }
end
