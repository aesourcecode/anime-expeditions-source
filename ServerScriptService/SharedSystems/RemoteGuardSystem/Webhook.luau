local HttpService = game:GetService("HttpService")

local DISCORD_HOSTS = { "discord.com", "discordapp.com" }
local PROXY_HOST = "discord-proxy.anime-expedition.workers.dev"

local Webhook = {}

local function toProxyUrl(url: string): string
    for _, discordHost in DISCORD_HOSTS do
        local proxiedUrl = url:gsub(discordHost, PROXY_HOST, 1)
        if proxiedUrl ~= url then
            return proxiedUrl
        end
    end

    return url
end

function Webhook.Post(url: string, payload: { [string]: any }): boolean
    local proxiedUrl = toProxyUrl(url)

    local success, result = pcall(function()
        return HttpService:PostAsync(proxiedUrl, HttpService:JSONEncode(payload), Enum.HttpContentType.ApplicationJson)
    end)

    if not success then
        warn("Webhook POST failed:", result)
        return false
    end

    return true
end

return Webhook
