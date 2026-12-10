local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Sparkles = require(Package.Components.Effects.Sparkles),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
}
type Properties = VerticalShineFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local ratio = 44 / 150

    local osClock = scope:OsClock(1 / 25)
    local alpha = scope:Computed(function(use)
        local isDetailed = use(props.Detailed)
        if not isDetailed then
            return 0
        end

        local osClock = use(osClock) or 0
        return osClock / 128 % 1
    end)
    local oscillatingAlpha = scope:Computed(function(use)
        local isDetailed = use(props.Detailed)
        if not isDetailed then
            return 0
        end

        local osClock = use(osClock) or 0
        local alpha = math.abs(1 - (osClock * 0.1 % 2))
        return TweenService:GetValue(alpha, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    end)

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.new(0, 1000, 0, 64),
                Position = UDim2.new(0, -41 * ratio, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Rotation = scope:Lerp(0, -360, alpha),
                Image = "rbxassetid://86786484261351",
                ImageColor3 = Colors.Black,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 14,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 226 / 224
                    },
                    scope:Image({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://86786484261351",
                        ScaleType = Enum.ScaleType.Fit
                    })
                }
            }),
            scope:Image({
                Size = UDim2.new(0, 1000, 0, 80),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = scope:Lerp(0, 30, oscillatingAlpha),
                Image = "rbxassetid://86786484261351",
                ImageColor3 = Colors.Black,
                ScaleType = Enum.ScaleType.Fit,
                ImageWidth = 630,
                ImageHeight = 592,
                MirrorXAxis = true,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 226 / 224
                    },
                    scope:Image({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://86786484261351",
                        ScaleType = Enum.ScaleType.Fit,
                        ImageWidth = 630,
                        ImageHeight = 592,
                        MirrorXAxis = true
                    })
                }
            }),
            scope:Image({
                Size = UDim2.new(0, 1000, 0, 64),
                Position = UDim2.new(1, 41 * ratio, 0.5, 0),
                AnchorPoint = Vector2.new(1, 0.5),
                Rotation = scope:Lerp(0, 360, alpha),
                Image = "rbxassetid://86786484261351",
                ImageColor3 = Colors.Black,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 226 / 224
                    },
                    scope:Image({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://86786484261351",
                        ScaleType = Enum.ScaleType.Fit
                    })
                }
            })
        }
    }))
end
