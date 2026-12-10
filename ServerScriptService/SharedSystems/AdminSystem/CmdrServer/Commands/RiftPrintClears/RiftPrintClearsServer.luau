local ServerScriptService = game:GetService("ServerScriptService")
local RiftClears = require(ServerScriptService.GameSystems.RiftSystem.RiftClears)

return function(context)
    return RiftClears.Describe(context.Executor)
end
