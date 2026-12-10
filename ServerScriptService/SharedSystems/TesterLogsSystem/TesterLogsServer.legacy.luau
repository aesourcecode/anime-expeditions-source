local RunService = game:GetService("RunService")
local PlayersService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

local Nodes = require(game:GetService("ReplicatedStorage"):WaitForChild("Nodes"))
local LogService = game:GetService("LogService")
local ScriptContext = game:GetService("ScriptContext")

local blockedPatterns = {
    "stack begin",
    "stack end",
    "configservice:",
    "replicatedstorage",
    "scriptcontext"
}

local CachedRoles = {} :: { [Player]: boolean }

local function checkAccess(player: Player): boolean
    if RunService:IsStudio() then
        return false
    end
    if not CachedRoles[player] then
        return false
    end
    return true
end

local function getPlayers()
    local output = {}
    for _, player in PlayersService:GetPlayers() do
        if not checkAccess(player) then
            continue
        end
        table.insert(output, player)
    end
    return output
end

local function isValidMessage(message: string, messageType: Enum.MessageType): boolean
    if messageType == Enum.MessageType.MessageError then
        return false
    end
    if messageType == Enum.MessageType.MessageInfo then
        return false
    end

    local normalized = string.lower(message)
    for _, pattern in ipairs(blockedPatterns) do
        if string.find(normalized, pattern, 1, true) then
            return false
        end
    end

    return true
end

local function onError(message: string, trace: string, script: Script)
    for _, player in getPlayers() do
        local scriptPath = script:GetFullName()
        Nodes.LOG_SCRIPT_ERROR:FireClient(player, message, trace, scriptPath)
    end
end

local function onMessage(message, messageType: Enum.MessageType)
    if not isValidMessage(message, messageType) then
        return
    end

    for _, player in getPlayers() do
        Nodes.LOG_SCRIPT_ERROR:FireClient(player, message, tostring(messageType))
    end
end

local function onPlayerAdded(player: Player)
    CachedRoles[player] = Information:HasMinimumGroupRole(player, "Tester")
end

local function onPlayerRemoved(player: Player)
    CachedRoles[player] = nil
end

game.Players.PlayerAdded:Connect(onPlayerAdded)
game.Players.PlayerRemoving:Connect(onPlayerRemoved)

ScriptContext.Error:Connect(onError)
LogService.MessageOut:Connect(onMessage)
