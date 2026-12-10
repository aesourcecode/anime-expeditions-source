local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const PAGE_DISPLAY_NAMES = {
    FishingRodSelection = "Fishing Rods",
    FishingIndex = "Fish Index",
    FishingMilestones = "Milestone Rewards",
    FishingRanks = "Event Ranks"
}
const ORDERED_PAGES = { "FishingRodSelection", "FishingIndex", "FishingMilestones", "FishingRanks" }

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    LockCamera = require(Package.Components.Camera.LockCamera),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    EventProcessor = require(Package.Components.Processors.Event),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    WaterBackground = require(Package.Components.Decals.WaterBackground),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor),
    FishingProfileWindow = require(Package.Components.Fishing.FishingMenu.FishingProfileWindow),
    BattlepassNotification = require(Package.Components.Base.Button.MenuButton.Notifications.Battlepass)
}

type Properties = Block.Properties & {
    Page: Fusion.UsedAs<string>?,

    OnClose: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = {
        SelectedPage = scope:Value()
    }
    local fishingStates = scope:FishingProcessor()
    local pageConstructor = scope:ChildOf(script, menuStates.SelectedPage)
    local hasBattlepassNotification = scope:BattlepassNotification(nil, { DataKey = fishingStates.BattlepassKey })

    scope:Observer(props.Page):onBind(function()
        menuStates.SelectedPage:set(peek(props.Page) or ORDERED_PAGES[1])
    end)

    -- Styling
    local gradient = Colors.Gradients.Fishing
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()

    table.insert(scope, Actions.ToggleControls(false))
    scope:LockCamera(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 500, 0))

    scope:Observer(menuStates.SelectedPage):onChange(function()
        transitionIntro:setPosition(0)
    end)

    -- Viewport Gui
    scope:ViewportGui({
        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                Styling = {
                    scope:Frame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.WaterShadow,
                        BackgroundTransparency = 0,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 80), false)
                            },
                            scope:WaterBackground({
                                Size = UDim2.fromScale(1, 1)
                            })
                        }
                    })
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                }
            })
        })
    })

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,

                Content = {
                    Left = scope:ThemedBlock({
                        Size = UDim2.new(0, 440, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "Color",
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,
                        CornerRadius = UDim.new(),
                        Padding = UDim.new(0, 16),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), true),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            Header = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:MenuHeader({
                                        Text = "Fishing",
                                        Gradient = gradient
                                    })
                                }
                            },
                            Profile = scope:FishingProfileWindow({
                                Gradient = gradient,
                                FishingStates = fishingStates,
                                LayoutOrder = 10
                            }),
                            Pages = scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16),
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 20,

                                StyledBlockConstructor = Components.ThemedBlock,
                                Theme = "Color",
                                BackgroundColor3 = Colors.WaterShadow,
                                BackgroundTransparency = 0,

                                Content = {
                                    scope:ForPairs(
                                        ORDERED_PAGES,
                                        function(use, scope: typeof(scope), index: number, page: string)
                                            local isSelected = scope:IsEqual(menuStates.SelectedPage, page)

                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(1, 0, 0, 80),
                                                    Text = scope:Switch(page)(PAGE_DISPLAY_NAMES, page),
                                                    TextSize = 26,
                                                    Theme = "Fishing",
                                                    Gradient = gradient,
                                                    Outlined = isSelected,
                                                    Selected = isSelected,
                                                    HasDecal = isSelected,

                                                    [OnEvent("Activated")] = function()
                                                        menuStates.SelectedPage:set(page)
                                                    end,

                                                    [Children] = {
                                                        Notification = scope:Computed(function(
                                                            use,
                                                            scope: typeof(scope)
                                                        )
                                                            if
                                                                page ~= "FishingMilestones"
                                                                or not use(hasBattlepassNotification)
                                                            then
                                                                return
                                                            end

                                                            return scope:NotificationIcon({
                                                                ZIndex = 100000
                                                            })
                                                        end)
                                                    }
                                                })
                                        end
                                    )
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 80),
                                Text = "Close",
                                TextSize = 26,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = props.OnClose
                            })
                        }
                    }),
                    Right = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 24),

                        Content = {
                            Header = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 16),
                                ZIndex = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), false),
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), false)
                                    },
                                    scope:ThemedBlock({
                                        Theme = "DarkWater",

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:Icon_26px({
                                                Size = UDim2.fromOffset(52, 52),
                                                Icon = scope:Switch(menuStates.SelectedPage)({
                                                    Default = Images.Icons_26px.Fish,
                                                    FishingIndex = Images.Icons_26px.Search,
                                                    FishingRodSelection = Images.Icons_26px.FishingRod,
                                                    FishingMilestones = Images.Icons_26px.Gift,
                                                    FishingRanks = Images.Icons_26px.Crown
                                                }),
                                                ImageGradient = gradient
                                            })
                                        }
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 4),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:ThemedBlock({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Theme = "Water",
                                                Padding = UDim.new(0, 6),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 2),
                                                        PaddingBottom = UDim.new(0, 2),
                                                        PaddingLeft = UDim.new(0, 8),
                                                        PaddingRight = UDim.new(0, 8)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Fish,
                                                        ImageGradient = gradient
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Fishing Event",
                                                        TextSize = 18,
                                                        TextGradient = gradient,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                }
                                            }),
                                            scope:ShadowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Switch(menuStates.SelectedPage)(
                                                    PAGE_DISPLAY_NAMES,
                                                    menuStates.SelectedPage
                                                ),
                                                TextSize = 40,
                                                TextGradient = Colors.Gradients.SummerWhite
                                            })
                                        }
                                    })
                                }
                            }),
                            scope:ThemedDivider({
                                Theme = "Fishing",
                                LayoutOrder = 10
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:Construct(
                                        pageConstructor,
                                        Utils.merge(props, {
                                            MenuStates = menuStates,
                                            FishingStates = fishingStates,
                                            Gradient = gradient
                                        })
                                    )
                                }
                            })
                        },
                        Overlay = {
                            Transition = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = transitionIntro,
                                ZIndex = 100
                            }
                        },
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                }
            }))
        }
    }))
end
