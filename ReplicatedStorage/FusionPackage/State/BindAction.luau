local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, action: string, callback: (...any) -> nil)
    if rawget(Actions, action) then
        warn(`[BindAction] Overriding {action}!`)
    end

    Actions[action] = callback

    table.insert(scope, function()
        if rawget(Actions, action) == callback then
            Actions[action] = nil
        end
    end)
end
