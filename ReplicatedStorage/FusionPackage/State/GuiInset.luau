local GuiService = game:GetService("GuiService")
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope): Fusion.Value<Vector2>
    local output = scope:Value(Vector2.zero)

    local function updateOutput()
        local inset = GuiService:GetGuiInset()
        output:set(inset)
    end
    table.insert(scope, task.delay(2, updateOutput))
    table.insert(scope, task.delay(5, updateOutput))
    table.insert(scope, task.delay(15, updateOutput))
    updateOutput()

    return output
end
