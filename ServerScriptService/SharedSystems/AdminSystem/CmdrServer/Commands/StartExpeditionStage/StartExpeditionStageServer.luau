local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

local Maps = Information.Maps
local Runs = Information.Expeditions.Runs

local function defaultPortalName(): string?
    local names = {}
    for _, name in Information:GetCommandAssetList("Portal") do
        if name ~= "All" and name ~= "AllHidden" then
            table.insert(names, name)
        end
    end
    table.sort(names)
    return names[1]
end

return function(context, players, stageType: string, mapName: string?, portalName: string?, stageIndex: number?)
    local host = players[1]
    local expeditionStage = stageIndex or 1
    local queueData
    local detail

    if stageType == "Portal" then
        local assetName = portalName or defaultPortalName()
        if not assetName then
            return "No portal assets available"
        end

        local portalData = Nodes.PORTAL_CREATE:InvokeSelf(assetName)
        if not portalData then
            return `Failed to create portal data for {assetName}`
        end

        if mapName then
            local possibleMaps = Information.Portals.List[assetName].PossibleMaps
            local mapIndex = table.find(possibleMaps, mapName)
            if not mapIndex then
                return `{mapName} is not a PossibleMap for {assetName}`
            end
            portalData.MapIndex = mapIndex
        end

        queueData = Information.Portals:GetQueueData(nil, portalData, host.UserId)
        if not queueData then
            return `Failed to build queue data for {assetName}`
        end
        detail = `{assetName}/{queueData.MapName}`
    else
        local stage = Runs:BuildStage(stageType, expeditionStage, Random.new())
        if not stage or not stage.MapName then
            return `Failed to build {stageType} stage (no maps?)`
        end
        if mapName then
            stage.MapName = mapName
            local acts = Maps:GetOrderedActs(stage.Gamemode, mapName) or {}
            if #acts > 0 then
                local actIndex = math.clamp(math.ceil(expeditionStage / Runs:GetRowCount() * #acts), 1, #acts)
                stage.ActName = acts[actIndex]
            end
        end
        queueData = table.clone(stage)
        detail = `{stage.MapName}/{stage.ActName or "?"}/{stage.Difficulty or "?"}`
    end

    queueData.ExpeditionStage = expeditionStage
    queueData.ExpeditionHostUserId = host.UserId
    queueData.HostUserId = host.UserId

    Nodes.START_GAME:FireSelf({
        AdminStart = true,
        Players = players,
        QueueData = queueData
    })

    return `Started expedition {stageType} stage {expeditionStage} ({detail}) for {host.Name}`
end
