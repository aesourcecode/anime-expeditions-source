local Players = game:GetService("Players")

local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local userThumbnailCache = {}

local function getUserThumbnailFromUserId(userId: number, thumbnailSize: Enum.ThumbnailSize)
    local tries = 0
    local maxTries = 100
    local attemptDelay = 3

    local success, userThumbnail
    local foundUserInfo

    repeat
        success, userThumbnail =
            pcall(Players.GetUserThumbnailAsync, Players, userId, Enum.ThumbnailType.HeadShot, thumbnailSize)

        if not userThumbnail then
            tries += 1
            task.wait(attemptDelay)
        end

    until userThumbnail or tries >= maxTries
    return userThumbnail
end

return function(scope: Fusion.Scope, userID: Fusion.UsedAs<number>, thumbnailSize: Fusion.UsedAs<Enum.ThumbnailSize>?)
    local scope = innerScope(scope, Fusion)

    local userThumbnail = scope:Value("")
    local fetchInProgress

    local function fetchUserThumbnail()
        local userId = tonumber(peek(userID))
        local thumbnailSize = peek(thumbnailSize) or Enum.ThumbnailSize.Size48x48

        if fetchInProgress ~= nil then
            task.cancel(fetchInProgress)
            fetchInProgress = nil
        end

        if type(userId) ~= "number" then
            userThumbnail:set("")
        else
            local cacheKey = `{userId}{thumbnailSize.Name}`

            -- check if already cached
            if userThumbnailCache[cacheKey] then
                userThumbnail:set(userThumbnailCache[cacheKey])
                return
            end

            userThumbnail:set("")

            -- fetch and store in cache
            fetchInProgress = task.spawn(function()
                local fetchedThumbnail = getUserThumbnailFromUserId(userId, thumbnailSize)

                if fetchedThumbnail then
                    userThumbnailCache[cacheKey] = fetchedThumbnail
                end

                userThumbnail:set(fetchedThumbnail)
                fetchInProgress = nil
            end)
        end
    end
    if xtypeof(userID) == "State" then
        table.insert(scope, scope:Observer(userID):onBind(fetchUserThumbnail))
    else
        fetchUserThumbnail()
    end
    table.insert(scope, function()
        if fetchInProgress then
            pcall(task.cancel, fetchInProgress)
        end
    end)

    return userThumbnail
end
