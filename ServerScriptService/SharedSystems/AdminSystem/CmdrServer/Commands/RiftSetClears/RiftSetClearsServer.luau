local ServerScriptService = game:GetService("ServerScriptService")
local RiftClears = require(ServerScriptService.GameSystems.RiftSystem.RiftClears)

return function(context, count: number)
    return RiftClears.SetCount(context.Executor, count)
end
