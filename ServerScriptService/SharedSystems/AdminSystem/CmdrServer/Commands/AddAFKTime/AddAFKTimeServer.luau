local ServerStorage = game:GetService("ServerStorage")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, amount)
    local player = context.Executor
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local currentTime = playerClass:Get({ "EventData", "PreRelease", "TotalTime" }) or 0
    playerClass:ReconcileSet({ "EventData", "PreRelease", "TotalTime" }, currentTime + amount)
    return `success`
end
