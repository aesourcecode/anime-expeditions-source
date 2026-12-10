local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not workspace:GetAttribute("CmdrReady") then
    workspace:GetAttributeChangedSignal("CmdrReady"):Wait()
end

local Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"))
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Player = game.Players.LocalPlayer
Information:WaitForSync()

local state = Player:GetAttribute("CmdrAllowed")
Cmdr:SetEnabled(state)
Cmdr:SetActivationKeys({ Enum.KeyCode.F2 })

local chat = game:GetService("TextChatService")
local command = Instance.new("TextChatCommand")
command.Parent = chat:WaitForChild("TextChatCommands")
command.PrimaryAlias = "/cmd"
command.SecondaryAlias = "/opencmd"

command.Triggered:Connect(function()
    Cmdr:Show()
end)

Player:GetAttributeChangedSignal("CmdrAllowed"):Connect(function()
    local value = Player:GetAttribute("CmdrAllowed")
    Cmdr:SetEnabled(value)
end)
