local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = require(game.ServerStorage.Modules.CloudServices).MessagingService

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(ReplicatedStorage.Shared.Utils)

Nodes.SEND_GLOBAL_CHATMESSAGE:IgnoreClient()
Nodes.SEND_GLOBAL_CHATMESSAGE:Connect(function(player, message, ...)
    local formattedMessage = Utils:GetFilteredText(player, message)
    MessagingService:PublishAsync("GLOBAL_CHAT_MESSAGE", {
        Message = formattedMessage
    })
end)

MessagingService:SubscribeAsync("GLOBAL_CHAT_MESSAGE", function(messageData)
    local message = messageData.Data.Message
    Nodes.SYSTEM_NOTIFICATION:FireAllClients(message, true)
end)

Nodes.SEND_GLOBAL_ANNOUNCEMENT_PROMPT:IgnoreClient()
Nodes.SEND_GLOBAL_ANNOUNCEMENT_PROMPT:Connect(function(player, message)
    local formattedMessage = Utils:GetFilteredText(player, message)
    MessagingService:PublishAsync("GLOBAL_ANNOUNCEMENT", {
        Message = formattedMessage,
        UserId = player.UserId
    })
end)

MessagingService:SubscribeAsync("GLOBAL_ANNOUNCEMENT", function(messageData)
    local message = messageData.Data.Message
    local userId = messageData.Data.UserId
    Nodes.ANNOUNCE_MESSAGE_CLIENT:FireAllClients(userId, message, true)
end)
