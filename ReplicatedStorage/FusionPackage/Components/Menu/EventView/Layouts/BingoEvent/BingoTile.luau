local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    CherryBlossomDecal = require(Package.Components.Decals.CherryBlossom),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst)
}

type Properties = ThemedBlock.Properties & {
    Index: Fusion.UsedAs<number>,
    Reward: Fusion.UsedAs<Types.RewardEntry>,
    Stamped: Fusion.UsedAs<boolean>?
}

local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local effectParent = scope:Value()
    local gradient = props.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient)

    scope:Observer(props.Stamped):onChange(function()
        if not peek(props.Stamped) then
            return
        end

        scope:PlaySound("BingoStamp")
        scope:Burst({
            Size = UDim2.fromScale(5, 5),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = brightGradient,
            Count = 8,
            Lifetime = 2,
            Parent = effectParent
        })
        scope:SparkleRing({
            Size = UDim2.fromScale(1.25, 1.25),
            Gradient = brightGradient,
            Enabled = true,
            ZIndex = 10,
            Parent = effectParent
        })
    end)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:AssetIcon({
                Size = UDim2.fromScale(0.8, 0.8),
                Asset = scope:KeyOf(props.Reward, "Asset"),
                Amount = scope:KeyOf(props.Reward, "Amount"),
                HasTooltip = true,
                ImageTransparency = scope:Switch(props.Stamped)({
                    Default = 0,
                    [true] = 0.5
                })
            })

            -- scope:StyledTextLabel { Size = UDim2.fromScale(0.6, 0.6), Text =
            -- props.Index, TextScaled = true, TextGradient = Colors.Gradients.White,
            -- TextTransparency = scope:Switch(props.Stamped) { Default = 0, [true] = 0.5,
            -- }, ZIndex = -10, },
        },
        Styling = {
            scope:CherryBlossomDecal({
                Size = UDim2.fromScale(0.8, 0.8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageGradient = gradient,
                ImageTransparency = 0.9,
                Type = "Outline",
                ZIndex = 10
            })
        },
        Overlay = {
            props.Overlay,

            effectParent:set(scope:Frame({
                Size = UDim2.fromScale(1, 1),
                ZIndex = 10
            })),
            Stamped = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Stamped) then
                    return
                end

                local intro = scope:Intro(15, 0.75)

                return {
                    scope:Image({
                        Size = scope:Lerp(UDim2.fromScale(1.5, 1.5), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = Images.BingoStamp,
                        ImageGradient = brightGradient,
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Fit,
                        ResampleMode = Enum.ResamplerMode.Pixelated
                    })
                }
            end)
        },
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {}
        }
    }))
end
