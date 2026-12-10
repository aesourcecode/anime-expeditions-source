local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local RewardSlot = require(Package.Components.Base.Slot.Reward)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Burst = require(Package.Components.Effects.Burst)
}

type Properties = ThemedBlock.Properties & RewardSlot.Properties

local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = Constants.CornerRadius.Block,
    DisplayType = "Textless"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local effectParent = scope:Value()
    local gradient = props.Gradient

    table.insert(
        scope,
        scope:Observer(props.Claimed):onChange(function()
            scope:Burst({
                Size = UDim2.fromScale(4, 4),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = gradient,
                Count = 16,
                Parent = effectParent,
                ZIndex = 100
            })
        end)
    )

    return scope:RewardSlot(props)
end
