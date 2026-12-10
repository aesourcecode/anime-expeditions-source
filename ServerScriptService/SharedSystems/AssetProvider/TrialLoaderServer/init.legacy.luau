local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
Information:WaitForSync()

local untrusted, trusted = {}, {}

local function loadMap(mapModule: ModuleScript)
    local trialUnit = mapModule.Name
    local assetInfo = Information:GetAsset(trialUnit)

    local success, result = pcall(require, mapModule)
    if not success then
        warn(result)
        return
    end

    trusted[trialUnit] = result

    if not assetInfo and not result.Update then
        warn(`Trial {trialUnit} missing update value!`)
        return
    end

    local update = result.Update or assetInfo.Update or 0
    local isTrustedOnly = update <= Information.Update
    if isTrustedOnly then
        untrusted[trialUnit] = result
    end

    Information.Maps:LoadMap("Trial", trialUnit, result)
end

local function sendMapInfo(trialUnit: string, mapData: any, isTrustedOnly: boolean)
    if isTrustedOnly then
        for player, playerClass in PlayerClasses do
            if Information:HasFutureAccess(player) then
                Nodes.LOAD_MAP:FireClient(player, "Trial", trialUnit, mapData)
            end
        end
    else
        Nodes.LOAD_MAP:FireAllClients("Trial", trialUnit, mapData)
    end
end

local function sendAllMaps(player: Player)
    local mapList = if Information:HasFutureAccess(player) then trusted else untrusted
    Nodes.LOAD_MAPS:FireClient(player, "Trial", mapList)
end

for _, mapModule: ModuleScript in script:GetChildren() do
    loadMap(mapModule)
end

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(sendAllMaps)
