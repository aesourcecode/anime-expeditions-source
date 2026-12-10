local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Information = require(ReplicatedStorage.Shared.Information)
local WebhookModule = require(game.ServerScriptService.SharedSystems.RemoteGuardSystem.Webhook)

local WEBHOOK_URL =
    "https://discord.com/api/webhooks/1546299367474864180/-yaDYH6Z9qMzLePAOsvZxhzdpX17TWX0vVcYmJwXcrdHavoPG5ltIy_kwkbxEZIPkgn5"
local SOURCE_NAME = "Anime Expeditions Testing"
local EMBED_COLOR = 0x9500ff
local _MAX_FIELDS = 24
local _REPORT_COOLDOWN = 5
local THUMBNAIL_ENDPOINT =
    "https://thumbnails.roproxy.com/v1/users/avatar-headshot?userIds=%d&size=420x420&format=png&isCircular=false"
local _DISCORD_FIELD_VALUE_LIMIT = 1024
local _DISCORD_EMBED_CHAR_BUDGET = 5500
local ignoredCommandGroups = { "DefaultUtil" }

local function getThumbnailUrl(userId: number): string?
    local requestSuccess, response = pcall(function()
        return HttpService:GetAsync(string.format(THUMBNAIL_ENDPOINT, userId))
    end)

    if not requestSuccess then
        return nil
    end

    local decodeSuccess, decoded = pcall(HttpService.JSONDecode, HttpService, response)
    if not decodeSuccess then
        return nil
    end

    local entry = decoded.data and decoded.data[1]
    if not entry or entry.state ~= "Completed" then
        return nil
    end

    return entry.imageUrl
end

return function(context)
    if Information:IsTestPlace() then
        return
    end
    if RunService:IsStudio() then
        return
    end
    if context.Group and table.find(ignoredCommandGroups, context.Group) then
        return
    end

    local executor: Player = context.Executor
    if not executor then
        return
    end

    local userId = executor.UserId

    local fields = {
        { name = "Player", value = `{executor.Name} ({executor.UserId})`, inline = true },
        { name = "Account Age", value = `{executor.AccountAge} days`, inline = true },

        { name = "Command Name", value = context.Name, inline = false },
        { name = "Command Description", value = context.Description, inline = false },
        { name = "Command Group", value = context.Group, inline = false },
        { name = "Raw Command", value = context.RawText, inline = false }
    }

    local embed = {
        title = "Command Executed",
        color = EMBED_COLOR,
        fields = fields,
        footer = { text = `CommandLogs \xC2\xB7 {SOURCE_NAME}` },
        timestamp = DateTime.now():ToIsoDate()
    }

    local thumbnailUrl = getThumbnailUrl(userId)

    if thumbnailUrl then
        embed.thumbnail = { url = thumbnailUrl }
    end
    WebhookModule.Post(WEBHOOK_URL, { embeds = { embed } })
end
