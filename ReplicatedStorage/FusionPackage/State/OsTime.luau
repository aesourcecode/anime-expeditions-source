local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope): Fusion.Value<number>
    local value = scope:Value(os.time())

    table.insert(
        scope,
        RunService.Heartbeat:Connect(function()
            value:set(os.time())
        end)
    )

    return value
end
