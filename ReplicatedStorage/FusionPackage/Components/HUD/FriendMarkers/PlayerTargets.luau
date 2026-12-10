local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    IsFriend = require(Package.Components.Processors.IsFriend)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)
    local players = scope:ChildrenOf(Players)

    return scope:ForPairs(players, function(use, scope: typeof(scope), index, player: Player)
        if not player:IsA("Player") or player == Players.LocalPlayer then
            return nil, nil
        end

        -- User IDs identify records; string keys keep Fusion from compacting them.
        return tostring(player.UserId),
            {
                UserId = player.UserId,
                DisplayName = scope:PropertyOf(player, "DisplayName"),
                IsFriend = scope:IsFriend(scope:Value(player.UserId)),
                Player = player
            }
    end)
end
