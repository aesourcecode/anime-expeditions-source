local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    ButtonBase = ButtonBase,
    ModelDisplay = ModelDisplay,
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit)
}

type Properties = ButtonBase.Properties & ModelDisplay.Properties & {
    UnitStates: UnitProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    CornerRadius = UDim.new(0, 12),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- State

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return button:set(scope:ButtonBase(Utils.merge(props, {

        [Keys.Tooltip] = props.UnitStates and function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:UnitTooltip({
                UnitStates = props.UnitStates,
                TooltipAlignment = props.TooltipAlignment,
                HidePreview = true
            })
        end,

        Content = {
            scope:ModelDisplay(Utils.merge(props, {
                Size = scope:Lerp(UDim2.fromScale(2, 1), UDim2.new(2, 24, 1, 24), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageColor3 = scope:Lerp(Colors.White, Colors.Gray, buttonStates.HoverSpring),
                ShadowTransparency = 0,

                [Children] = {
                    -- scope:PrimaryButton(Utils.merge(props, { Size =
                    -- UDim2.fromOffset(56, 56), Position = UDim2.fromScale(0.5, 0.6),
                    -- AnchorPoint = Vector2.new(0.5, 0.5), Icon = Images.Icons_26px.Add,
                    -- Gradient = Colors.Gradients.Green, CornerRadius = UDim.new(0, 6),
                    -- ZIndex = 10, })),
                }
            }))
        }
    })))
end
