local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    PortalLivesLabel = require(Package.Components.Labels.StyledIconLabel.PortalLives),
    PortalAugmentsLabel = require(Package.Components.Labels.StyledIconLabel.PortalAugments),
    GameModifierLabel = require(Package.Components.Labels.StyledIconLabel.GameModifier),
    EnemyResistanceLabel = require(Package.Components.Labels.StyledIconLabel.EnemyResistance),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    GameModifierIcon = require(Package.Components.Icons.GameModifier),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    StageInfoProcessor = require(Package.Components.Processors.StageInfo),
    AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo)
}

export type Properties = StyledBlock.Properties & PortalProcessor.Properties & {
    PortalStates: PortalProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideDescription: Fusion.UsedAs<boolean>?,
    HideActions: Fusion.UsedAs<boolean>?,
    BypassesLimit: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8),
    Gradient = Colors.Gradients.Rare
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local portalStates: PortalProcessor.State = props.PortalStates or scope:PortalProcessor(props)
    local mapStates = scope:QueueDataProcessor(portalStates.QueueData)
    local assetBuffStates = scope:AssetBuffsProcessor(Utils.merge(mapStates, { Rewards = portalStates.Rewards }))

    local hasDescription = scope:IsValid(portalStates.Description)
    local _hasGameModifiers = scope:IsFilled(mapStates.GameModifiers)
    local orderedGameModifiers = scope:OrderedKeys(mapStates.GameModifiers)

    -- Styling
    local intro = scope:Intro(8)

    local gradient = scope:Switch(portalStates.HasAsset)({
        [false] = props.Gradient,
        [true] = portalStates.Gradient
    })
    scope:Observer(portalStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function activatePortal()
        Actions.FireNode("PORTAL_ACTIVATE", "FireServer", peek(portalStates.ID))
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                Size = UDim2.new(1, 0, 0, 160),
                SubHeaderText = scope:Computed(function(use)
                    local hasAsset = use(portalStates.HasAsset)
                    if not hasAsset then
                        return
                    end

                    local rarity = use(portalStates.Rarity)
                    if rarity == "Secret" then
                        return `{rarity} Portal`
                    end
                    local portalTier = use(portalStates.Tier) or 1
                    return `Tier {portalTier} Portal`
                end),
                HidePreview = props.HidePreview,
                HeaderText = portalStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    Icon = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,

                        [Children] = {
                            scope:AssetIcon({
                                Size = UDim2.new(1, -24, 1, -24),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Asset = portalStates.Asset,
                                ImageTransparency = scope:Lerp(1, props.ImageTransparency or 0, intro),
                                ZIndex = 10,

                                [Children] = scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(160, 160)
                                }
                            })
                        }
                    },
                    scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        Image = mapStates.PreviewImage,
                        ImageTransparency = 0.5,
                        GradientTransparency = NumberSequence.new(1, 0),
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = -50,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.Block
                        }
                    })
                },
                Overlay = {
                    props.Overlay,

                    Labels = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.yAxis,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        Wraps = true,
                        Visible = portalStates.HasAsset,
                        LayoutOrder = 10,

                        Theme = "Black",
                        BackgroundTransparency = 0.25,
                        BottomLeftRadius = Constants.CornerRadius.Block,
                        BottomRightRadius = Constants.CornerRadius.Block,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:PortalLivesLabel({
                                PortalStates = portalStates
                            }),
                            scope:PortalAugmentsLabel({
                                PortalStates = portalStates,
                                LayoutOrder = 10
                            }),
                            Resistances = scope:ForPairs(
                                scope:StableKeys(mapStates.EnemyResistances),
                                function(use, scope: typeof(scope), resistance: string)
                                    local value = scope:KeyOf(mapStates.EnemyResistances, resistance)

                                    return resistance,
                                        scope:EnemyResistanceLabel({
                                            ResistanceType = resistance,
                                            ResistanceAmount = value,
                                            HasTooltip = true,
                                            LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                                local value = use(value) or 100
                                                return 10000 + value
                                            end)
                                        })
                                end
                            ),
                            GameModifiers = scope:ForPairs(
                                scope:StableKeys(orderedGameModifiers),
                                function(use, scope: typeof(scope), index: number)
                                    local modifier = scope:KeyOf(orderedGameModifiers, index)
                                    local value = scope:KeyOf(mapStates.GameModifiers, modifier)

                                    return index,
                                        scope:GameModifierLabel({
                                            Modifier = modifier,
                                            Value = value,
                                            HasTooltip = true,
                                            LayoutOrder = 20000 + index
                                        })
                                end
                            )
                        },
                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 2),
                                PaddingBottom = UDim.new(0, 2),
                                PaddingLeft = UDim.new(0, 2),
                                PaddingRight = UDim.new(0, 2)
                            }
                        }
                    })
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = {
                    Rewards = scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 0),
                        BackgroundTransparency = 0.5,
                        Rewards = assetBuffStates.BuffedRewards,
                        BypassesLimit = true,
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        ScrollingFrameConstructor = Components.RewardScroller,
                        SlotContentConstructor = props.SlotContentConstructor,
                        ItemHeight = 80,
                        SlotSize = 96,
                        Intro = intro,
                        LayoutOrder = 50
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.HideDescription) or not use(hasDescription) then
                            return
                        end

                        return scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 16),
                            LayoutOrder = 90,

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
                                    Text = portalStates.Description,
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    TextWrapped = true
                                })
                            },
                            Styling = {
                                scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = Colors.DarkGray,
                                    Transparency = 0.5,
                                    CornerRadius = props.CornerRadius - UDim.new(0, 2)
                                })
                            }
                        })
                    end)
                }
            }),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideActions) then
                    return
                end

                local _navigationButton = scope:Value()

                return scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 100,

                    Content = {
                        Use = scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 56),
                            Gradient = Colors.Gradients.Green,
                            Text = scope:Switch(portalStates.HasAsset)({
                                Default = "Activate Portal",
                                [false] = "No Selection"
                            }),
                            TextSize = 22,
                            Disabled = scope:Not(portalStates.HasAsset),
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = activatePortal,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    },
                    Styling = scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(1, 1)
                    })
                })
            end)
        }
    }))
end
