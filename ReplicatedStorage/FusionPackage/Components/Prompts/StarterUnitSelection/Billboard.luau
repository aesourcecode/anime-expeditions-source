local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local ViewportInput = require(Package.Components.Base.ViewportInput)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Billboards = require(Package.Components.Base.Billboards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Model: Fusion.UsedAs<Model>,
    UnitStates: UnitProcessor.State,
    InputStates: ViewportInput.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates
    local inputStates = props.InputStates

    local billboards = scope:Billboards()
    local rootPart = scope:ChildOf(props.Model, "Torso")

    local isVisible = scope:Or(inputStates.Hovering, inputStates.Selected)
    local intro = scope:Intro(15, 1, nil, isVisible)
    local transparencyIntro = scope:Intro(15, nil, nil, isVisible)
    local transparency = scope:Lerp(1, 0, transparencyIntro)

    local gui = scope:Block({
        AutomaticSize = Enum.AutomaticSize.XY,
        AnchorPoint = Vector2.new(0.5, 0.5),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(), intro)
            },

            Name = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = unitStates.Name,
                TextSize = 36,
                TextTransparency = transparency,
                StrokeTransparency = transparency
            }),
            Rarity = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local rarity = use(unitStates.Rarity)
                    return `{rarity} Unit`
                end),
                TextSize = 28,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = unitStates.Gradient
                }),
                GradientRotation = 0,
                TextTransparency = transparency,
                StrokeTransparency = transparency
            })
        }
    })

    billboards[rootPart] = {
        Gui = gui,
        Visible = scope:Value(true),
        MaxVisibleDistance = math.huge,
        MaxDetailedDistance = math.huge,
        DisableScaling = true
    }

    return gui
end
