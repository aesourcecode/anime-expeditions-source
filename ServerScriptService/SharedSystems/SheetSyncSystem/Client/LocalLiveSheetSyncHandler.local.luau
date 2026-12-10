local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local function syncModuleScript(module: ModuleScript, t)
    if not module then
        return
    end

    local writerModule = module:FindFirstChild("Writer")
    if writerModule then
        local success, result = pcall(require, writerModule)
        if success then
            local _changed = result(t)

            Nodes.LIVE_SYNC_SHEET_CHANGED:FireSelf(module.Name)
        else
            warn(result)
        end
    else
        warn(`No writer found for module {module.Name}`)
    end
end
Nodes.LIVE_SYNC_CHANGES:Connect(function(module: ModuleScript, t)
    syncModuleScript(module, t)
end)
