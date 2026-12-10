local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local inputBindings = {}

return function(scope: Fusion.Scope, inputName: string, callback: (isPressed: boolean) -> ())
    local actionKey = `{inputName}InputAction`

    if not rawget(Actions, actionKey) then
        Actions[actionKey] = function(isPressed: boolean)
            local callbacks = inputBindings[inputName] or {}

            -- if inputName == "PlaceGameUnit" then warn("PlaceGameUnit") print(actionKey,
            -- isPressed, #callbacks) print(debug.traceback()) end

            for _, callback in callbacks do
                task.spawn(callback, isPressed)
            end
        end
    end

    local callbacks = inputBindings[inputName]

    if not callbacks then
        callbacks = {}
        inputBindings[inputName] = callbacks
    end

    table.insert(inputBindings[inputName], callback)

    table.insert(scope, function()
        local index = table.find(callbacks, callback)
        if index then
            table.remove(callbacks, index)

            if not next(callbacks) then
                inputBindings[inputName] = nil
            end
        end
    end)
end
