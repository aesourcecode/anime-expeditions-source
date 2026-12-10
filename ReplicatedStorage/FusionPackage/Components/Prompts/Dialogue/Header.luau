local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Text: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = props.Intro or scope:Intro(10)
    local osClock = scope:OsClock()

    local transparency = scope:Lerp(1, 0, intro)
    local hasIcon = scope:IsValid(props.Icon, "string")

    local wheelRotation = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        local intro = use(intro)
        return (intro * 120) + (osClock * 15)
    end)
    scope:Observer(props.Text):onChange(function()
        intro:setPosition(0)
    end)

    return scope:New "Frame" {
        Size = UDim2.fromOffset(408, 62),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.new(1, -48 - 32, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = scope:Lerp(
                    scope:Computed(function(use, scope: typeof(scope))
                        local x = if use(hasIcon) then 16 else 48
                        return UDim2.new(0, x - 64, 2, 0)
                    end),
                    scope:Computed(function(use, scope: typeof(scope))
                        local x = if use(hasIcon) then 16 else 48
                        return UDim2.new(0, x, 0.5, 0)
                    end),
                    intro
                ),
                AnchorPoint = Vector2.new(0, 0.5),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),

                [Children] = {
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            return scope:New "Frame" {
                                Size = UDim2.fromOffset(64, 64),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:New "ImageLabel" {
                                        Size = UDim2.fromOffset(80, 80),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Rotation = -15,
                                        BackgroundTransparency = 1,
                                        Image = props.Icon,
                                        ImageTransparency = transparency
                                    }
                                }
                            }
                        end
                    end),
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 32),
                        Text = props.Text,
                        TextTransparency = transparency,
                        StrokeTransparency = scope:Lerp(1, 0.15, intro),
                        TextScaled = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            scope:New "ImageLabel" {
                Size = UDim2.fromOffset(166, 166),
                Position = scope:Lerp(UDim2.new(0, -52 - 64, 3, 0), UDim2.new(0, -52, 0.5, 0), intro),
                Rotation = wheelRotation,
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundTransparency = 1,
                Image = Images.MenuHeader.Wheel,
                ImageTransparency = transparency,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient
                }
            },
            scope:New "ImageLabel" {
                Size = UDim2.fromOffset(464, 120),
                Position = scope:Lerp(UDim2.fromScale(0.25, 1.5), UDim2.fromScale(0.5, 0.5), intro),
                Rotation = scope:Lerp(-15, 0, intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.MenuHeader.Background,
                ImageTransparency = transparency,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = -50,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient
                }
            }
        }
    }
end
