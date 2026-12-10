local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EmoteRuntime = require(ReplicatedStorage.Shared.EmoteRuntime)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local EmoteClass = require(ServerScriptService.SharedSystems.EmoteSystem.EmoteClass)

local ConcertSession = require(ServerScriptService.SharedSystems.EmoteSystem.ConcertSession)

local performances = Instance.new("Folder")
performances.Name = "ConcertPerformances"
performances.Parent = workspace
local concertSync = Instance.new("RemoteEvent")
concertSync.Name = "ConcertSync"
concertSync.Parent = ReplicatedStorage

local playingEmote: { [Player]: boolean } = {}
local activeSessions = {}
local requestStop

-- Inventory
local function addEmote(player: Player, emoteName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddEmote(emoteName, amount)
end

local function removeEmote(player: Player, emoteName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveEmote(emoteName, amount)
end

local function equipEmote(player: Player, emoteName: string, emoteSlot: number)
    local playerClass = PlayerClasses[player]
    return playerClass:EquipEmote(emoteName, emoteSlot)
end

local function unequipEmoteFromSlotIndex(player: Player, emoteSlot: number)
    local playerClass = PlayerClasses[player]
    return playerClass:UnequipEmoteFromSlotIndex(emoteSlot)
end

local function unequipEmoteFromEmoteId(player: Player, emoteId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:UnequipEmoteFromEmoteID(emoteId)
end

-- Play emote
local function requestPlay(player: Player, emoteName: string)
    local existingSession = activeSessions[player]
    if existingSession and existingSession:GetState() == "Playing" then
        return
    end
    if type(emoteName) ~= "string" then
        return
    end
    if Nodes.IS_PLAYER_ON_MOUNT:InvokeSelf(player) then
        return
    end

    local playerClass: PlayerClasses.Class = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("RequestPlayEmote", 0.5) then
        playerClass:SendWarning(`Please wait before trying again!`)
        return
    end

    local emoteModule = AssetLoader:GetAsset(emoteName)
    local emote = emoteModule and EmoteRuntime.GetDefinition(emoteName, emoteModule)
    if not emote then
        return
    end
    local emoteData = emote.Information

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local ownerStats = playerClass:Get({ "Stats" })

    if emoteData.Grounded then
        if not humanoid then
            return
        end
        if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
            return
        end
    end

    if not humanoid or humanoid.Health <= 0 then
        return
    end
    if humanoid.MoveDirection.Magnitude > 0 then
        return
    end

    -- Validate the replacement before cancelling the current invitation or solo emote.
    if existingSession or playingEmote[player] then
        requestStop(player)
    end

    if not emoteData.MultiplePlayersRequired then
        Nodes.PLAY_EMOTE:FireAllClients(player.UserId, emoteName, nil, nil, nil, nil, { OwnerStats = ownerStats })
        playingEmote[player] = true
        return
    end

    local required = emoteData.MultiplePlayersRequired
    local sessionClass = if emoteData.GhostCompanions then ConcertSession else EmoteClass
    local session = sessionClass.new(emoteName, player, required, { OwnerStats = ownerStats })

    if session:GetState() ~= "Waiting" then
        return
    end
    activeSessions[player] = session
    session.OnParticipantRemoved = function(participant)
        if activeSessions[participant] == session then
            activeSessions[participant] = nil
        end
    end
    session.Maid:GiveTask(function()
        if activeSessions[player] == session then
            activeSessions[player] = nil
        end
    end)

    local waitIndex = emoteData.WaitIndex
    if waitIndex and not emoteData.StartAfterWait then
        Nodes.PLAY_EMOTE:FireAllClients(player.UserId, emoteName, waitIndex, nil, nil, nil, { OwnerStats = ownerStats })
    end

    session:BeginWaitWindow()
    session:BroadcastPrompts()
end

local function requestPlayFromIndex(player: Player, slotIndex: number)
    assert(Utils:VerifyNumber(slotIndex, 1, 4, true), `Invalid slotIndex {slotIndex}`)

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local emoteName = playerClass:Get({ "EquippedEmotes", tostring(slotIndex) })
    return requestPlay(player, emoteName)
end

local function isPlayerEmoting(player: Player)
    local session = activeSessions[player]
    return playingEmote[player] == true
        or (session ~= nil and (session:GetState() == "Waiting" or session:GetState() == "Playing"))
end

-- Requests
requestStop = function(player: Player)
    local session = activeSessions[player]

    playingEmote[player] = nil

    if not session then
        Nodes.EMOTE_FORCE_STOP:FireAllClients(player.UserId)
        return true
    end

    if session:GetState() == "Finished" or session:GetState() == "Cancelled" then
        return true
    end

    if session.Owner == player and not session.EmoteData.Information.IndividualExit then
        local participants = {}
        for userId in session.Replica.Data.Participants do
            table.insert(participants, userId)
        end
        session:Stop("Stopped")

        for _, userId in ipairs(participants) do
            local participant = Players:GetPlayerByUserId(userId)
            if not participant then
                continue
            end
            if activeSessions[participant] == session then
                activeSessions[participant] = nil
            end
        end
    else
        session:RemoveParticipant(player)
        if activeSessions[player] == session then
            activeSessions[player] = nil
        end
    end

    return true
end

local function requestJointEmote(player: Player, emoteOwnerUserId: number)
    if
        type(emoteOwnerUserId) ~= "number"
        or emoteOwnerUserId ~= emoteOwnerUserId
        or math.abs(emoteOwnerUserId) == math.huge
        or emoteOwnerUserId % 1 ~= 0
    then
        return
    end
    local owner = Players:GetPlayerByUserId(emoteOwnerUserId)
    local session = owner and activeSessions[owner]
    if not session or not session:CanJoin(player) then
        return
    end
    local existingSession = activeSessions[player]
    if existingSession and existingSession:GetState() == "Playing" then
        return
    end
    if existingSession or playingEmote[player] then
        requestStop(player)
    end
    if not session:AddParticipant(player) then
        return
    end
    activeSessions[player] = session
    session.Maid:GiveTask(function()
        if activeSessions[player] == session then
            activeSessions[player] = nil
        end
    end)
end

-- A newly connected observer receives existing player performances as well as replicated
-- ghosts.
local lastConcertSync = {}
concertSync.OnServerEvent:Connect(function(player)
    local now = os.clock()
    if lastConcertSync[player] and now - lastConcertSync[player] < 2 then
        return
    end
    lastConcertSync[player] = now
    local visited = {}
    for _, session in activeSessions do
        if session.EmoteData.Information.GhostCompanions and not visited[session] then
            visited[session] = true
            session:Replay(player)
        end
    end
end)
Players.PlayerRemoving:Connect(function(player)
    lastConcertSync[player] = nil
    requestStop(player)
end)

Nodes.EMOTE_ADD:IgnoreClient()
Nodes.EMOTE_ADD:Connect(addEmote)

Nodes.EMOTE_REMOVE:IgnoreClient()
Nodes.EMOTE_REMOVE:Connect(removeEmote)

Nodes.EMOTE_EQUIP:Connect(equipEmote)
Nodes.EMOTE_UNEQUIP:Connect(unequipEmoteFromEmoteId)
Nodes.EMOTE_UNEQUIP_FROM_SLOT_INDEX:Connect(unequipEmoteFromSlotIndex)

Nodes.EMOTE_STOP:HandleRequest(requestStop)
Nodes.EMOTE_PLAY:Connect(requestPlay)
Nodes.EMOTE_PLAY_FROM_INDEX:Connect(requestPlayFromIndex)

Nodes.EMOTE_JOIN:Connect(requestJointEmote)
Nodes.IS_PLAYER_EMOTING:Connect(isPlayerEmoting)
