local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui

local connections = {}
local blacklist = {
    Cmdr = true
}

Nodes.TOGGLE_UI_STATE:Connect(function(guiNames: { string }, state: boolean?, connect: boolean?)
    warn(guiNames, state)
    if guiNames[1] == "All" then
        for _, guiElement in playerGui:GetChildren() do
            if blacklist[guiElement.Name] then
                continue
            end

            local newState = if state ~= nil then state else true
            guiElement.Enabled = newState

            if connections[guiElement] then
                connections[guiElement]:Disconnect()
                connections[guiElement] = nil
            end
        end
    else
        for _, guiName in guiNames do
            if blacklist[guiName] then
                continue
            end

            local guiElement: ScreenGui = playerGui:FindFirstChild(guiName)
            if not guiElement then
                return
            end

            local newState = state or not guiElement.Enabled

            if connections[guiElement] then
                connections[guiElement]:Disconnect()
                connections[guiElement] = nil
            end

            if connect then
                connections[guiElement] = guiElement:GetPropertyChangedSignal("Enabled"):Connect(function()
                    guiElement.Enabled = newState
                end)
            end

            guiElement.Enabled = newState
        end
    end
end)
