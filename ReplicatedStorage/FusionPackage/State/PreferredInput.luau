local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")

-- Use placeholder while previewing UI via storybook
local isRunning = RunService:IsRunning()

return function(scope: Fusion.Scope): Fusion.Value<Enum.PreferredInput>
    local output = scope:Value()

    if not isRunning then
        local function updateOutput()
            for _, enum in Enum.PreferredInput:GetEnumItems() do
                local isEnabled = Package:GetAttribute(enum.Name)
                if isEnabled then
                    output:set(enum)
                    return
                end
            end
            output:set(Enum.PreferredInput.KeyboardAndMouse)
        end
        table.insert(scope, Package.AttributeChanged:Connect(updateOutput))
        updateOutput()
    else
        output:set(UserInputService.PreferredInput)

        table.insert(
            scope,
            UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
                output:set(UserInputService.PreferredInput)
            end)
        )
    end
    return output
end
