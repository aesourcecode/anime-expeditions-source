local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local usernameCache = {}

return function(scope: Fusion.Scope, userID: Fusion.UsedAs<number>)
    local scope = innerScope(scope, Fusion, State)

    local username = scope:Value()
    local fetchInProgress

    local function fetchUsername()
        local userId = tonumber(peek(userID))

        if fetchInProgress ~= nil then
            task.cancel(fetchInProgress)
            fetchInProgress = nil
        end

        if type(userId) ~= "number" then
            username:set(nil)
        else
            -- check if already cached
            if usernameCache[userId] then
                username:set(usernameCache[userId])
                return
            end

            username:set(nil)

            -- fetch and store in cache
            fetchInProgress = task.spawn(function()
                local success, result = pcall(Players.GetNameFromUserIdAsync, Players, userId)
                if success and result then
                    usernameCache[userId] = result
                    username:set(result)
                end

                fetchInProgress = nil
            end)
        end
    end
    if xtypeof(userID) == "State" then
        table.insert(scope, scope:Observer(userID):onBind(fetchUsername))
    else
        fetchUsername()
    end
    table.insert(scope, function()
        if fetchInProgress then
            pcall(task.cancel, fetchInProgress)
        end
    end)

    return username
end
