local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(toggleInputBindings: boolean?)
    local cleanupCallback, cleanedUp = nil, false

    task.spawn(function()
        cleanupCallback = Nodes.DISABLE_CHARACTER_MOVEMENT:InvokeSelf()

        if cleanedUp then
            cleanupCallback()
            cleanupCallback = nil
        end
    end)

    if toggleInputBindings ~= false then
        Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(false)
    end

    return function()
        cleanedUp = true

        if toggleInputBindings ~= false then
            Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(true)
        end
        if cleanupCallback then
            cleanupCallback()
            cleanupCallback = nil
        end
    end
end
