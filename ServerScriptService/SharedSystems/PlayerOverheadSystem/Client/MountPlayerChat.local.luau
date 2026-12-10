local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local MAX_DISPLAYED_MESSAGES = 5
local _scope = scoped(Fusion, State)
local localPlayer = Players.LocalPlayer

local function addMessage(message: TextChatMessage)
    if message.TextSource and message.TextSource.UserId ~= localPlayer.UserId then
        local status = message.Status
        if status == Enum.TextChatMessageStatus.Sending then
            status = message:GetPropertyChangedSignal("Status"):Wait()
        end
        if status ~= Enum.TextChatMessageStatus.Success then
            return
        end
    end

    local textSource = message.TextSource
    local userId = textSource and textSource.UserId
    local player = userId and Players:GetPlayerByUserId(userId)
    if not player then
        return
    end

    local messages = peek(Dependencies.PlayerChatMessages)
    local playerMessages = messages[player]
    if not playerMessages then
        playerMessages = {}
        messages[player] = playerMessages
    end

    if #playerMessages >= MAX_DISPLAYED_MESSAGES then
        table.remove(playerMessages)
    end

    table.insert(playerMessages, 1, message)
    Dependencies.PlayerChatMessages:set(messages)

    task.delay(15, function()
        local index = table.find(playerMessages, message)
        if index then
            table.remove(playerMessages, index)
            Dependencies.PlayerChatMessages:set(messages)
        end
    end)
end

local function onPlayerRemoving(player: Player)
    local messages = peek(Dependencies.PlayerChatMessages)
    local playerMessages = messages[player]
    if playerMessages then
        table.clear(playerMessages)
        messages[player] = nil
        Dependencies.PlayerChatMessages:set(messages)
    end
end

TextChatService.MessageReceived:Connect(addMessage)
Players.PlayerRemoving:Connect(onPlayerRemoving)
