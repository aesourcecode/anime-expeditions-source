local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

const FRAME_THICKNESS = 36
const REQUIRED_COUNT = 16

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Prompt = require(Package.Components.Base.Prompt),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ButtonBase = require(Package.Components.Base.Button),
    UIShadow = require(Package.Components.Base.UIShadow),
    UICorner = require(Package.Components.Base.UICorner),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    Noise = require(Package.Components.Patterns.Noise),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = Prompt.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    ClearOnInput = true,
    SinkInput = false
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    Prompt(
        promptScope,
        Utils.merge(props, {
            Constructor = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                -- States
                local unitStates = scope:UnitProcessor({ Asset = "Sho" })
                local itemStates = scope:ItemProcessor({ Asset = "TornPhoto" })

                -- Styling
                local intro = scope:Intro(12)

                -- Functions
                local function onSelectStage()
                    Actions.ViewGamemode("InfernalCult")
                    promptScope:doCleanup()
                end

                return {
                    scope:StyledBlock({
                        Size = scope:Lerp(UDim2.fromOffset(880, 560), UDim2.fromOffset(880, 560), intro),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = scope:Lerp(UDim2.fromScale(0.5, 0.6), UDim2.fromScale(0.5, 0.5), intro),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Padding = UDim.new(0, 12),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 24),
                                PaddingBottom = UDim.new(0, 24),
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 24)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Fallen Angel's Photo",
                                        TextSize = 24,
                                        StrokeColor = Colors.PaperShadow,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    })
                                }
                            }),
                            scope:ThemedDivider({
                                Theme = "Dotted",
                                ImageColor3 = Colors.PaperMedium,
                                LayoutOrder = 5
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 24),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:ThemedBlock({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Theme = "PaperShadow",
                                        BackgroundColor3 = Colors.PaperMedium,
                                        StrokeColor = Colors.PaperMedium,
                                        -- ClipsDescendants = true,

                                        Styling = {
                                            scope:Block({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Wraps = true,
                                                ZIndex = 9,

                                                [Children] = {
                                                    scope:ForPairs(
                                                        table.create(REQUIRED_COUNT, true),
                                                        function(use, scope: typeof(scope), index: number)
                                                            local cornerRadius = scope:Switch(index)({
                                                                Default = UDim.new(),
                                                                [1] = Constants.CornerRadius.Block,
                                                                [4] = Constants.CornerRadius.Block,
                                                                [13] = Constants.CornerRadius.Block,
                                                                [16] = Constants.CornerRadius.Block
                                                            })
                                                            local cornerProperty = scope:Switch(index)({
                                                                [1] = "TopLeftRadius",
                                                                [4] = "TopRightRadius",
                                                                [13] = "BottomLeftRadius",
                                                                [16] = "BottomRightRadius"
                                                            })
                                                            local isOwned =
                                                                scope:IsGreaterThan(itemStates.OwnedAmount, index - 1)

                                                            return index,
                                                                scope:Frame({
                                                                    Size = UDim2.fromScale(0.25, 0.25),
                                                                    BackgroundTransparency = scope:Switch(isOwned)({
                                                                        Default = 0.1,
                                                                        [true] = 1
                                                                    }),
                                                                    BackgroundColor3 = Colors.PaperShadow,

                                                                    [Children] = {
                                                                        Stroke = scope:Computed(function(
                                                                            use,
                                                                            scope: typeof(scope)
                                                                        )
                                                                            if use(isOwned) then
                                                                                return
                                                                            end

                                                                            return scope:Stroke({
                                                                                Thickness = 1,
                                                                                Inset = 1,
                                                                                Transparency = 0.75,
                                                                                Color = Colors.PaperMedium
                                                                            })
                                                                        end),
                                                                        UICorner = scope:Computed(function(
                                                                            use,
                                                                            scope: typeof(scope)
                                                                        )
                                                                            local cornerProperty = use(cornerProperty)
                                                                            if not cornerProperty then
                                                                                return
                                                                            end

                                                                            local cornerRadius = use(cornerRadius)
                                                                            local cornerProps = {
                                                                                [cornerProperty] = cornerRadius
                                                                            }
                                                                            return scope:UICorner(cornerProps)
                                                                        end)
                                                                    }
                                                                })
                                                        end
                                                    )
                                                }
                                            }),

                                            scope:ModelDisplay({
                                                Model = unitStates.Model,
                                                ModelOffset = unitStates.ViewportOffset,
                                                -- ImageTransparency = 0.25,
                                                -- ShadowTransparency = 0.75,
                                                AnimationSpeed = 0,
                                                CameraRotation = -0.25,
                                                CameraDistance = 8.5,
                                                ZIndex = 6
                                            }),
                                            scope:UIParticles({
                                                Preset = "Feathers",
                                                ZIndex = 15
                                            }),
                                            scope:Image({
                                                Size = UDim2.fromScale(1, 1),
                                                Image = Dependencies.Information.Maps.PreviewInfo.BeniBossRush.PreviewImage,
                                                ScaleType = Enum.ScaleType.Crop,
                                                ZIndex = 5,

                                                [Children] = scope:UICorner({
                                                    CornerRadius = Constants.CornerRadius.Block
                                                })
                                            })
                                        },
                                        [Children] = {
                                            scope:New "UIAspectRatioConstraint" {}
                                        }
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Padding = UDim.new(0, 12),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Theme = "PaperShadow",
                                                BackgroundColor3 = Colors.PaperMedium,
                                                StrokeColor = Colors.PaperMedium,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 8),
                                                        PaddingBottom = UDim.new(0, 8),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Instructions",
                                                        TextSize = 18,
                                                        StrokeColor = Colors.PaperShadow,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                }
                                            }),
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Theme = "PaperShadow",
                                                BackgroundColor3 = Colors.PaperMedium,
                                                StrokeTransparency = 1,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                                VerticalAlignment = Enum.VerticalAlignment.Top,
                                                Padding = UDim.new(0, 12),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:ThemedBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Theme = "PaperShadow",
                                                        BackgroundColor3 = Colors.PaperMedium,
                                                        StrokeColor = Colors.PaperMedium,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:SplitTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = "Clear $Gamemode_InfernalCult stages to obtain $TornPhoto .",
                                                                TextSize = 18,
                                                                StrokeColor = Colors.PaperShadow,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.SemiBold
                                                                ),
                                                                Processors = TextProcessors.Quest
                                                            })
                                                        }
                                                    }),
                                                    scope:ThemedBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Theme = "PaperShadow",
                                                        BackgroundColor3 = Colors.PaperMedium,
                                                        StrokeColor = Colors.PaperMedium,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:SplitTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = `Collect {REQUIRED_COUNT}x $TornPhoto to restore $Sho's photo`,
                                                                TextSize = 18,
                                                                StrokeColor = Colors.PaperShadow,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.SemiBold
                                                                ),
                                                                Processors = TextProcessors.Quest
                                                            })
                                                        }
                                                    }),
                                                    scope:ThemedBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Theme = "PaperShadow",
                                                        BackgroundColor3 = Colors.PaperMedium,
                                                        StrokeColor = Colors.PaperMedium,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:SplitTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = "Bring the completed photo back to $Shinra at $StoryFlamingMonastery to obtain $Sho !",
                                                                TextSize = 18,
                                                                StrokeColor = Colors.PaperShadow,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.SemiBold
                                                                ),
                                                                Processors = TextProcessors.Quest
                                                            })
                                                        }
                                                    })
                                                },
                                                Styling = {},
                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    }
                                                }
                                            }),
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 24),
                                                Theme = "PaperShadow",
                                                BackgroundColor3 = Colors.PaperMedium,
                                                StrokeColor = Colors.PaperMedium,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:AssetIcon({
                                                        Size = UDim2.fromOffset(80, 80),
                                                        Text = scope:Computed(function(use)
                                                            local ownedAmount = use(itemStates.OwnedAmount) or 0
                                                            local requiredAmount = REQUIRED_COUNT
                                                            local clampedAmount =
                                                                math.clamp(ownedAmount, 0, requiredAmount)
                                                            return `{clampedAmount}/{requiredAmount}x`
                                                        end),
                                                        TextSize = 22,
                                                        AssetStates = itemStates,
                                                        ItemStates = itemStates,
                                                        HasTooltip = true,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:PrimaryButton({
                                                        Size = UDim2.fromScale(1, 0),
                                                        Text = "Infernal Stage",
                                                        TextSize = 22,
                                                        Gradient = Colors.Gradients.Light,
                                                        LayoutOrder = 10,

                                                        [OnEvent("Activated")] = onSelectStage,

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill,
                                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                        }
                                                    })
                                                }
                                            })
                                        }
                                    })
                                }
                            })
                        },
                        Styling = {
                            scope:Frame({
                                Size = UDim2.new(1, FRAME_THICKNESS * 2, 1, FRAME_THICKNESS * 2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),

                                [Children] = {
                                    scope:New "TextButton" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 1,
                                        Text = ""
                                    },
                                    scope:UIParticles({
                                        Preset = "ShoPhotoFrame",
                                        ZIndex = 110
                                    }),
                                    scope:UIShadow({
                                        Color = Colors.Black,
                                        Transparency = 0.5,
                                        BlurRadius = UDim.new(0, 64)
                                    }),
                                    scope:Frame({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Color3.fromHex("#261D10"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(1, -4, 1, -4),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#5F4927"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(1, -8, 1, -8),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#392B17"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(1, -FRAME_THICKNESS, 1, -FRAME_THICKNESS),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#4C3A1F"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(1, -FRAME_THICKNESS * 2 + 8, 1, -FRAME_THICKNESS * 2 + 8),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#5F4927"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Frame({
                                        Size = UDim2.new(1, -FRAME_THICKNESS * 2 + 4, 1, -FRAME_THICKNESS * 2 + 4),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#3D2E19"),
                                        BackgroundTransparency = 0
                                    }),
                                    scope:Noise({
                                        Size = UDim2.new(1, -FRAME_THICKNESS * 2, 1, -FRAME_THICKNESS * 2),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Color3.fromHex("#D6C1A4"),
                                        BackgroundTransparency = 0,
                                        ImageTransparency = 1
                                    }),
                                    scope:Image({
                                        Size = UDim2.new(1, -FRAME_THICKNESS * 2, 1, -FRAME_THICKNESS * 2),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Image = Images.VignetteOverlay,
                                        ImageColor3 = Color3.fromHex("#C2A277"),
                                        ImageTransparency = 0,
                                        ScaleType = Enum.ScaleType.Stretch
                                    }),
                                    scope:Image({
                                        Size = UDim2.new(1, -FRAME_THICKNESS * 2, 1, -FRAME_THICKNESS * 2),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Image = Images.VignetteOverlay,
                                        ImageColor3 = Color3.fromHex("#C2A277"),
                                        ImageTransparency = 0,
                                        ScaleType = Enum.ScaleType.Stretch
                                    }),
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = FRAME_THICKNESS + 2,
                                        Transparency = 0.75,
                                        LineJoinMode = Enum.LineJoinMode.Miter
                                    }),
                                    scope:Stroke({
                                        Thickness = 4,
                                        Inset = FRAME_THICKNESS + 6,
                                        Transparency = 0.9,
                                        LineJoinMode = Enum.LineJoinMode.Miter
                                    })
                                }
                            })
                        },
                        Overlay = {
                            scope:CloseButton({
                                Position = UDim2.new(1, 12, 0, -12),
                                AnchorPoint = Vector2.xAxis,

                                [OnEvent("Activated")] = function()
                                    promptScope:doCleanup()
                                end
                            })
                        },
                        [Children] = {
                            scope:New "UIScale" {
                                Scale = scope:DeviceScale()
                            }
                        }
                    })
                }
            end
        })
    )
    return promptScope
end
