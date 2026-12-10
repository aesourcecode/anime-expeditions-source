local StarterGui = game:GetService("StarterGui")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local playerBlocked: BindableEvent = Utils.getCore("PlayerBlockedEvent")
local playerUnblocked: BindableEvent = Utils.getCore("PlayerUnblockedEvent")

local function getUserId(playerOrUserId: Player? | number?): number?
    if typeof(playerOrUserId) == "Instance" and playerOrUserId:IsA("Player") then
        playerOrUserId = playerOrUserId.UserId
    end
    return playerOrUserId
end

return function(scope: Fusion.Scope, playerOrUserId: Fusion.UsedAs<Player? | number?>)
    local scope = innerScope(scope, Fusion, State)
    local blockedUserIds = scope:Value()

    table.insert(
        scope,
        task.spawn(function()
            local success, result = pcall(StarterGui.GetCore, StarterGui, "GetBlockedUserIds")
            if success then
                blockedUserIds:set(result)
            end
        end)
    )
    table.insert(
        scope,
        playerBlocked.Event:Connect(function(player: Player)
            local userIds = peek(blockedUserIds) or {}

            if not table.find(userIds, player.UserId) then
                table.insert(userIds, player.UserId)
                blockedUserIds:set(userIds)
            end
        end)
    )
    table.insert(
        scope,
        playerUnblocked.Event:Connect(function(player: Player)
            local userIds = peek(blockedUserIds) or {}
            local index = table.find(userIds, player.UserId)

            if index then
                table.remove(userIds, index)
                blockedUserIds:set(userIds)
            end
        end)
    )

    return scope:Computed(function(use, scope: typeof(scope))
        local blockedUserIds = use(blockedUserIds) or {}
        local userId = getUserId(peek(playerOrUserId))
        return table.find(blockedUserIds, userId) ~= nil
    end)
end
