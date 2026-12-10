local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State)

    local localPlayer = Players.LocalPlayer
    local leaderstats = scope:ChildOf(localPlayer, "leaderstats")
    local values = scope:ChildrenOf(leaderstats)

    return scope:Computed(function(use, scope: typeof(scope))
        local values = use(values) or {}
        local output, valueArray = {}, {}

        for _, value: ValueBase in values do
            table.insert(valueArray, value)
        end
        table.sort(valueArray, function(a: ValueBase, b: ValueBase)
            local isPrimaryA = a:FindFirstChild("IsPrimary") ~= nil
            local isPrimaryB = b:FindFirstChild("IsPrimary") ~= nil
            if isPrimaryA ~= isPrimaryB then
                return isPrimaryA
            end

            local priorityA = a:FindFirstChild("Priority")
            local priorityB = b:FindFirstChild("Priority")
            priorityA = priorityA and priorityA.Value or 0
            priorityB = priorityB and priorityB.Value or 0

            if priorityA ~= priorityB then
                return priorityA < priorityB
            end
            return a.Name < b.Name
        end)
        for _, value in valueArray do
            table.insert(output, value.Name)
        end
        return output
    end)
end
