local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Sizeless = require(Package.Components.Base.Sizeless),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalLivesLabel = require(Package.Components.Labels.StyledIconLabel.PortalLives),
    PortalAugmentsLabel = require(Package.Components.Labels.StyledIconLabel.PortalAugments),
    GameModifierLabel = require(Package.Components.Labels.StyledIconLabel.GameModifier),
    EnemyResistanceLabel = require(Package.Components.Labels.StyledIconLabel.EnemyResistance)
}

type Properties = BaseTooltip.Properties & {
    PortalStates: PortalProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local portalStates = props.PortalStates or scope:PortalProcessor(props)
    local mapStates = scope:QueueDataProcessor(portalStates.QueueData)
    local orderedGameModifiers = scope:OrderedKeys(mapStates.GameModifiers)

    local unitReward = scope:Computed(function(use)
        local rewards = use(mapStates.Rewards) or {}

        for _, rewardEntry in rewards do
            local assetName = rewardEntry.Asset
            local assetType = Dependencies.Information:GetAssetType(assetName)
            if assetType == "Unit" then
                return assetName
            end
        end
    end)
    local featuredUnitStates = scope:UnitProcessor({ Asset = unitReward })

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Size = UDim2.fromOffset(480, 0),
        Title = portalStates.Name,
        Subtitle = scope:Computed(function(use)
            local rarity = use(portalStates.Rarity)
            if rarity == "Secret" then
                return `{rarity} Portal`
            end
            local portalTier = use(portalStates.Tier) or 1
            return `Tier {portalTier} Portal`
        end),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = portalStates.Gradient
        }),
        Description = portalStates.Description,
        Gradient = portalStates.Gradient,
        Shiny = scope:IsEqual(portalStates.Rarity, "Secret"),

        Content = {
            Resistances = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 8),
                Wraps = true,
                LayoutOrder = 10,

                Content = {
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
                }
            })

            -- scope:StyledTextLabel { Size = UDim2.fromScale(1, 0), AutomaticSize =
            -- Enum.AutomaticSize.Y, Text = "Clear Rewards:", TextGradient =
            -- scope:ScrollingGradient { ColorSequence = portalStates.Gradient, },
            -- GradientRotation = 0, TextSize = 18, TextXAlignment =
            -- Enum.TextXAlignment.Left, FontFace = Font.fromName("Montserrat",
            -- Enum.FontWeight.ExtraBold), LayoutOrder = 50, }, Rewards =
            -- scope:ThemedBlock { Size = UDim2.fromScale(1, 0), AutomaticSize =
            -- Enum.AutomaticSize.Y, FillDirection = Enum.FillDirection.Horizontal,
            -- Padding = UDim.new(0, 8), Wraps = true, Theme = "Outlined", Gradient =
            -- portalStates.Gradient, LayoutOrder = 60,

            --  Content = { scope:New "UIPadding" { PaddingLeft = UDim.new(0, 12),
            --  PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 12),
            --  PaddingBottom = UDim.new(0, 12), },
            --  scope:ForPairs(scope:StableKeys(mapStates.Rewards), function(use, scope:
            --  typeof(scope), index: number) local rewardEntry =
            --  scope:KeyOf(mapStates.Rewards, index)

            --          return index, scope:RewardSlot {
            --              Size = UDim2.fromOffset(80, 80),
            --              RewardEntry = rewardEntry,
            --              LayoutOrder = index,
            --          }
            --      end)
            --  }, },
        },

        PreviewContent = scope:Computed(function(use, scope: typeof(scope))
            if use(props.HidePreview) or use(featuredUnitStates.HasAsset) then
                return
            end

            return scope:AssetIcon({
                Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
                Asset = portalStates.Asset,
                ImageTransparency = scope:Lerp(1, 0, intro),
                Shining = true,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.4, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    }),
                    Rotation = 90
                }
            })
        end),

        BackgroundContent = {
            Preview = scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = mapStates.PreviewImage,
                ImageTransparency = 0.5,
                GradientTransparency = NumberSequence.new(1, 0),
                GradientRotation = 90,
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = -50,

                [Children] = scope:New "UICorner" {
                    CornerRadius = Constants.CornerRadius.Tooltip
                }
            }),

            SecretPreview = scope:Computed(function(use, scope: typeof(scope))
                if use(portalStates.Rarity) ~= "Secret" or not use(featuredUnitStates.HasAsset) then
                    return
                end

                return scope:Frame({
                    Size = UDim2.fromScale(1, 1),
                    ClipsDescendants = true,

                    [Children] = scope:ModelDisplay({
                        Size = UDim2.fromOffset(240, 240),
                        Position = UDim2.fromScale(1, 0),
                        AnchorPoint = Vector2.new(1, 0),
                        Model = featuredUnitStates.Model,
                        CameraDistance = 5.5,
                        CameraRotation = 0.5,
                        CameraOffset = Vector3.new(0, 1, 0),
                        ImageTransparency = 0.85,
                        ShadowTransparency = 0
                    })
                })
            end)
        }
    }))
end
