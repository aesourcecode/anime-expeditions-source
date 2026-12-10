local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local FitArtwork = require(script.Parent.FitArtwork)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    ProductDecal = require(Package.Components.Menu.Store.ProductDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    BundleValue = require(script.Parent.BundleValue),
    Button = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame)
}

return function(scope: Fusion.Scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local product = props.ProductStates
    local reward = scope:KeyOf(product.FeaturedRewards, 1)
    local hasReward = scope:IsValid(reward)
    local featured = props.Featured == true

    return scope:New "Frame" {
        Name = "Artwork",
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        ZIndex = 10,

        [Children] = {
            Backdrop = scope:RoundFrame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.White,
                BackgroundTransparency = 0.15,
                CornerRadius = UDim.new(0, 8),
                CornerPosition = Vector2.new(if featured then 0 else 1, 0.5),

                [Children] = {
                    scope:New "UIGradient" {
                        Color = product.AssetGradient,
                        Transparency = NumberSequence.new(0.7, 0.1),
                        Rotation = 90
                    },
                    scope:Checkered({ ImageTransparency = 0.8 }),
                    scope:Shine({
                        Size = UDim2.fromScale(1.4, 1.4),
                        Gradient = scope:Output(Utils.overlay, product.AssetGradient),
                        Transparency = 0.35,
                        TransparencyGradient = NumberSequence.new(0.15, 1),
                        StaticGradient = true,
                        GradientRotation = 90
                    })
                }
            }),
            Model = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasReward) then
                    return
                end
                local asset = scope:KeyOf(reward, "Asset")
                local data = scope:KeyOf(reward, "Data")
                local assetStates = scope:AssetDataProcessor({ Asset = asset, Data = data })
                -- Studio's native processor suppresses ViewportOffset in Edit mode. This
                -- preview must show the same authored animation correction as play.
                local viewportOffset = scope:Fallback(scope:KeyOf(assetStates.Info, "ViewportOffset"), CFrame.identity)
                local intro = scope:Intro(12)
                local framing = FitArtwork(scope, {
                    Asset = asset,
                    Featured = featured,
                    IntroSpring = intro,
                    ViewportOffset = viewportOffset,
                    Framing = props.Framing
                })
                return scope:AssetIcon({
                    Name = "FeaturedReward",
                    Asset = asset,
                    Data = data,
                    AssetStates = Utils.merge(assetStates, { ViewportOffset = viewportOffset }),
                    Size = UDim2.new(1, 0, 1, if featured then -12 else -24),
                    Position = UDim2.new(0.5, 0, 0, if featured then 6 else 20),
                    AnchorPoint = Vector2.new(0.5, 0),
                    HideText = true,
                    HasShadow = false,
                    FitModel = false,
                    IntroSpring = intro,
                    CameraRotation = 0.15,
                    GradientTransparency = NumberSequence.new(0),
                    ZIndex = 10,
                    OnModelCreated = framing.OnModelCreated,
                    OnContentConstructed = framing.OnContentConstructed
                })
            end),
            Rewards = scope:ProductDecal({
                ProductStates = product,
                Size = UDim2.fromScale(1, 0.56),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                HorizontalAlignment = if featured
                    then Enum.HorizontalAlignment.Left
                    else Enum.HorizontalAlignment.Right,
                ZIndex = 20
            }),
            Value = if not featured
                then scope:BundleValue({
                    ProductStates = product,
                    Position = UDim2.new(1, -10, 1, -12),
                    AnchorPoint = Vector2.one
                })
                else nil,
            OpenOffer = if featured
                then scope:Button({
                    Size = UDim2.fromScale(1, 1),
                    DisableScaling = true,
                    Interactable = props.Interactable,
                    ZIndex = 30,

                    [Fusion.OnEvent("Activated")] = props.OnActivated
                })
                else nil
        }
    }
end
