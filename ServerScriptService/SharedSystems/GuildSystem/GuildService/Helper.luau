local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildInfo = require(ReplicatedStorage.Shared.Information.GuildInfo)
local TableUtil = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)
local Nodes = require(ReplicatedStorage.Nodes)

local Helper = {}

function Helper.IsValidHex(hex: string)
    local success, result = pcall(Color3.fromHex, hex)
    return success and result
end

--

function Helper.VerifyName(player: Player, name: string)
    if not Utils:VerifyString(name, GuildInfo.MaximumNameLength) then
        return false, "Guild name is too long!"
    end
    if Nodes.TEXT_ISFILTERED:InvokeSelf(player, name) then
        return false, "Filtered"
    end
    return true
end

function Helper.VerifyMotto(player: Player, motto: string)
    if not Utils:VerifyString(motto, GuildInfo.MaximumMottoLength) then
        return false, "Invalid string"
    end
    if Nodes.TEXT_ISFILTERED:InvokeSelf(player, motto) then
        return false, "Filtered"
    end
    return true
end

function Helper.VerifyImage(player: Player?, assetId: string)
    if not Utils:VerifyString(tostring(assetId)) then
        return false, "Invalid string"
    end
    local id = string.gsub(assetId, "rbxassetid://", "")
    local numericId = tonumber(id)
    if not numericId then
        return false, "Invalid ID"
    end
    return true, id
end

function Helper.VerifyColoredImage(player: Player?, isColored: boolean)
    if typeof(isColored) ~= "boolean" then
        return false, "Invalid isColored"
    end
    return true, isColored
end

function Helper.VerifyColorPalette(player: Player, colorPalette: { Primary: string })
    if typeof(colorPalette) ~= "table" then
        return false, "Not table"
    end
    if Utils:GetDictLength(colorPalette) ~= 1 then
        return false, "Excess info"
    end

    local key, value = next(colorPalette)
    if key ~= "Primary" then
        return false, "Invalid key"
    end
    if not Helper.IsValidHex(value) then
        return false, "Invalid hex value"
    end
    return true
end

-- Return verified guild data from client to create guild
function Helper.GetGuildCreationData(player: Player, guildDefaultData: {}, requestedGuildInfo: {})
    local guildData = TableUtil.Copy(guildDefaultData, true)

    for key, value in requestedGuildInfo do
        if not Helper["Verify" .. key] then
            continue
        end

        local success, result = Helper["Verify" .. key](player, value)
        if success then
            guildData[key] = if result ~= nil then result else value
        else
            warn(result)
        end
    end

    return guildData
end

return Helper
