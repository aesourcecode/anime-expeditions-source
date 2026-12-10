local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")

-- Use placeholder while previewing UI via storybook
local isRunning = RunService:IsRunning()

return function(scope: Fusion.Scope): Fusion.Value<Enum.DisplaySize>
    local output = scope:Value()

    if not isRunning then
        local function updateOutput()
            for _, enum in Enum.DisplaySize:GetEnumItems() do
                local isEnabled = Package:GetAttribute(enum.Name)
                if isEnabled then
                    output:set(enum)
                    return
                end
            end
            output:set(Enum.DisplaySize.Large)
        end
        table.insert(scope, Package.AttributeChanged:Connect(updateOutput))
        updateOutput()
    else
        output:set(GuiService.ViewportDisplaySize)

        table.insert(
            scope,
            GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(function()
                output:set(GuiService.ViewportDisplaySize)
            end)
        )
    end
    return output
end
