local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local OfferState = require(script.Parent.OfferState)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Image = require(Package.Components.Base.Image),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

return function(scope: Fusion.Scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local product = props.ProductStates
    local brightGradient = scope:Output(Utils.overlay, product.AssetGradient)
    local visible = scope:Computed(function(use)
        local price = use(product.Price)
        local originalPrice = use(product.OriginalPrice)
        local info = use(product.Info) or {}
        return info.ShowPriceValue ~= false
            and OfferState.IsFinite(price)
            and price > 0
            and OfferState.IsFinite(originalPrice)
            and originalPrice > price
    end)

    -- The native Store starburst, with the multiplier driven by the real prices.
    return scope:Image({
        Name = "ValueStarburst",
        Size = UDim2.fromOffset(86, 86),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Visible = visible,
        Image = "rbxassetid://96485089044870",
        ImageGradient = product.AssetGradient,
        GradientRotation = 90,
        Rotation = 5,
        ZIndex = 50,

        [Children] = {
            scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = "rbxassetid://96485089044870",
                ImageGradient = product.AssetGradient,

                [Children] = scope:GradientShine({
                    Color = brightGradient,
                    Speed = 0.5,
                    Interval = 1,
                    Rotation = 45
                })
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                ZIndex = 10,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use)
                            local price = use(product.Price)
                            local originalPrice = use(product.OriginalPrice)
                            if
                                not OfferState.IsFinite(price)
                                or price <= 0
                                or not OfferState.IsFinite(originalPrice)
                            then
                                return ""
                            end
                            local multiplier = originalPrice / price
                            return `{Utils.roundNumber(multiplier, if multiplier >= 10 then 0 else 1)}x`
                        end),
                        TextSize = 28
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Value",
                        TextSize = 18,
                        TextGradient = brightGradient,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy),
                        LayoutOrder = 10
                    })
                }
            })
        }
    })
end
