local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)
local GuildService = require(script.Parent.GuildService)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local GUILD_ACTION_COOLDOWN = 2

local function getTargetGuild(targetUserId: number)
    if Information.GuildDisabled then
        return
    end
    return GuildService.GetPlayerGuild(targetUserId)
end

local function runGuildMethod(player: Player, method: string, ...)
    if Information.GuildDisabled then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("GuildAction", GUILD_ACTION_COOLDOWN) then
        local remaining = playerClass:GetDebounceCooldown("GuildAction", GUILD_ACTION_COOLDOWN)
        playerClass:SendWarning(`Please wait {remaining}s before doing that again!`)
        return
    end

    local success, reason = GuildService[method](player, ...)
    if reason then
        playerClass:SendWarning(reason)
    end
end

Nodes.GUILD_ADDSTAT:IgnoreClient()
Nodes.GUILD_ADDSTAT:Connect(function(player: Player, stat: string, value: number, clientOpId: string?)
    if Information.GuildDisabled then
        return
    end
    return GuildService.AddStat(player, stat, value, clientOpId)
end)

Nodes.GUILD_ADDEXP:IgnoreClient()
Nodes.GUILD_ADDEXP:Connect(function(...)
    if Information.GuildDisabled then
        return
    end
    GuildService.AddExp(...)
end)

Nodes.GET_PLAYER_GUILD:IgnoreClient()
Nodes.GET_PLAYER_GUILD:Connect(getTargetGuild)

Nodes.GUILD_SET_LEADERBOARDENABLED:IgnoreClient()
Nodes.GUILD_SET_LEADERBOARDENABLED:Connect(function(guildName: string, enabled: boolean): (boolean, string?)
    if Information.GuildDisabled then
        return
    end

    local normalizedName = GuildService.NormalizeGuildName(guildName)
    if normalizedName == "" then
        return false, `Could not normalize the guild name..`
    end

    local guildId = GuildService.GetGuildIdFromName(normalizedName)
    if not guildId then
        return false, `Could not get guild Id from the name..`
    end

    return GuildService.UpdateGuild(guildId, function(data)
        data.LeaderboardEnabled = enabled == true
        return true
    end)
end)

Nodes.GUILD_CREATE:Connect(function(player: Player, guildInfo: {})
    runGuildMethod(player, "CreateGuild", guildInfo)
end)
Nodes.GUILD_LEAVE:Connect(function(player: Player)
    runGuildMethod(player, "LeaveGuild")
end)
Nodes.GUILD_DISBAND:Connect(function(player: Player)
    runGuildMethod(player, "Disband")
end)

Nodes.GUILD_INVITE:Connect(function(player: Player, targetUsername: number)
    runGuildMethod(player, "Invite", targetUsername)
end)
Nodes.GUILD_ACCEPT:Connect(function(player: Player, guildId: string)
    runGuildMethod(player, "AcceptInvite", guildId)
end)
Nodes.GUILD_DECLINE:Connect(function(player: Player, guildId: string)
    runGuildMethod(player, "DeclineInvite", guildId)
end)
Nodes.GUILD_KICK:Connect(function(player: Player, targetUserId: number)
    runGuildMethod(player, "Kick", targetUserId)
end)
Nodes.GUILD_SETROLE:Connect(function(player: Player, targetUserId: number, newRole: string)
    runGuildMethod(player, "SetRole", targetUserId, newRole)
end)

Nodes.GUILD_ADDANNOUNCEMENT:Connect(function(player: Player, message: string)
    runGuildMethod(player, "AddAnnouncement", message)
end)
Nodes.GUILD_REMOVEANNOUNCEMENT:Connect(function(player: Player, announcementId: string)
    runGuildMethod(player, "RemoveAnnouncement", announcementId)
end)
Nodes.GUILD_PINANNOUNCEMENT:Connect(function(player: Player, announcementId: string)
    runGuildMethod(player, "PinAnnouncement", announcementId)
end)

Nodes.GUILD_DONATEGOLD:Connect(function(player: Player, amount: number)
    runGuildMethod(player, "DonateGold", amount)
end)
Nodes.GUILD_BUYPRODUCT:Connect(function(player: Player, productId: string?, ...)
    runGuildMethod(player, "BuyProduct", productId or "", ...)
end)

Nodes.GET_FILTERED_TEXT:IgnoreClient()
Nodes.GET_FILTERED_TEXT:Connect(function(player: Player, text: string)
    if Information.GuildDisabled then
        return
    end

    local success, filteredText = pcall(function()
        local filteredResult = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
        return filteredResult:GetNonChatStringForBroadcastAsync()
    end)
    return success, filteredText
end)

Nodes.TEXT_ISFILTERED:IgnoreClient()
Nodes.TEXT_ISFILTERED:Connect(function(player: Player, text: string)
    if Information.GuildDisabled then
        return
    end

    local success, result = Nodes.GET_FILTERED_TEXT:InvokeSelf(player, text)
    local isFiltered = not success or result ~= text
    return isFiltered
end)

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
    if Information.GuildDisabled then
        return
    end

    if playerClass and playerClass:IsInAFKChamber() then
        return
    end
    if playerClass and not playerClass:HasGameAccess() then
        return
    end

    local guildId = playerClass:Get({ "GuildId" })
    if not guildId then
        return
    end

    local guildData = GuildService.GetGuildData(guildId)
    local playerId = player.UserId

    if not guildData or guildData.Disbanded or not guildData.Members[tostring(playerId)] then
        task.spawn(GuildService.SetPlayerGuild, playerId, nil)
        return
    end

    GuildService.UserGuilds[player.UserId] = guildId
    GuildService.ConnectGuild(guildId)
    GuildService.Push(player)
    GuildService.SetPlayerGuildInfo(player, GuildService.GetGuildData(guildId))
end)

Players.PlayerRemoving:Connect(function(player: Player)
    if Information.GuildDisabled then
        return
    end

    local guildId = GuildService.UserGuilds[player.UserId]
    GuildService.UserGuilds[player.UserId] = nil

    if not guildId then
        return
    end
    GuildService.RemovePlayerFromGuildIndex(player, guildId)
end)
