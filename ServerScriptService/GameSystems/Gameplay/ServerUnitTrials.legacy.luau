local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function onEnterUnitTrial(player: Player, trialUnit: string)
    assert(type(trialUnit) == "string", "Invalid trial ID")
    local trialInfo = Information.UnitTrials:GetTrialInfo(trialUnit)
    local mapData = Information.UnitTrials:GetTrialMapData(trialUnit)
    local playerClass = PlayerClasses[player]

    assert(playerClass, `Player Class not found for {player}`)
    assert(trialInfo, `No trial info for unit {trialUnit}`)
    if trialInfo.Enabled == false then
        playerClass:SendWarning(trialInfo.UnavailableMessage or "This trial is not available yet")
        return
    end
    assert(mapData, `No trial map for unit {trialUnit}`)
    if mapData.Update and mapData.Update > Information.Update and not Information:HasFutureAccess(player) then
        playerClass:SendWarning("This trial is not available yet")
        return
    end
    assert(not playerClass:IsInAFKChamber(), `Player is in afk chamber`)

    for _, requiredUnit in Information.UnitTrials:GetRequiredUnits(trialUnit) do
        if playerClass:HasAsset(requiredUnit) then
            continue
        end
        local unitInfo = Information.Units[requiredUnit] or {}
        playerClass:SendWarning(`Obtain {unitInfo.DisplayName or requiredUnit} before entering this trial`)
        return
    end

    local isAvailable = not Information.UnitTrials:RequiresQuest(trialUnit) or playerClass:HasQuest("Unit", trialUnit)
    assert(isAvailable, `Tried to join trial without quest`)

    Nodes.START_GAME:FireSelf({
        Leader = player,
        Players = { player },
        QueueData = {
            Gamemode = mapData.Gamemode or "Trial",
            MapName = mapData.MapName,
            Difficulty = "Hard",
            HostUserId = player.UserId,
            TrialUnit = trialUnit
        },
        Teleport = true
    })
end
Nodes.ENTER_UNIT_TRIAL:Connect(onEnterUnitTrial)

-- Viewing a trial only acknowledges its discovery marker.
Nodes.MARK_TRIAL_VIEWED:Connect(function(player: Player, trialUnit: unknown)
    if type(trialUnit) ~= "string" or #trialUnit > 128 then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local trialInfo = Information.UnitTrials:GetTrialInfo(trialUnit)
    local mapData = Information.UnitTrials:GetTrialMapData(trialUnit)
    if not trialInfo or trialInfo.Enabled == false or not mapData then
        return
    end
    if mapData.Update == nil or mapData.Update ~= Information.Update then
        return
    end

    local path = { "ViewedTrials", trialUnit }
    if playerClass:Get(path) == mapData.Update then
        return
    end
    playerClass:ReconcileSet(path, mapData.Update)
end)
