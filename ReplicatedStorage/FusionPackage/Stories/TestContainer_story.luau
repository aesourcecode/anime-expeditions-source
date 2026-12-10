local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Container = require(Package.Components.Base.Container)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local value = scope:Value(1)
    local input = scope:Output(table.create, value, true)
    local content = scope:ForPairs(input, function(use, scope: typeof(scope), index: number)
        print(index)
        local a = scope:New "Frame" {}
        a.Destroying:Once(function()
            print(`destroying {index}`)
        end)
        return index, a
    end)

    scope:New "Frame" {
        Parent = target,

        [Children] = scope:Container({
            Constructor = function(scope: typeof(scope), content: Fusion.Child)
                return scope:New "Frame" {
                    [Children] = content
                }
            end,
            Content = content
        })
    }

    table.insert(
        scope,
        task.spawn(function()
            while true do
                value:set(peek(value) + 1)
                task.wait(1)
            end
        end)
    )

    return function()
        scope:doCleanup()
    end
end
