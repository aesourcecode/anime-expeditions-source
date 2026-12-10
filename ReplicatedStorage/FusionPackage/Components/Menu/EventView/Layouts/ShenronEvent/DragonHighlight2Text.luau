local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle)
}

type Properties = StyledTextLabel.Properties & {
    GlowGradient: Fusion.UsedAs<ColorSequence>?,
    GlowTransparency: Fusion.UsedAs<number>?,
    HasDecal: Fusion.UsedAs<boolean>?
}

local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    TextTransparency = 0,
    TextGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#FCDC33")),
        ColorSequenceKeypoint.new(0.2, Color3.fromHex("#FCDC33")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FFFFDD")),
        ColorSequenceKeypoint.new(0.8, Color3.fromHex("#FCDC33")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#FCDC33"))
    }),
    GradientRotation = 90,
    StrokeThickness = 5,
    StrokeColor = Color3.fromHex("#FCDC33"),
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold),
    HasDecal = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local strokeScale = scope:Computed(function(use)
        local textSize = use(props.TextSize) or Constants.TextDefaults.TextSize
        return textSize / 48
    end)
    local size = props.Size
        or scope:Computed(function(use)
            local automaticSize = use(props.AutomaticSize) or Enum.AutomaticSize.XY
            local size = use(props.Size) or UDim2.new()
            local x, y = size.X, size.Y

            if automaticSize == Enum.AutomaticSize.Y or automaticSize == Enum.AutomaticSize.XY then
                local textSize = use(props.TextSize) or Constants.TextDefaults.TextSize
                y = UDim.new(0, textSize * 2 / 3)
            end
            return UDim2.new(x, y)
        end)
    local automaticSize = scope:Switch(props.AutomaticSize)({
        Default = props.AutomaticSize,
        [Enum.AutomaticSize.Y] = Enum.AutomaticSize.None,
        [Enum.AutomaticSize.XY] = Enum.AutomaticSize.X
    })

    return scope:StyledTextLabel(Utils.merge(props, {
        Size = size,
        AutomaticSize = automaticSize,
        TextTransparency = 1,
        StrokeThickness = scope:Lerp(0, props.StrokeThickness, strokeScale),

        [Children] = scope:Sizeless({
            [Children] = {
                scope:StyledTextLabel(Utils.merge(
                    props,
                    {
                        Size = size,
                        AutomaticSize = automaticSize,
                        Position = UDim2.new(),
                        AnchorPoint = Vector2.zero,
                        StrokeThickness = scope:Lerp(0, 3, strokeScale),
                        StrokeColor = Color3.fromHex("#FFFFFF"),
                        StrokeGradient = ColorSequence.new({
                            ColorSequenceKeypoint.new(0, Color3.fromHex("#0037F0")),
                            ColorSequenceKeypoint.new(0.2, Color3.fromHex("#0037F0")),
                            ColorSequenceKeypoint.new(0.4, Color3.fromHex("#021561")),
                            ColorSequenceKeypoint.new(1, Color3.fromHex("#021561"))
                        }),
                        StrokeGradientRotation = 90
                    } :: Properties
                )),

                Decal = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.HasDecal) then
                        return
                    end

                    return {
                        scope:SparkleDecal({
                            Position = UDim2.new(0, 24, 0.5),
                            AnchorPoint = Vector2.new(1, 0.6),

                            [Children] = scope:New "UIGradient" {
                                Color = scope:Output(Utils.overlay, props.TextGradient),
                                Rotation = 90
                            }
                        }),
                        scope:SparkleDecal({
                            Position = UDim2.new(1, -24, 0.5),
                            AnchorPoint = Vector2.new(0, 0.6),
                            MirrorXAxis = true,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:Output(Utils.overlay, props.TextGradient),
                                Rotation = 90
                            }
                        })
                    }
                end)
            }
        })
    }))
end
