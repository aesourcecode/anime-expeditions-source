local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Duration: Fusion.UsedAs<number>?,
    Skipped: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local length = scope:Length(props.Text)

    return scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
        local text = use(props.Text)

        if type(text) == "string" then
            local graphemes = use(length)
            local tweenInfo = TweenInfo.new(math.min(graphemes * 0.02, 2), Enum.EasingStyle.Linear)

            local goalState = scope:Value(0)
            local tweenState = scope:Tween(goalState, tweenInfo)

            table.insert(
                scope,
                task.delay(0, function()
                    goalState:set(graphemes)
                end)
            )

            return scope:Switch(props.Skipped)({
                Default = tweenState,
                [true] = goalState
            })
        end
        return 0
    end))
end
