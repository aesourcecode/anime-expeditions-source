local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    RestockTime: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 16)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local osTime = scope:ServerTime()

    return scope:MultiLabeledBar(Utils.merge(props, {
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local refreshTime = use(props.RestockTime) or 60 * 60
            local osTime = use(osTime)
            local timeLeft = refreshTime - osTime % refreshTime
            return timeLeft / refreshTime
        end),
        Labels = {
            [1] = {
                Text = "Shop Restock",
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local refreshTime = use(props.RestockTime) or 60 * 60
                    local osTime = use(osTime)
                    return Utils.formatTime(refreshTime - osTime % refreshTime, 2, "Long")
                end),
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }
        }
    }))
end
