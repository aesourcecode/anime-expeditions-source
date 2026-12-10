local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local userIdCache = {}

return function(scope: Fusion.Scope, username: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)

    local userId = scope:Value()
    local fetchInProgress

    local function fetchUserId()
        local username = peek(username)

        if fetchInProgress ~= nil then
            task.cancel(fetchInProgress)
            fetchInProgress = nil
        end

        if type(username) ~= "string" then
            userId:set(nil)
        else
            -- check if already cached
            if userIdCache[username] then
                userId:set(userIdCache[username])
                return
            end

            userId:set(nil)

            -- fetch and store in cache
            fetchInProgress = task.spawn(function()
                local success, result = pcall(Players.GetUserIdFromNameAsync, Players, username)
                if success and result then
                    userIdCache[username] = result
                    userId:set(result)
                end

                fetchInProgress = nil
            end)
        end
    end
    if xtypeof(username) == "State" then
        table.insert(scope, scope:Observer(username):onBind(fetchUserId))
    else
        fetchUserId()
    end
    table.insert(scope, function()
        if fetchInProgress then
            pcall(task.cancel, fetchInProgress)
        end
    end)

    return userId
end
