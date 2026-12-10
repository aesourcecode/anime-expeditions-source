local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local GuideService = require(ServerScriptService.GameSystems.FirstMatchGuideSystem.Service)

return function(context, player: Player?)
    local executor = context.Executor
    local target = player or executor
    if not Information:HasCommandAccess(executor) then
        return "No permission."
    end
    if target ~= executor and not Information:IsTrusted(executor) then
        return "No access. You can't reset someone else's guide."
    end

    return GuideService.Reactivate(target)
end
