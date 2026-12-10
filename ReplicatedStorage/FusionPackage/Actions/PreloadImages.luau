local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
local isRunning = RunService:IsRunning()

return function(scope, input: string | { string })
    local inputType = type(input)
    if inputType == "string" then
        input, inputType = { input }, "table"
    end
    if inputType ~= "table" then
        return
    end

    local parent
    if isRunning then
        parent = localPlayer.PlayerGui:FindFirstChild("Reference")
            or localPlayer.PlayerGui:FindFirstChildOfClass("ScreenGui")
    else
        parent = CoreGui:QueryDescendants("ScreenGui[Enabled=true]")[1]
    end
    if not parent then
        return
    end

    for _, image in input do
        local imageLabel: ImageLabel = scope:New "ImageLabel" {
            Size = UDim2.new(),
            Image = image,
            Parent = parent
        }
        if not imageLabel.IsLoaded then
            table.insert(
                scope,
                imageLabel:GetPropertyChangedSignal("IsLoaded"):Once(function()
                    imageLabel:Destroy()
                end)
            )
        else
            imageLabel:Destroy()
        end
    end
end
