local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Fusion = require("@packages/Fusion")
local playerGui = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else StarterGui

return function(scope: Fusion.Scope)
    const reference = playerGui:WaitForChild("Reference")
    local output = scope:Value(Vector2.zero)

    if reference then
        assert(reference:IsA("ScreenGui"), 'The viewport reference must be a "ScreenGui".')
        output:set(reference.AbsoluteSize)

        table.insert(
            scope,
            reference:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                output:set(reference.AbsoluteSize)
            end)
        )
    end

    return output
end
