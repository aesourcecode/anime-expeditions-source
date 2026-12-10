local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local SkillPointCounter = require(Package.Components.Game.GameUnitView.GameCounter.Themes.SkillPoints)
local Components = {
    Block = require(Package.Components.Base.Block),
    MeterProcessor = require(Package.Components.Processors.Meter),
    SkillPointCounter = require(Package.Components.Game.GameUnitView.GameCounter.Themes.SkillPoints)
}

type Properties = SkillPointCounter.Properties
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Bottom
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Block(Utils.merge(props, {
        [Keys.Tooltip] = false,

        [Children] = {
            props[Children],

            scope:SkillPointCounter(Utils.merge(props, {
                Size = UDim2.new(),
                AutomaticSize = Enum.AutomaticSize.XY,
                CounterStates = props.MeterStates
            }))
        }
    }))
end
