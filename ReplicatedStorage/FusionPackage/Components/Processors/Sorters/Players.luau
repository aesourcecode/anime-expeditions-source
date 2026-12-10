local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    IsFriend = require(Package.Components.Processors.IsFriend)
}

type Properties = {
    Players: Fusion.UsedAs<{ Player }>,
    [any]: any
}

return function(scope: Fusion.Scope, players: Fusion.UsedAs<{ Player }>)
    local scope = innerScope(scope, Fusion, State, Components)

    local playerKeys = scope:ForPairs(players, function(use, scope: typeof(scope), index: number, player: Player)
        return player, true
    end)
    local friendStatuses = scope:ForPairs(playerKeys, function(use, scope: typeof(scope), player: Player)
        return player, scope:IsFriend(player)
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local friendStatuses = use(friendStatuses)
        local output = {}

        for player, isFriend in friendStatuses do
            table.insert(output, player)
        end
        table.sort(output, function(a, b)
            local isFriendA = use(friendStatuses[a])
            local isFriendB = use(friendStatuses[b])
            if isFriendA ~= isFriendB then
                return isFriendA == true
            end
            return a.DisplayName < b.DisplayName
        end)
        return output
    end)
end
