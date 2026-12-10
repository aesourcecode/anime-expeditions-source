local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    Shine = require(Package.Components.Effects.Shine),
    HoverSparkle = require(Package.Components.Effects.HoverSparkle),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    ProductTimerProcessor = require(Package.Components.Processors.Asset.ProductTimer)
}

type Properties = ButtonBase.Properties & {
    OnPurchase: (product: string, productId: number) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 80),
    DisableScaling = true,

    OnPurchase = Actions.StorePurchaseProduct
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local playerProductData = scope:TKeyOf(Dependencies.PlayerData, { "Products" })
    local activeTimedProducts = scope:Computed(function(use)
        local playerProductData = use(playerProductData)
        local osTime = use(Shared.ServerTime)
        return Dependencies.Information.Products:GetActiveTimedProducts(playerProductData, osTime)
    end)
    local displayedProduct = scope:TKeyOf(activeTimedProducts, { 1 })
    local productStates = scope:ProductProcessor({ Asset = displayedProduct })

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(productStates.HasAsset) or not use(productStates.IsPurchasable) then
            return
        end

        -- States
        local timerStates = scope:ProductTimerProcessor({ AssetStates = productStates })

        -- Styling
        local button = scope:Value()
        local buttonStates = scope:ButtonStates(button, 25, 0.5)
        local _intro = scope:Intro(25)

        -- table.insert(scope, task.spawn(function() while true do task.wait(2)
        -- buttonStates.Spring:addVelocity(50) end end))

        -- Functions
        local function onPurchase()
            props.OnPurchase(peek(productStates.Asset), peek(productStates.ProductId))
        end

        return button:set(scope:ButtonBase(Utils.merge(props, {
            [OnEvent("Activated")] = onPurchase,

            Content = {
                scope:AssetIcon({
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 16, 1, 16), buttonStates.Spring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Asset = displayedProduct,
                    HasTooltip = true,

                    [Children] = {
                        scope:Shine({
                            Size = UDim2.fromScale(2.5, 2.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Gradient = productStates.AssetGradient,
                            Transparency = 0,
                            ZIndex = -100
                        }),
                        scope:SoftGlow({
                            Size = UDim2.fromScale(1.5, 1.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageColor3 = Colors.Black,
                            ZIndex = -200
                        }),

                        Timer = scope:StyledIconLabel({
                            Position = UDim2.new(0.5, 0, 1, 0),
                            AnchorPoint = Vector2.new(0.5, 0.75),
                            Icon = Images.Icons_26px.Clock,
                            Text = scope:Computed(function(use)
                                local timeLeft = use(timerStates.TimeLeft) or 0
                                local formattedTime = Utils.formatTimeHMS(timeLeft, 2, "Short")
                                return formattedTime
                            end),
                            StyledBlockConstructor = Components.ThemedBlock,
                            Theme = "Outlined",
                            Gradient = productStates.AssetGradient,
                            BackgroundTransparency = 0,
                            LayoutOrder = 10,

                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.25,
                                    ZIndex = 1000,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(1, 0)
                                        },
                                        scope:GradientShine({
                                            Color = productStates.AssetGradient,
                                            Speed = 0.5,
                                            Interval = 1,
                                            Rotation = 0
                                        })
                                    }
                                }
                            }
                        }),

                        Right = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Position = UDim2.new(1, 8, 0.5, 0),
                            AnchorPoint = Vector2.new(0, 0.5),
                            Padding = UDim.new(0, 2),
                            ZIndex = 100,

                            [Children] = {
                                Name = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = productStates.DisplayName,
                                    TextSize = 20,
                                    TextGradient = scope:ScrollingGradient({
                                        ColorSequence = productStates.AssetGradient
                                    }),
                                    GradientRotation = 0,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                }),
                                Price = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use)
                                        local price = use(productStates.Price) or 0
                                        local formattedPrice = Utils.formatNumber(price)
                                        return `{formattedPrice}{Constants.Robux}`
                                    end),
                                    TextSize = 20,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    LayoutOrder = 10
                                })
                            }
                        }),

                        HoverEffects = scope:Computed(function(use, scope: typeof(scope))
                            if not use(buttonStates.Hovering) then
                                return
                            end

                            return {
                                scope:HoverSparkle({
                                    ButtonStates = buttonStates,
                                    Gradient = productStates.AssetGradient
                                })
                            }
                        end)
                    }
                })
            }
        })))
    end)
end
