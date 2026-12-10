local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ButtonBase = require(Package.Components.Base.Button),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    GuildDecal = require(Package.Components.Decals.GuildDecal),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    Page: Fusion.UsedAs<string>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(0, 300, 1, 0),
    DisableScaling = true,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    -- local inputPosition = scope:InputPosition(button, buttonStates.Hovering)

    -- Styling States
    local shineParent = scope:Value()
    local _intro = scope:Intro(12)
    local hoverSpring = scope:Intro(25, nil, nil, buttonStates.Hovering)

    local rawGradient = scope:Switch(props.Page)({
        Create = Colors.Gradients.GuildCreate,
        Join = Colors.Gradients.GuildJoin,
        Leaderboards = Colors.Gradients.GuildLeaderboards
    })
    local gradient = scope:Switch(buttonStates.Hovering)({
        [false] = scope:Output(Utils.overlay, rawGradient, Colors.Black, 0.25),
        [true] = scope:Output(Utils.overlay, rawGradient)
    })
    local icon = scope:Switch(props.Page)({
        Create = "rbxassetid://121613205488523",
        Join = "rbxassetid://120656644477824",
        Leaderboards = "rbxassetid://76721402807915"
    })
    local title = scope:Switch(props.Page)({
        Create = "Create Guild",
        Join = "Join Guild",
        Leaderboards = "Leaderboards"
    })
    local description = scope:Switch(props.Page)({
        Create = "Create a Guild and become the best!",
        Join = "View your invites to join a Guild!",
        Leaderboards = "View the best Guilds of Anime Expeditions!"
    })
    local levelRequirement = scope:Switch(props.Page)({
        Create = Dependencies.Information.GuildInfo.CreationLevelRequirement
    })
    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local isLevelLocked = scope:IsLessThan(playerLevel, levelRequirement)

    -- Functions
    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.75,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 10,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end
    shine()

    scope:Observer(buttonStates.Hovering):onChange(function()
        if peek(buttonStates.Hovering) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Interactable = scope:Not(isLevelLocked),

        Content = {
            props.Content,

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 24),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = title,
                        TextSize = 36,
                        TextGradient = gradient,
                        GradientRotation = 90
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = description,
                        TextSize = 24,
                        TextTransparency = 0,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                },
                Styling = {
                    Icon = scope:New "ImageLabel" {
                        Size = scope:Lerp(UDim2.fromOffset(320, 320), UDim2.fromOffset(360, 360), buttonStates.Spring),
                        Position = UDim2.fromScale(0.5, 0.4),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = scope:Lerp(0, 15, hoverSpring),
                        BackgroundTransparency = 1,
                        Image = icon,
                        ScaleType = Enum.ScaleType.Fit,
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            }
                        }
                    },
                    Fill = shineParent:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        ClipsDescendants = true,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:GuildDecal({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.75,
                                ImageGradient = scope:ScrollingGradient({
                                    ColorSequence = gradient
                                }),
                                GradientTransparency = NumberSequence.new(0, 1),
                                GradientRotation = 90,
                                ImageOffset = Vector2.new(0.9, 0),

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                            -- scope:PointerOutline { Size = UDim2.fromOffset(160, 1000),
                            -- Position = UDim2.fromScale(0, 0.4), AnchorPoint =
                            -- Vector2.new(0.25, 0.5), ImageTransparency = 0.85,

                            --  [Children] = { scope:New "UIGradient" { Color = gradient,
                            --  Transparency = NumberSequence.new(0, 1), Rotation = 90, },
                            --  } }, scope:PointerOutline { Size = UDim2.fromOffset(160,
                            --  1000), Position = UDim2.fromScale(1, 0.4), AnchorPoint =
                            --  Vector2.new(0.75, 0.5), ImageTransparency = 0.85,
                            --  MirrorXAxis = true,

                            --  [Children] = { scope:New "UIGradient" { Color = gradient,
                            --  Transparency = NumberSequence.new(0, 1), Rotation = 90, },
                            --  } },
                        }
                    }),
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.75, hoverSpring),
                        ClipsDescendants = true,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(0, 0.8),
                                Rotation = -90,
                                Offset = scope:Lerp(Vector2.zero, -Vector2.yAxis, hoverSpring)
                            },
                            Shadow = scope:New "ImageLabel" {
                                Size = scope:Lerp(
                                    UDim2.fromScale(1.75, 1.75),
                                    UDim2.fromScale(0, 0),
                                    buttonStates.Spring
                                ),
                                Position = UDim2.fromScale(0.5, 0.4),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = Images.SoftGlow,
                                ImageColor3 = Colors.Black
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.25, 0, hoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(0, 0.25),
                                Rotation = 90
                            }
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        CornerRadius = props.CornerRadius
                    }),

                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    })
                },
                Overlay = {
                    LevelLocked = scope:Computed(function(use, scope: typeof(scope))
                        if use(isLevelLocked) then
                            local levelText = scope:Output(
                                string.format,
                                Utils.weight(Utils.transparency("Level %i", 0), "ExtraBold"),
                                levelRequirement
                            )
                            local formattedText =
                                scope:Output(Utils.color, levelText, scope:KeyOf(gradient, "Keypoints", 1, "Value"))

                            return scope:StyledBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                ZIndex = -10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Locked,
                                        ImageGradient = gradient
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Locked",
                                        TextSize = 28,
                                        LayoutOrder = 10
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Output(
                                            string.format,
                                            `You must be %s to create a guild!`,
                                            formattedText
                                        ),
                                        TextSize = 22,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true,
                                        LayoutOrder = 20
                                    })
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),
                                    BackgroundTransparency = 0.25,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                        end
                    end)
                }
            })
        }
    })))
end
