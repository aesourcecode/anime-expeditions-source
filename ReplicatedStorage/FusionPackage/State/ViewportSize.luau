local Fusion = require("@packages/Fusion")
local currentCamera = workspace.CurrentCamera

return function(scope: Fusion.Scope)
    local viewportSize = scope:Value(currentCamera.ViewportSize)

    table.insert(
        scope,
        currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            viewportSize:set(currentCamera.ViewportSize)
        end)
    )

    return viewportSize
end
