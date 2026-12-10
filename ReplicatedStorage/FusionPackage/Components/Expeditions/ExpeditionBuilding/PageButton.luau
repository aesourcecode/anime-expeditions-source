local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks)
}

type Properties = {
    Page: Fusion.UsedAs<string>,
    BuildingStates: ExpeditionBuildingProcessor.State,
    RequiredUpgrade: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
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
    local buildingStates = props.BuildingStates

    local isLocked = scope:IsLessThan(buildingStates.Upgrade, props.RequiredUpgrade)

    -- Styling States
    local shineParent = scope:Value()
    local _intro = scope:Intro(12)
    local hoverSpring = scope:Intro(25, nil, nil, buttonStates.Hovering)

    local gradient = scope:Switch(isLocked)({
        [true] = Colors.Gradients.DarkGrey,
        [false] = scope:Switch(props.Page)({
            ScrapEquipment = Colors.Gradients.GuildCreate,
            ForgeEquipment = Colors.Gradients.GuildJoin,
            RerollEquipment = Colors.Gradients.FireGradient,
            ResearchProjects = Colors.Gradients.BrightBlue,
            Default = props.Gradient
        })
    })
    local title = scope:Switch(props.Page)({
        ScrapEquipment = "Scrap Equipment",
        ForgeEquipment = "Forge Equipment",
        RerollEquipment = "Reroll Equipment",
        UpgradeTree = "Upgrade Tree",
        ResearchProjects = "Research Projects",
        ExpeditionShop = "Expedition Shop"
    })
    local description = scope:Switch(props.Page)({
        ScrapEquipment = "Break down equipment into forging materials!",
        ForgeEquipment = "Craft new equipment using equipment scraps!",
        RerollEquipment = "Strengthen equipment by rerolling their stats!",
        UpgradeTree = "Allocate Research Points to unlock permanent upgrades!",
        ResearchProjects = "Complete Research Projects to earn bonus rewards for playing Expeditions!",
        ExpeditionShop = "Purchase useful items using Expedition Coins!"
    })
    local icon = scope:Switch(props.Page)({
        ScrapEquipment = Images.Icons_26px.Anvil,
        ForgeEquipment = Images.Icons_26px.Anvil,
        RerollEquipment = Images.Icons_26px.Anvil,
        UpgradeTree = Images.Icons_26px.Upgrade,
        ResearchProjects = Images.Icons_26px.Search,
        ExpeditionShop = Images.Icons_26px.Coins,
        Default = Images.Icons_26px.RightArrow
    })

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
        Interactable = scope:Not(isLocked),

        Content = {
            props.Content,

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 24),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(52, 52),
                        Icon = icon,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    Text = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = title,
                                TextSize = 36,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                StrokeThickness = 4
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Switch(isLocked)({
                                    [false] = description,
                                    [true] = scope:Output(
                                        string.format,
                                        "Unlocked at Building Level %i",
                                        props.RequiredUpgrade
                                    )
                                }),
                                TextSize = 22,
                                TextTransparency = 0.25,
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    })
                },
                Styling = {
                    Fill = shineParent:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        ClipsDescendants = true,
                        ZIndex = -10,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.25, hoverSpring),
                        ClipsDescendants = true,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(0, 0.8),
                                Rotation = -90
                            },
                            Shadow = scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1.75, 1.75),
                                Position = UDim2.fromScale(0.5, 0.4),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = Images.SoftGlow,
                                ImageColor3 = Colors.Black
                            },
                            scope:PointerOutline({
                                Size = UDim2.fromOffset(200, 1000),
                                Position = UDim2.fromScale(0, 0.5),
                                AnchorPoint = Vector2.new(0, 0.5),
                                ImageTransparency = 0.85,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new(0, 1),
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:DivinityOutline({
                                Size = UDim2.fromScale(1, 1.2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = 0.85,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new(0, 1),
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:PointerOutline({
                                Size = UDim2.fromOffset(200, 1000),
                                Position = UDim2.fromScale(1, 0.5),
                                AnchorPoint = Vector2.new(1, 0.5),
                                ImageTransparency = 0.85,
                                MirrorXAxis = true,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new(0, 1),
                                        Rotation = 90
                                    }
                                }
                            }),
                            Effects = scope:Computed(function(use, scope: typeof(scope))
                                if not use(isLocked) then
                                    return scope:DirectionalSpecks({
                                        Gradient = gradient,
                                        Direction = -Vector2.yAxis,
                                        Count = 8,
                                        ClipsDescendants = true,
                                        ZIndex = 100
                                    })
                                end
                            end),
                            HoverShine = scope:Computed(function(use, scope: typeof(scope))
                                if use(buttonStates.Hovering) then
                                    return scope:Shine({
                                        Size = UDim2.fromScale(1.5, 5),
                                        Position = UDim2.fromScale(0.5, 0),
                                        AnchorPoint = Vector2.new(0.5, 0.7),
                                        Gradient = gradient,
                                        Transparency = scope:Lerp(1, 0, hoverSpring),

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    })
                                end
                            end)
                        }
                    },
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.25, 0, hoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(0, 0.25),
                            Rotation = 90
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
                }
            })
        }
    })))
end
