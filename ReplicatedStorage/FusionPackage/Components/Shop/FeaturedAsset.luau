local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Shine = require(Package.Components.Effects.Shine),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay)
}

type Properties = StyledBlock.Properties & {
    Asset: Fusion.UsedAs<string>,
    Currencies: Fusion.UsedAs<{ string }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Intro: Fusion.UsedAs<number>?,
    HorizontalFieldOfView: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 320, 1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local intro = props.Intro or scope:Intro(12)
    local gradient = props.Gradient

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:AssetIcon({
                Size = UDim2.fromScale(1, 1),
                Position = scope:Lerp(UDim2.fromOffset(64, 0), UDim2.new(), intro),
                Asset = props.Asset,
                CameraDistance = 16,
                HorizontalFieldOfView = props.HorizontalFieldOfView,
                CameraRotation = 0.25,
                CameraOffset = scope:Lerp(Vector3.new(0, 0.5, 0), Vector3.new(0, -0.25, 0), intro),
                IntroSpring = scope:Lerp(0.5, 1, intro),

                [Children] = scope:Shine({
                    Size = UDim2.fromScale(2.5, 1.5),
                    Gradient = gradient,
                    TransparencyGradient = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.6, 0),
                        NumberSequenceKeypoint.new(0.8, 1),
                        NumberSequenceKeypoint.new(1, 1)
                    }),
                    GradientRotation = 90,
                    StaticGradient = true,
                    ZIndex = -100,

                    [Children] = scope:New "UIAspectRatioConstraint" {}
                })
            })
        },
        Overlay = {
            props.Overlay,

            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16)
                    },
                    scope:ForPairs(
                        scope:StableKeys(props.Currencies),
                        function(use, scope: typeof(scope), index: number)
                            local currency = scope:KeyOf(props.Currencies, index)

                            return index,
                                scope:CurrencyDisplay({
                                    Size = UDim2.new(1, 0, 0, 48),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Currency = currency,
                                    TextSize = 24,
                                    BackgroundColor3 = Colors.DarkerGray,
                                    LayoutOrder = index
                                })
                        end
                    )
                }
            })
        }
    }))
end
