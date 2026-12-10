local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)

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

local AreaProcessor = require(Package.Components.Processors.Area)
local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ButtonBase = require(Package.Components.Base.Button),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Checkered = require(Package.Components.Patterns.Checkered),
    FooterInputs = require(Package.Components.Tooltips.Styling.Footer.Inputs),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Shine = require(Package.Components.Effects.Shine),
    AreaProcessor = require(Package.Components.Processors.Area)
}

type Properties = ButtonBase.Properties & {
    AreaStates: AreaProcessor.State?,
    Area: Fusion.UsedAs<string>,
    FavoriteAreas: Fusion.UsedAs<{ [string]: number }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnTeleport: (area: string) -> (),
    OnFavorite: () -> (),
    FavoriteTime: Fusion.UsedAs<number?>?,
    FavoriteLabel: string?,
    OnRemove: ((id: string) -> ())?,
    RemoveIcon: Fusion.UsedAs<string>?,
    RemoveTooltip: Fusion.UsedAs<string>?,
    ActionsDisabled: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    NameProperties: { [any]: any }?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 240),
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local areaStates: AreaProcessor.State = props.AreaStates or scope:AreaProcessor(props)
    local favoriteAreas = props.FavoriteAreas
        or scope:TKeyOf(Dependencies.PlayerData, { "Settings", "FavoriteAreas" }, {})
    local favoriteTime = props.FavoriteTime or scope:KeyOf(favoriteAreas, areaStates.Area)
    local isFavorited = scope:IsValid(favoriteTime)

    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local requiredLevel = scope:KeyOf(areaStates.Info, "RequiredLevel")
    local isLevelLocked = scope:IsLessThan(playerLevel, requiredLevel)
    local tutorialStatus = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Status")
    local tutorialStep = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Step")
    local isTutorialLocked = scope:Computed(function(use)
        local requiredStep = TutorialSteps.AreaSteps[use(areaStates.Area)]
        local status = use(tutorialStatus)
        if not requiredStep or not status then
            return false
        end
        return not Dependencies.Information:IsTutorialStepUnlocked(
            { Status = status, Step = use(tutorialStep) or 0 },
            requiredStep
        )
    end)

    -- Styling
    local button = scope:Value()
    local shineParent = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = scope:Fallback(areaStates.Gradient, Colors.Gradients.White)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = gradient,
            Lifetime = 0.5,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Hovering):onChange(function()
            if peek(buttonStates.Hovering) then
                shine()
            end
        end)
    )
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shine()
            end
        end)
    )

    -- Functions
    local function onFavorite()
        props.OnFavorite(peek(areaStates.Area))
    end

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Interactable = scope:Not(scope:Or(isLevelLocked, isTutorialLocked, props.Disabled)),

        [OnEvent("Activated")] = function()
            props.OnTeleport(peek(areaStates.Area))
        end,

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                Content = {
                    props.Content,

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        HorizontalAlignment = props.HorizontalAlignment,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 18),
                                PaddingRight = UDim.new(0, 18),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Name = scope:StyledTextLabel(Utils.merge({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = areaStates.DisplayName,
                                TextGradient = scope:Switch(buttonStates.Hovering)({
                                    Default = gradient,
                                    [true] = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)
                                }),
                                GradientRotation = 90,
                                TextSize = 28
                            }, props.NameProperties)),
                            Description = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = areaStates.Description,
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                    Default = Enum.TextXAlignment.Left,
                                    [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                    [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                }),
                                LayoutOrder = 10
                            })
                        }
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    },
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(areaStates.Image, "rbxassetid://121488207407066"),
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = 5,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    },
                    shineParent:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(0.5, 0.5, buttonStates.HoverSpring),
                        ZIndex = 10,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(1, 0.5, buttonStates.HoverSpring),
                        ZIndex = 15,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    },
                    scope:Checkered({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0.75,
                        ImageColor3 = Colors.Black,
                        ZIndex = 30,

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    }),
                    -- LeftShine = scope:New "Frame" { Size = UDim2.new(1, 0, 0, 160),
                    -- Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1),
                    -- BackgroundTransparency = 0, ZIndex = 25,

                    --  [Children] = { scope:New "UICorner" { CornerRadius =
                    --  props.CornerRadius, }, scope:New "UIGradient" { Color = gradient,
                    --  Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0,
                    --  1), NumberSequenceKeypoint.new(0.5, 1),
                    --  NumberSequenceKeypoint.new(0.501, 0.8),
                    --  NumberSequenceKeypoint.new(1, 1), }), Rotation = 110, }, }, },
                    --  RightShine = scope:New "Frame" { Size = UDim2.new(1, 0, 0, 160),
                    --  Position = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(1, 1),
                    --  BackgroundTransparency = 0, ZIndex = 25,

                    --  [Children] = { scope:New "UICorner" { CornerRadius =
                    --  props.CornerRadius, }, scope:New "UIGradient" { Color = gradient,
                    --  Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0,
                    --  1), NumberSequenceKeypoint.new(0.5, 1),
                    --  NumberSequenceKeypoint.new(0.501, 0.8),
                    --  NumberSequenceKeypoint.new(1, 1), }), Rotation = 70, }, }, },
                    Hover = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return {
                                scope:StarDecal({
                                    Size = UDim2.fromScale(1, 1),
                                    ImageTransparency = scope:Lerp(1, 0.25, buttonStates.HoverSpring),
                                    ImageColor3 = Colors.White,
                                    ZIndex = 30,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(1, 0),
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = scope:Output(Utils.overlay, gradient)
                                            }),
                                            Rotation = 45
                                        }
                                    }
                                })
                            }
                        end
                    end)
                },
                Overlay = {
                    LevelLocked = scope:Computed(function(use, scope: typeof(scope))
                        if use(isLevelLocked) or use(isTutorialLocked) then
                            local levelText = scope:Output(
                                string.format,
                                Utils.weight(Utils.transparency("Level %i", 0), "ExtraBold"),
                                requiredLevel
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
                                        TextSize = 24,
                                        LayoutOrder = 10
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = if use(isLevelLocked)
                                            then scope:Output(
                                                string.format,
                                                `You must be %s to access this area!`,
                                                formattedText
                                            )
                                            else "Finish your tutorial quests to unlock this area!",
                                        TextSize = 20,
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
                    end),
                    scope:DarkIconButton({
                        Position = UDim2.new(1, -8, 0, 8),
                        AnchorPoint = Vector2.new(1, 0),
                        Icon = Images.Icons_26px.Star,
                        Gradient = scope:Switch(isFavorited)({
                            Default = Colors.Gradients.SolidWhite,
                            [true] = Colors.Gradients.Gold
                        }),
                        GradientRotation = 90,
                        Selected = isFavorited,
                        Interactable = scope:Not(props.ActionsDisabled),
                        ZIndex = -15,

                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [Keys.Tooltip] = scope:Switch(isFavorited)({
                            Default = `Favorite {props.FavoriteLabel or "Area"}`,
                            [true] = `Unfavorite {props.FavoriteLabel or "Area"}`
                        }),

                        [OnEvent("Activated")] = onFavorite
                    }),
                    Remove = scope:Computed(function(use, scope: typeof(scope))
                        if not props.OnRemove then
                            return
                        end
                        return scope:DarkIconButton({
                            Name = "RemoveWaypoint",
                            Position = UDim2.new(1, -56, 0, 8),
                            AnchorPoint = Vector2.new(1, 0),
                            Icon = props.RemoveIcon or Images.Icons_26px.Trash,
                            Enabled = true,
                            Gradient = Colors.Gradients.Red,
                            Interactable = scope:Not(props.ActionsDisabled),
                            ZIndex = -15,

                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                            [Keys.Tooltip] = props.RemoveTooltip or "Remove Waypoint",

                            [OnEvent("Activated")] = function()
                                props.OnRemove(peek(areaStates.Area))
                            end
                        })
                    end),
                    InnerStroke = scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(0, 1),
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.White,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        }
    })))
end
