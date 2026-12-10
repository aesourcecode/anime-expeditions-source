local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ScreenTransition = require(script.Parent)
local Components = {
    ScreenTransition = require(script.Parent)
}
type Properties = ScreenTransition.Properties & {
    Duration: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local isEnabled = scope:Value(true)
    local thread = coroutine.running()
    local introTime, outroTime = 0.45, 0.15
    local totalTime = props.Duration or 0.6

    scope:ScreenTransition(Utils.merge(props, {
        Enabled = isEnabled
    }))

    table.insert(
        scope,
        task.delay(introTime, function()
            coroutine.resume(thread)

            table.insert(
                scope,
                task.delay(totalTime - introTime, function()
                    isEnabled:set(false)

                    table.insert(
                        scope,
                        task.delay(outroTime, function()
                            scope:doCleanup()
                        end)
                    )
                end)
            )
        end)
    )
    table.insert(scope, function()
        pcall(coroutine.resume, thread)
    end)
    return coroutine.yield(thread)
end
