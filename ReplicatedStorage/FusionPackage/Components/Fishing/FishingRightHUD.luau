local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    DraggableSlot = require(Package.Components.Base.Slot.Draggable),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    KeyLabel = require(Package.Components.Labels.Key),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PlayerExpBar = require(Package.Components.HUD.BottomHUD.PlayerExpBar),
    Message = require(Package.Components.HUD.Message),
    YenMessage = require(Package.Components.HUD.Game.YenMessage),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = ThemedBlock.Properties & {
    SlotSize: Fusion.UsedAs<UDim2>?,
    OnSlotActivated: ((slotIndex: number, assetData: Types.UnitData?, assetId: Types.UnitID?) -> nil)?,
    OnSlotSwapped: ((from: number, to: number) -> ())?,
    BindActions: boolean?
}
local DefaultProperties: Properties = {
    BindActions = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    const mapStates = Shared.GameMapStates
    const hasDifficulty = scope:IsValid(mapStates.Difficulty, "string")
    const isStageInfoEnabled = scope:Computed(function(use)
        const gamemode = use(mapStates.Gamemode)
        return gamemode ~= "Lobby" and gamemode ~= "Sandbox"
    end)
    const isAutoPlayDisabled =
        scope:Switch(mapStates.Gamemode)(Dependencies.Information.AutoPlayUtils.BlacklistedGamemodes, false)
    const eventId = scope:KeyOf(Dependencies.GameState, "Parameters", "EventId")
    const gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
    const eventDirectory = scope:ChildOf(Package.Components.Gamemodes, eventId)
    const gamemodeDirectory = scope:ChildOf(Package.Components.Gamemodes, gamemode)
    const contentConstructor =
        scope:Fallback(scope:ChildOf(eventDirectory, "RightHUD"), scope:ChildOf(gamemodeDirectory, "RightHUD"))
    const gamemodeContent = scope:Construct(contentConstructor, {
        MapStates = mapStates
    })

    -- Styling
    local gradient = Colors.Gradients.Cyan

    -- Functions
    local function onEquipRod()
        Actions.Fishing_EquipRod()
    end

    return scope:Block({
        Size = UDim2.new(0, 480, 1, 0),
        AutomaticSize = Enum.AutomaticSize.None,

        [Children] = {
            props[Children],

            scope:ThemedBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                SlotSize = UDim2.fromOffset(108, 108),

                Content = {
                    props.Content,

                    Top = scope:Block({
                        Size = scope:Switch(Shared.PreferredInput)({
                            Default = UDim2.fromScale(1, 1),
                            [Enum.PreferredInput.Touch] = UDim2.fromScale(1, 0.35)
                        }),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:KeyOf(gamemodeContent, "Top")
                        }
                    }),
                    Center = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = scope:Switch(Shared.PreferredInput)({
                            Default = Enum.VerticalAlignment.Center,
                            [Enum.PreferredInput.Touch] = Enum.VerticalAlignment.Top
                        }),
                        Padding = UDim.new(0, 6),
                        LayoutOrder = 50,

                        Content = {
                            scope:Block({
                                Size = UDim2.fromOffset(0, 17),
                                AutomaticSize = Enum.AutomaticSize.X,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.FishingRod,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = 90
                                            }
                                        }
                                    }),
                                    Gamemode = scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = mapStates.GamemodeDisplayName,
                                        TextSize = 20,
                                        TextTransparency = 0.1,
                                        TextGradient = gradient,
                                        GradientRotation = 90,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 10
                                    }),
                                    Name = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = mapStates.Label,
                                        TextSize = 20,
                                        TextTransparency = 0.1,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 4)
                                            }
                                        }
                                    })
                                }
                            }),
                            Difficulty = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasDifficulty) then
                                    return scope:StyledBlock({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                        Padding = UDim.new(0, 4),
                                        LayoutOrder = 10,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 64),
                                                PaddingRight = UDim.new(0, 12),
                                                PaddingTop = UDim.new(0, 6),
                                                PaddingBottom = UDim.new(0, 6)
                                            },
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = mapStates.DifficultyLabel,
                                                TextSize = 18,
                                                TextTransparency = 0.1,
                                                TextGradient = mapStates.DifficultyGradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                LayoutOrder = 15
                                            })
                                        },
                                        Styling = scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0.25,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                },
                                                scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new(1, 0)
                                                }
                                            }
                                        }
                                    })
                                end
                            end),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 6)
                                    },
                                    UnitManager = scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = "Unit Manager",
                                        TextSize = 22,
                                        Color = Colors.DeepBlue,

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("UnitManager")
                                        end,

                                        Overlay = {
                                            Key = scope:KeyLabel({
                                                AnchorPoint = Vector2.new(0.2, 0.2),
                                                Input = "ToggleUnitManager",
                                                ZIndex = 20
                                            })
                                        }
                                    }),
                                    StageInfo = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(isStageInfoEnabled) then
                                            return
                                        end

                                        return scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Text = "Stage Info",
                                            TextSize = 22,
                                            Color = Colors.Yellow,
                                            LayoutOrder = 10,

                                            [OnEvent("Activated")] = function()
                                                Actions.ToggleMenu("StageInfo")
                                            end,

                                            Overlay = {
                                                Key = scope:KeyLabel({
                                                    AnchorPoint = Vector2.new(0.2, 0.2),
                                                    Input = "ToggleStageInfo",
                                                    ZIndex = 20
                                                })
                                            }
                                        })
                                    end),
                                    AutoPlay = scope:Computed(function(use, scope: typeof(scope))
                                        if use(isAutoPlayDisabled) then
                                            return
                                        end

                                        return scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Text = scope:Switch(Shared.AutoPlayEnabled)({
                                                Default = "Auto Play",
                                                [true] = "Auto Playing"
                                            }),
                                            TextSize = 22,
                                            Outlined = Shared.AutoPlayEnabled,
                                            Gradient = Colors.Gradients.BrightGreen,
                                            PaddingLeft = UDim.new(0, 4),
                                            PaddingRight = UDim.new(0, 4),
                                            LayoutOrder = 15,

                                            [OnEvent("Activated")] = function()
                                                Actions.SetAutoPlayEnabled(not peek(Shared.AutoPlayEnabled))
                                            end,

                                            Content = scope:DarkIconButton({
                                                Icon = Images.Icons_26px.Settings,
                                                LayoutOrder = -10,

                                                [Keys.Tooltip] = "Settings",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = function()
                                                    Actions.ToggleMenu("AutoPlaySettings")
                                                end
                                            })
                                        })
                                    end),
                                    Sandbox = scope:Computed(function(use, scope: typeof(scope))
                                        if use(mapStates.Gamemode) ~= "Sandbox" then
                                            return
                                        end

                                        return scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Text = "Sandbox Controls",
                                            TextSize = 22,
                                            Color = Colors.Green,
                                            LayoutOrder = 20,

                                            [OnEvent("Activated")] = function()
                                                Actions.ToggleMenu("SandboxControls")
                                            end
                                        })
                                    end),
                                    GamemodeContent = scope:KeyOf(gamemodeContent, "Buttons")
                                }
                            })
                        }
                    }),
                    Bottom = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                },

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                }
            })
        }
    })
end
