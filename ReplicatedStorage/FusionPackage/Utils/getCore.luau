local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")

local function getMockCore(parameterName: string)
    return Instance.new("BindableEvent")
end

local function getCore(parameterName: string)
    local success

    if RunService:IsRunning() then
        repeat
            success = pcall(function()
                StarterGui:GetCore(parameterName)
            end)
            if not success then
                task.wait(0.1)
            end
        until success

        return StarterGui:GetCore(parameterName)
    else
        return getMockCore(parameterName)
    end
end

return getCore
