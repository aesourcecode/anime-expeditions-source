local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local playerFriended: BindableEvent = Utils.getCore("PlayerFriendedEvent")
local playerUnfriended: BindableEvent = Utils.getCore("PlayerUnfriendedEvent")
local cache = {}

local function getUserId(playerOrUserId: Player? | number?): number?
    if typeof(playerOrUserId) == "Instance" and playerOrUserId:IsA("Player") then
        return playerOrUserId.UserId
    end
    return if typeof(playerOrUserId) == "number" then playerOrUserId else nil
end

return function(scope: Fusion.Scope, playerOrUserId: Fusion.UsedAs<Player? | number?>)
    local scope = innerScope(scope, Fusion, State)

    -- States
    local isFriend = scope:Value(false)
    local thread

    -- Functions
    local function cancelRequest()
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end
    end

    local function updateFriendship()
        cancelRequest()
        local userId = getUserId(peek(playerOrUserId))
        isFriend:set(false)

        if not userId or userId <= 0 or not Players.LocalPlayer then
            return
        end
        if cache[userId] ~= nil then
            isFriend:set(cache[userId])
            return
        end

        thread = task.defer(function()
            for attempt = 1, 3 do
                local success, result = pcall(Players.LocalPlayer.IsFriendsWithAsync, Players.LocalPlayer, userId)
                if success then
                    cache[userId] = result
                    isFriend:set(result)
                    break
                end

                -- Failed requests are not cached as non-friends.
                if attempt < 3 then
                    task.wait(attempt)
                end
            end
            thread = nil
        end)
    end

    local function onFriendshipChanged(player: Player, value: boolean)
        local userId = getUserId(peek(playerOrUserId))
        if player.UserId == userId then
            cancelRequest()
            cache[userId] = value
            isFriend:set(value)
        end
    end

    table.insert(scope, cancelRequest)
    table.insert(scope, scope:Observer(playerOrUserId):onBind(updateFriendship))
    table.insert(
        scope,
        playerFriended.Event:Connect(function(player: Player)
            onFriendshipChanged(player, true)
        end)
    )
    table.insert(
        scope,
        playerUnfriended.Event:Connect(function(player: Player)
            onFriendshipChanged(player, false)
        end)
    )

    return isFriend
end
