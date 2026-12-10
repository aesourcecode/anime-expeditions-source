local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)

return function(inputName: string, isPressed: boolean)
    local actionKey = `{inputName}InputAction`
    Actions[actionKey](isPressed)
end
