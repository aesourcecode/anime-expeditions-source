local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitGrid = require(Package.Components.Menu.UnitManager.UnitGrid),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    Placement: Fusion.UsedAs<"Left" | "Right">,
    Visible: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isAutoUpgradePaused = scope:KeyOf(Dependencies.GamePlayerState, "AutoUpgradePaused")
    local isPhantomPlacementPaused = scope:KeyOf(Dependencies.GamePlayerState, "PhantomPlacementPaused")

    -- Styling
    local deviceScale = scope:DeviceScale()
    -- Replays the intro whenever the cached menu is shown again
    local intro = scope:Intro(20, nil, nil, props.Visible)
    local gradient = Colors.Gradients.BrightBlue

    local initialAnchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0.1, 0.5),
        Default = Vector2.new(0.9, 0.5)
    })
    local anchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0, 0.5),
        Default = Vector2.new(1, 0.5)
    })

    local function onSellAllUnits()
        scope:ConfirmationPrompt({
            Title = "Sell All Confirmation",
            Text = `Are you sure you would like to sell all of your placed units?`,
            SubText = Utils.transparency(Utils.color(`You will NOT be able to undo this action!`, Colors.Red), 0),
            DeclineText = `Sell All`,
            Icon = Images.Icons_26px.Trash,
            StackOrder = 2,

            OnDecline = Actions.UnitManagerSellAll,
            OnCancel = function() end
        })
    end

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Visible = props.Visible,
        Parent = props.Parent,

        [Children] = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = scope:Switch(props.Placement)({
                    Default = Enum.HorizontalAlignment.Right,
                    ["Left"] = Enum.HorizontalAlignment.Left
                }),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = scope:Lerp(1, 0.1, intro),
                        BackgroundColor3 = Colors.Black,
                        Active = true,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0.25),
                                    NumberSequenceKeypoint.new(0.75, 0),
                                    NumberSequenceKeypoint.new(1, 0)
                                })
                            },
                            scope:New "UIPadding" {
                                PaddingRight = scope:InsetPadding("Right", nil, true)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromOffset(660, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = scope:Lerp(1, 0, intro),
                                BackgroundColor3 = Colors.DarkerGray,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 24),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                                        PaddingBottom = UDim.new(0, 24),
                                        PaddingLeft = UDim.new(0, 24),
                                        PaddingRight = UDim.new(0, 24)
                                    },
                                    Text = scope:Block({
                                        VerticalAlignment = Enum.VerticalAlignment.Center,

                                        [Children] = {
                                            scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Unit Manager",
                                                TextSize = 36,
                                                TextGradient = gradient,
                                                GradientRotation = 90,
                                                StrokeThickness = 3,
                                                TextXAlignment = Enum.TextXAlignment.Left
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Click on a Unit to Select",
                                                TextSize = 20,
                                                TextTransparency = 0.5,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    Buttons = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            PauseAutoUpgrade = scope:PrimaryButton({
                                                Size = UDim2.new(1, 0, 0, 56),
                                                Gradient = scope:Switch(isAutoUpgradePaused)({
                                                    Default = Colors.Gradients.Cyan,
                                                    [true] = Colors.Gradients.Red
                                                }),
                                                Text = scope:Switch(isAutoUpgradePaused)({
                                                    Default = "Active",
                                                    [true] = "Paused"
                                                }),
                                                Label = "Auto Upgrading",
                                                TextSize = 22,

                                                [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                                                [Keys.Tooltip] = scope:Switch(isAutoUpgradePaused)({
                                                    Default = "Pause",
                                                    [true] = "Resume"
                                                }),

                                                [OnEvent("Activated")] = function()
                                                    Actions.UnitManager_PauseAutoUpgrade(not peek(isAutoUpgradePaused))
                                                end,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            PausePhantomPlacement = scope:PrimaryButton({
                                                Size = UDim2.new(1, 0, 0, 56),
                                                Gradient = scope:Switch(isPhantomPlacementPaused)({
                                                    Default = Colors.Gradients.Cyan,
                                                    [true] = Colors.Gradients.Red
                                                }),
                                                Text = scope:Switch(isPhantomPlacementPaused)({
                                                    Default = "Active",
                                                    [true] = "Paused"
                                                }),
                                                Label = "Phantom Placing",
                                                TextSize = 22,
                                                LayoutOrder = 10,

                                                [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                                                [Keys.Tooltip] = scope:Switch(isPhantomPlacementPaused)({
                                                    Default = "Pause",
                                                    [true] = "Resume"
                                                }),

                                                [OnEvent("Activated")] = function()
                                                    Actions.UnitManager_PausePhantomPlacement(
                                                        not peek(isPhantomPlacementPaused)
                                                    )
                                                end,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            Settings = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(56, 56),
                                                Color = Colors.Gray,
                                                Icon = Images.Icons_26px.Settings,
                                                TextSize = 22,
                                                LayoutOrder = 100,

                                                [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                                                [Keys.Tooltip] = "Settings",

                                                [OnEvent("Activated")] = function()
                                                    Actions.ViewSettingsCategory("Units")
                                                end
                                            })
                                        }
                                    })
                                }
                            }),
                            Content = scope:UnitGrid(Utils.merge(props, {
                                Size = UDim2.fromOffset(660, 0)
                            })),

                            Footer = scope:Block({
                                Size = UDim2.fromOffset(660, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                BackgroundTransparency = scope:Lerp(1, 0, intro),
                                BackgroundColor3 = Colors.DarkerGray,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),
                                ClipsDescendants = true,
                                LayoutOrder = 30,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    },
                                    Close = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Color = Colors.Gray,
                                        Text = "Close",
                                        TextSize = 24,
                                        LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                            local placement = use(props.Placement) or "Right"
                                            return if placement == "Right" then 1 else 3
                                        end),

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("UnitManager")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    UnitPerformance = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Gradient = Colors.Gradients.BrightBlue,
                                        Text = "Unit Stats",
                                        TextSize = 24,
                                        LayoutOrder = 2,

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("UnitPerformance")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    SellAll = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Color = Color3.fromRGB(255, 46, 46),
                                        Text = "Sell All",
                                        TextSize = 24,
                                        LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                            local placement = use(props.Placement) or "Right"
                                            return if placement == "Right" then 3 else 1
                                        end),

                                        [OnEvent("Activated")] = onSellAllUnits,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        }
                    })
                }
            })
        }
    })
end
