local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
local Nodes = require(ReplicatedStorage.Nodes)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local Types = require(Shared:WaitForChild("Types"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local CONFIG_KEY = "CODES"

local Codes = table.clone(Information.Codes.Codes)

local function getCodeData(code): {}
    for codeName, data in Codes do
        if string.lower(codeName) == string.lower(code) then
            return data
        end
    end
end

Nodes.CLAIM_CODE:HandleRequest(function(player: Player, codeName: string?)
    if not codeName or typeof(codeName) ~= "string" then
        return
    end

    local code = string.lower(Utils:TrimString(codeName))
    local now = DateTime.now().UnixTimestamp

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local isAllowed = playerClass:Debounce("Codes", 1)
    if not isAllowed then
        playerClass:SendWarning(`Please wait before doing that again!`)
        return
    end

    local codeData = getCodeData(code) --ConfigCodes[code] or Information.Codes.Codes[code]
    if not code or not codeData then
        playerClass:SendWarning(`Code does not exist!`)
        return
    end

    if playerClass:Get({ "ClaimedCodes", code }) then
        playerClass:SendWarning(`You already claimed this code!`)
        return
    end

    if codeData.RequiredRole and not Information:HasGroupRole(player, codeData.RequiredRole) then
        playerClass:SendWarning(`You are not allowed to claim this code!`)
        return
    end

    if codeData.MinumumRole and not Information:HasMinimumGroupRole(player, codeData.MinumumRole) then
        playerClass:SendWarning(`You are not allowed to claim this code!`)
        return
    end

    if codeData.LevelRequirement and playerClass:GetPlayerLevel() < codeData.LevelRequirement then
        playerClass:SendWarning(`You need to be Level {codeData.LevelRequirement} to claim this code!`)
        return
    end

    if codeData.ActiveFrom and now < codeData.ActiveFrom then
        playerClass:SendWarning(`This code is not available yet!`)
        return
    end

    if codeData.ActiveUntil and now > codeData.ActiveUntil then
        playerClass:SendWarning(`This code has expired!`)
        return
    end

    playerClass:Set({ "ClaimedCodes", code }, true)
    playerClass:PromptObtainedRewardSlots(codeData.Rewards)

    local source: Types.RewardSource = {
        SourceType = "Code",
        SourceSku = code
    }
    local receivedRewards = Nodes.GRANT_REWARDS:InvokeSelf(player, codeData.Rewards or {}, nil, source)
    return receivedRewards
end)

-- setup config
local config = ConfigProvider.getConfigAsync()
local function setupCodes()
    Codes = table.clone(Information.Codes.Codes)
    local configCodes = config:GetValue(CONFIG_KEY)
    if configCodes then
        Codes = TableUtils.Merge(Codes, configCodes)
    end
end

config.UpdateAvailable:Connect(function()
    config:Refresh()
end)

config:GetValueChangedSignal(CONFIG_KEY):Connect(function(newConfig)
    setupCodes()
end)
setupCodes()
