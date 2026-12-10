local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    TraitProcessor = require(Package.Components.Processors.Trait),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    OnConfirm: (unitId: string) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = Prompt(
        scope,
        Utils.merge(props, {
            Constructor = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                -- States
                local selectedUnitId = scope:Value(peek(props.UnitID))
                local isUnitSelected = scope:IsValid(selectedUnitId)

                -- Processors
                local unitStates = scope:UnitProcessor({
                    ID = selectedUnitId
                })
                local traitStates = scope:TraitProcessor({
                    Trait = "Unbound"
                })

                -- Styling
                local _intro = scope:Intro(12)
                local deviceScale = scope:DeviceScale()
                local component = scope:Value()
                local _inputPosition = scope:Spring(scope:InputPosition(component), 60)
                local gradient = Colors.Gradients.Shenron

                -- Functions
                local function selectUnit()
                    scope:UnitSelectionPrompt({
                        Title = "Dragon's Wish",
                        Gradient = gradient,
                        Filters = {
                            Tag = {
                                DBZCategory = true
                            },
                            Blacklist = {
                                Trait = "Unbound"
                            }
                        },
                        OnSelect = function(unitId: string)
                            selectedUnitId:set(unitId)
                        end
                    })
                end
                local function promptConfirmation()
                    local thread = coroutine.running()
                    local textScope = scope.deriveScope(scope, Fusion, State, Components)
                    scope:ConfirmationPrompt({
                        Title = "Wish Confirmation",
                        Text = textScope:Computed(function(use, scope: typeof(scope))
                            local unitName = use(unitStates.Name)
                            local formattedName = Utils.weight(Utils.transparency(unitName, 0), "ExtraBold")
                            return `Are you sure you would like to apply Unbound to {formattedName}?`
                        end),
                        SubText = Utils.color(
                            Utils.transparency("You will NOT be able to change this selection!", 0),
                            Colors.Red
                        ),
                        AcceptText = "Confirm",
                        DelayTime = 3,
                        StackOrder = 2,

                        OnClose = function()
                            textScope:doCleanup()
                        end,
                        OnAccept = function()
                            coroutine.resume(thread, true)
                        end,
                        OnCancel = function()
                            coroutine.resume(thread, false)
                        end
                    })
                    return coroutine.yield()
                end
                local function confirm()
                    local isConfirmed = promptConfirmation()
                    if not isConfirmed then
                        return
                    end

                    props.OnConfirm(peek(selectedUnitId))
                    promptScope:doCleanup()
                end

                return component:set(scope:Menu({
                    Size = UDim2.fromOffset(880, 540),
                    Position = props.Position,
                    AnchorPoint = props.AnchorPoint,
                    Title = "Dragon's Wish",
                    Gradient = gradient,
                    DeviceScale = deviceScale,
                    LayoutOrder = props.LayoutOrder,
                    ZIndex = props.ZIndex,
                    Parent = props.Parent,

                    OnClose = function()
                        promptScope:doCleanup()
                    end,

                    [Children] = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        [Children] = {
                            Content = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 24),

                                Content = {
                                    scope:ThemedBlock({
                                        Theme = "Outlined",
                                        Gradient = gradient,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Select a unit to receive the Unbound trait",
                                                TextSize = 22,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            })
                                        }
                                    }),
                                    scope:Slot({
                                        Size = UDim2.fromOffset(180, 180),
                                        AssetType = "Unit",
                                        Asset = unitStates.Asset,
                                        Data = unitStates.Data,
                                        DisplayType = "Inventory",
                                        [OnEvent("Activated")] = selectUnit,

                                        InnerChildren = {
                                            scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                BackgroundColor3 = Colors.White,
                                                BackgroundTransparency = 0.75,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = Constants.CornerRadius.Slot
                                                    },
                                                    scope:GradientShine({
                                                        Color = gradient,
                                                        Speed = 0.5,
                                                        Interval = 1,
                                                        Rotation = -90
                                                    }),
                                                    scope:Stroke({
                                                        Thickness = 3,
                                                        Color = Colors.White,
                                                        Transparency = 0.5,
                                                        CornerRadius = Constants.CornerRadius.Slot,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = scope:ScrollingGradient({
                                                                ColorSequence = gradient
                                                            }),
                                                            Rotation = 45
                                                        }
                                                    }),
                                                    scope:Stroke({
                                                        Thickness = 3,
                                                        Color = Colors.White,
                                                        Transparency = 0,
                                                        CornerRadius = Constants.CornerRadius.Slot,

                                                        [Children] = scope:GradientShine({
                                                            Color = gradient,
                                                            Speed = 0.5,
                                                            Interval = 1,
                                                            Rotation = -90
                                                        })
                                                    })
                                                }
                                            }
                                        }
                                    })
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.9,
                                    ClipsDescendants = true,
                                    ZIndex = -10,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 0),
                                                NumberSequenceKeypoint.new(0.2, 1),
                                                NumberSequenceKeypoint.new(0.8, 1),
                                                NumberSequenceKeypoint.new(1, 0)
                                            }),
                                            Rotation = 90
                                        },
                                        scope:Flow({
                                            Size = UDim2.fromScale(2, 1),
                                            Position = UDim2.fromScale(0.5, 1),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Velocity = 0.04,
                                            Length = 0.8,
                                            Transparency = 0.75,
                                            Gradient = gradient
                                        }),
                                        scope:Flow({
                                            Size = UDim2.fromScale(2, 2),
                                            Position = UDim2.fromScale(0.5, 1),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Velocity = 0.12,
                                            Length = 1.6,
                                            Transparency = 0.85,
                                            Gradient = gradient
                                        }),
                                        scope:DirectionalSpecks({
                                            Gradient = gradient,
                                            Count = 20,
                                            Direction = -Vector2.yAxis
                                        }),
                                        PointerOutline = scope:New "Frame" {
                                            Size = UDim2.fromScale(1.1, 1.1),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            BackgroundTransparency = 1,
                                            ClipsDescendants = true,

                                            [Keys.Parallax] = true,

                                            [Children] = {
                                                scope:PointerOutline({
                                                    Position = UDim2.fromScale(0.9, 0.25),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    ImageTransparency = 0.95,
                                                    MirrorXAxis = true,

                                                    [Children] = {
                                                        scope:New "UIGradient" {
                                                            Color = scope:ScrollingGradient({
                                                                ColorSequence = gradient
                                                            }),
                                                            Rotation = 45
                                                        }
                                                    }
                                                }),
                                                scope:PointerOutline({
                                                    Position = UDim2.fromScale(0.1, 0.25),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    ImageTransparency = 0.95,

                                                    [Children] = scope:New "UIGradient" {
                                                        Color = scope:ScrollingGradient({
                                                            ColorSequence = gradient
                                                        }),
                                                        Rotation = 45
                                                    }
                                                })
                                            }
                                        },
                                        DivinityOutline = scope:New "Frame" {
                                            Size = UDim2.fromScale(1.05, 1.05),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            BackgroundTransparency = 1,
                                            ClipsDescendants = true,

                                            [Keys.Parallax] = true,

                                            [Children] = scope:DivinityOutline({
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                ImageTransparency = 0.95,

                                                [Children] = scope:New "UIGradient" {
                                                    Color = scope:ScrollingGradient({
                                                        ColorSequence = gradient
                                                    }),
                                                    Rotation = 45
                                                }
                                            })
                                        }
                                    }
                                },

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            }),
                            Footer = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 36),
                                        PaddingRight = UDim.new(0, 36)
                                    },
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(360, 72),
                                        Text = "Apply Unbound",
                                        TextSize = 26,
                                        Icon = traitStates.Icon,
                                        IconSize = UDim2.fromOffset(40, 40),
                                        Gradient = gradient,
                                        Disabled = scope:Not(isUnitSelected),
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = confirm
                                    })
                                },
                                Styling = {
                                    scope:RoundFrame({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        CornerRadius = Constants.CornerRadius.Menu,
                                        CornerPosition = Vector2.new(0.5, 1)
                                    })
                                }
                            })
                        }
                    })
                }))
            end
        })
    )

    return promptScope
end
