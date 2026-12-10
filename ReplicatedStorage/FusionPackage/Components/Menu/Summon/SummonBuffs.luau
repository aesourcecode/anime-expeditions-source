local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BannerProcessor = require(Package.Components.Processors.Banner)
local DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Sizeless = require(Package.Components.Base.Sizeless),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    EventIcon = require(Package.Components.Icons.Event),
    PotionIcon = require(Package.Components.Icons.Potion),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    EventProcessor = require(Package.Components.Processors.Event),
    PotionProcessor = require(Package.Components.Processors.Potion)
}

type Properties = DarkGrayBlock.Properties & {
    BannerStates: BannerProcessor.State
}
local DefaultProperties: Properties = {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Left
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local bannerStates = props.BannerStates
    local _osTime = scope:ServerTime()

    -- Styling
    local _intro = scope:Intro(12)

    return scope:DarkGrayBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            Products = scope:ForPairs(
                { "VipGamepass", "ShinyHunterGamepass" },
                function(use, scope: typeof(scope), index: number, product: string)
                    local productStates = scope:ProductProcessor({
                        Asset = product
                    })

                    return index,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(productStates.HasPurchased) then
                                return scope:AssetIcon({
                                    Size = UDim2.fromOffset(56, 56),
                                    Asset = product,
                                    Shining = true,
                                    HasTooltip = true
                                })
                            end
                        end)
                end
            ),
            Events = scope:ForPairs(
                { "BannerBlitz", "ShinyEvent" },
                function(use, scope: typeof(scope), index: number, event: string)
                    local eventStates = scope:EventProcessor({
                        EventId = event
                    })

                    return index,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(eventStates.IsActive) then
                                return scope:EventIcon({
                                    Size = UDim2.fromOffset(56, 56),
                                    EventStates = eventStates,
                                    Shining = true,
                                    HasTooltip = true
                                })
                            end
                        end)
                end
            ),
            Potions = scope:ForPairs(
                { "LuckPotion", "SuperLuckPotion" },
                function(use, scope: typeof(scope), index: number, potion: string)
                    local potionStates = scope:PotionProcessor({
                        Potion = potion
                    })

                    return index,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(potionStates.IsActive) then
                                return scope:PotionIcon({
                                    Size = UDim2.fromOffset(56, 56),
                                    PotionStates = potionStates,
                                    Shining = true,
                                    HasTooltip = true
                                })
                            end
                        end)
                end
            )
        }
    }))
end
