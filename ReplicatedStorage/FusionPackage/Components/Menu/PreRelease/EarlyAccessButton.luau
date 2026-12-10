local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = PrimaryButton.Properties & {
    ProductStates: ProductProcessor.State?,
    ProductId: Fusion.UsedAs<number>,
    Shining: Fusion.UsedAs<boolean>?,
    DisplayDecals: Fusion.UsedAs<boolean>?,

    OnPurchase: (product: string, productId: number) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    Icon = Images.Icons_26px.Unlocked,
    CornerRadius = UDim.new(0, 8),
    Asset = "EarlyAccessProduct",

    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local productStates: ProductProcessor.State = props.ProductStates or scope:ProductProcessor(props)
    local earlyAccessTitleStates = scope:TitleProcessor({
        ID = "EarlyAccessTitle"
    })

    -- Functions
    local function onPurchase()
        props.OnPurchase(peek(productStates.Asset), peek(productStates.ProductId))
    end

    return scope:PrimaryButton(Utils.merge(
        props,
        {
            Gradient = productStates.Gradient,
            Visible = scope:Not(productStates.HasPurchased, earlyAccessTitleStates.Owned),

            [Keys.Tooltip] = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                return scope:AssetTooltip({
                    AssetStates = productStates
                })
            end,

            [OnEvent("Activated")] = onPurchase,

            [Children] = {
                props[Children],

                scope:Frame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0,
                    ZIndex = 10000,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.PrimaryButton
                        },
                        scope:GradientShine({
                            Color = productStates.Gradient,
                            Speed = 0.75,
                            Interval = 1,
                            Rotation = -90
                        })
                    }
                })
            }
        } :: Properties
    ))
end
