local UserService = game:GetService("UserService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local userInfoCache = {}

local function getPendingInfo(userId: number?)
    return {
        Username = if userId then tostring(userId) else "Loading...",
        DisplayName = "Loading..."
    }
end

local function getUserInfoFromUserId(userId: number)
    local tries = 0
    local maxTries = 100
    local attemptDelay = 3

    local success, userInfos
    local foundUserInfo

    repeat
        success, userInfos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, { userId })

        if success then
            for _, userInfo in userInfos or {} do
                if userInfo.Id == userId then
                    foundUserInfo = userInfo
                    break
                end
            end
        end

        if not foundUserInfo then
            tries += 1
            task.wait(attemptDelay)
        end

    until foundUserInfo or tries >= maxTries
    return foundUserInfo
end

return function(scope: Fusion.Scope, userID: Fusion.UsedAs<number>)
    local scope = innerScope(scope, Fusion, State)

    local userInfo = scope:Value(getPendingInfo(peek(userID)))
    local fetchInProgress

    local function fetchUserInfo()
        local userId = tonumber(peek(userID))

        if fetchInProgress ~= nil then
            task.cancel(fetchInProgress)
            fetchInProgress = nil
        end

        if type(userId) ~= "number" then
            userInfo:set(nil)
        else
            -- check if already cached
            if userInfoCache[userId] then
                userInfo:set(userInfoCache[userId])
                return
            end

            userInfo:set(getPendingInfo(userId))

            -- fetch and store in cache
            fetchInProgress = task.spawn(function()
                local fetchedInfo = getUserInfoFromUserId(userId)

                if fetchedInfo then
                    userInfoCache[userId] = fetchedInfo
                end

                userInfo:set(fetchedInfo)
                fetchInProgress = nil
            end)
        end
    end
    if xtypeof(userID) == "State" then
        table.insert(scope, scope:Observer(userID):onBind(fetchUserInfo))
    else
        fetchUserInfo()
    end
    table.insert(scope, function()
        if fetchInProgress then
            pcall(task.cancel, fetchInProgress)
        end
    end)

    return {
        Username = scope:KeyOf(userInfo, "Username"),
        DisplayName = scope:KeyOf(userInfo, "DisplayName"),
        IsLoaded = scope:IsValid(scope:KeyOf(userInfo, "Id"))
    }
end
