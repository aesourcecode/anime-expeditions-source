local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, userId, beforeDate)
    local executor = context.Executor

    local year, month, day = beforeDate:match("^(%d+)-(%d+)-(%d+)$")
    if not year or not month or not day then
        return `invalid date format - use YYYY-MM-DD`
    end

    local ok, maxDate = pcall(DateTime.fromUniversalTime, tonumber(year), tonumber(month), tonumber(day))
    if not ok then
        return `invalid date: {beforeDate}`
    end

    local success, message = Nodes.VIEW_PROFILE_VERSION:InvokeSelf(userId, maxDate)
    warn(message)
    return "success, check console"
end
