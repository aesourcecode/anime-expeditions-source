local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")

local Information = require(ReplicatedStorage.Shared.Information)
local PartyInviteClass = require(script.PartyInviteClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local bindMemberTeam = require(script.MemberTeams)

local ChallengeClass = require(ServerScriptService.SharedSystems.ChallengeSystem.ChallengeClass)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)
local activeParties = {}

local Parameters = {
    InviteDuration = 15,
    InviteCooldown = 20
}

local function IsSpiritCityAct4(queueData): boolean
    return queueData
        and queueData.Gamemode == "Raid"
        and queueData.MapName == "SpiritCity"
        and queueData.ActName == "Act 4"
end

local function PlayerHasCrumblingFragment(player: Player): boolean
    local playerClass = PlayerClasses[player]
    local fragments = playerClass and playerClass:GetAssetAmount("CrumblingFragment") or 0
    return fragments >= 1
end

export type Parameters = PlayerGroupClass.Parameters & {
    IsGameParty: boolean?,
    IsPublic: boolean?,
    AlwaysReplicateAll: boolean?,
    Leader: Player?,
    QueueData: Types.QueueData?
}

local Party = {}
Party.__index = Party

export type Class =
    typeof(setmetatable(
        {} :: {
            IsGameParty: boolean?,
            AlwaysReplicateAll: boolean?,
            FromRiftPortal: boolean?,

            Cooldowns: { [any]: any },
            SessionStats: {}?,
            LeaderChanged: Signal.Signal<Player?>,
            GameStarted: Signal.Signal<>,
            GameStarting: Signal.Signal<>,
            PlayerKicked: Signal.Signal<Player>,
            QueueDataSet: Signal.Signal<Types.QueueData>
        },
        Party
    ))
    & PlayerGroupClass.Class

function Party.new(params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(params or {}, { Type = "Party", Replicates = true })
    local self: Class = setmetatable(PlayerGroupClass.new(params) :: any, Party)
    setmetatable(Party, PlayerGroupClass)

    self.Cooldowns = {}
    self.SessionStats = params.SessionStats or {}
    self.AlwaysReplicateAll = params.AlwaysReplicateAll
    self.LeaderChanged = Signal.new()
    self.PlayerKicked = Signal.new()
    self.QueueDataSet = Signal.new()
    self.GameStarted = Signal.new()
    self.GameStarting = Signal.new()

    for key, value in self do
        if Signal:Is(value) then
            self.Maid:Add(value)
        end
    end

    self.Replica:Set({ "MemberTeams" }, {})
    self:SetLeader(params.Leader)
    self:SetQueueData(params.QueueData)
    self:AddPlayer(params.Leader)
    self:SetPublic(params.IsPublic or false)

    -- If game party, only allow starting if queue data changed
    if params.IsGameParty then
        self:SetStartDisabled(true)
    end
    if params.IsPublic or params.AlwaysReplicateAll then
        self:ReplicateAll()
    end

    -- Client requests
    self.Replica.OnServerEvent:Connect(function(player: Player, requestType: string, ...)
        if not self:HasPlayer(player) then
            return
        end
        assert(typeof(requestType) == "string", `invalid requestType {requestType}`)

        local index = `Request_{requestType}`
        if self[index] then
            self[index](self, player, ...)
        end
    end)

    -- Store player party references in an external table
    activeParties[self] = true

    self.Maid:GiveTask(function()
        activeParties[self] = nil
    end)

    return self
end

function Party.IsTeleportRequired(self: Class): boolean
    return not self:IsGameParty()
end

function Party.CanSkipActProgression(self: Class, queueData: Types.QueueData): boolean
    local gamemode, mapName = queueData.Gamemode, queueData.MapName
    local gamemodeInfo = gamemode and Information.Maps.GamemodeTypes[gamemode]
    if not gamemode or not mapName or not gamemodeInfo or not gamemodeInfo.CanSkipActProgression then
        return false
    end
    return true
end

function Party.StartGame(self: Class): boolean?
    local players = self:GetPlayers()

    local queueData = self:GetQueueData()
    queueData.ExtraData = queueData.ExtraData or {}

    if not self:CanSkipActProgression(queueData) then
        queueData.SkipActProgression = nil
    else
        local mapData = Information.Maps:GetMapData(queueData.Gamemode, queueData.MapName)
        queueData.ActName = mapData.ActProgression[#mapData.ActProgression]
    end

    local canAccess, reason = Party.VerifyAccess(self:GetLeader(), players, queueData)
    if not canAccess then
        self:SendGroupWarning(reason)
        return
    end

    if queueData.Gamemode == "Rift" and queueData.MapName == "StarrkRift" and not self.FromRiftPortal then
        local leader = self:GetLeader()
        local leaderClass = leader and PlayerClasses[leader]
        if leaderClass then
            leaderClass:Debounce("JoinPortalStarrkRift", 1, function()
                self:SendGroupWarning("You can only enter Demonic Rift from the rift portal!")
            end)
        end
        return
    end

    if IsSpiritCityAct4(queueData) then
        local missingNames = {}
        for _, player in players do
            if not PlayerHasCrumblingFragment(player) then
                table.insert(missingNames, player.DisplayName)
            end
        end
        if #missingNames > 0 then
            local verb = if #missingNames == 1 then "needs" else "need"
            self:SendGroupWarning(`{table.concat(missingNames, ", ")} {verb} a CrumblingFragment to enter this act!`)
            return
        end
    end

    local maxPlayers = self:GetMaxPlayers() or 1
    local playerCount = #players
    if playerCount > maxPlayers then
        self:SendGroupWarning(`Your party is too large for this gamemode!`)
        return
    end

    -- Replaced with GameClass start vote prompt local canAccess, rejectedPlayer =
    -- Party.VerifyUnitEquipped(players, queueData) if not canAccess then if
    -- rejectedPlayer == self:GetLeader() then self:SendWarning(rejectedPlayer, "You must
    -- have units equipped before starting a game!", 5)
    -- Nodes.TOGGLE_MENU:FireClient(rejectedPlayer, "UnitInventory", true) else
    -- self:SendGroupWarning(`{rejectedPlayer.DisplayName} doesn't have any units equipped!`)
    -- end return end

    local gameParams = {
        SessionStats = self.SessionStats,
        Leader = self:GetLeader(),
        Players = table.clone(players),
        QueueData = queueData,
        Teleport = self:IsTeleportRequired(),
        FromRiftPortal = self.FromRiftPortal
    }

    self.GameStarting:Fire()
    if self.Destroy then
        self:Destroy()
    end

    task.wait()
    Nodes.START_GAME:FireSelf(gameParams)
    return true
end

-- Returns the Party's current leader.
function Party.GetLeader(self: Class): Player?
    return self.Replica.Data.Leader
end

-- Returns the Party's public status.
function Party.IsPublic(self: Class): boolean
    return self.Replica.Data.IsPublic == true
end

-- Returns the Party's current queue data.
function Party.GetQueueData(self: Class): Types.QueueData?
    return self.Replica.Data.QueueData
end

-- Sets the Party's leader.
function Party.SetLeader(self: Class, player: Player?)
    if player and not self:IsValidPlayer(player) then
        return
    end

    local oldLeader = self:GetLeader()
    if oldLeader ~= player then
        self.Replica:Set({ "Leader" }, player)
        self.LeaderChanged:Fire(player)
    end
end

-- Set the Party's public status.
function Party.SetPublic(self: Class, public: boolean?)
    local currentStatus = self.Replica.Data.IsPublic

    if currentStatus ~= public then
        self.Replica:Set({ "IsPublic" }, public)

        if not self.AlwaysReplicateAll then
            if public then
                self:ReplicateAll()
            else
                self:EndReplicationAll()
            end
        end
    end
end

function Party.SetStartDisabled(self: Class, isDisabled: boolean)
    self.Replica:Set({ "StartDisabled" }, isDisabled)
end

-- Sets the Party's queue data.
function Party.SetQueueData(self: Class, queueData: Types.QueueData)
    local leader = self:GetLeader()
    local gamemode = queueData.Gamemode
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}

    if gamemodeInfo.FirstActEntryOnly then
        local orderedActs = Information.Maps:GetOrderedActs(gamemode, queueData.MapName)
        queueData.ActName = orderedActs[1]
    end

    self.Replica:Set({ "QueueData" }, queueData)
    self:UpdateMaxPlayers()
    self:SetStartDisabled(false)
    self.QueueDataSet:Fire(queueData)

    if IsSpiritCityAct4(queueData) then
        local missingNames = {}
        for _, player in self:GetPlayers() do
            if player ~= leader and not PlayerHasCrumblingFragment(player) then
                table.insert(missingNames, player.DisplayName)
            end
        end
        if #missingNames > 0 then
            local verb = if #missingNames == 1 then "needs" else "need"
            self:SendGroupWarning(`{table.concat(missingNames, ", ")} {verb} a CrumblingFragment to play this act!`)
        end
    end

    return true
end

function Party.AddPlayer(self: Class, player: Player): Maid.Class?
    local playerMaid = PlayerGroupClass.AddPlayer(self, player)
    if playerMaid then
        bindMemberTeam(self, player, playerMaid)
    end
    return playerMaid
end

function Party.RemovePlayer(self: Class, player: Player, isDestroying: boolean?)
    PlayerGroupClass.RemovePlayer(self, player)

    -- Reassign leader when leader is removed Destroy party when no players are left
    local currentLeader = self:GetLeader()
    if player == currentLeader then
        local remainingPlayers = self:GetPlayers()
        if #remainingPlayers > 0 then
            self:SetLeader(remainingPlayers[1])
        elseif not isDestroying then
            self:Destroy()
        end
    end
end

-- Sets the Party's max player limit to the gamemode's limit. Automatically called when
-- QueueData is updated.
function Party.UpdateMaxPlayers(self: Class)
    local queueData = self:GetQueueData()
    local maxPlayers = 4

    if queueData and next(queueData) then
        local gamemode = queueData.Gamemode
        local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode]
        maxPlayers = gamemodeInfo and gamemodeInfo.MaxPlayers or 1

        if gamemode == "Tournament" and queueData.TournamentId then
            local tournament = TournamentClass.Get(queueData.TournamentId)
            if tournament then
                maxPlayers = tournament:GetQueueMaxPlayers()
            end
        elseif gamemode == "Event" and queueData.EventId then
            local eventClass = Nodes.EVENT_GET:InvokeSelf(queueData.EventId)
            local eventInfo = eventClass and eventClass.EventInfo
            local eventMaxPlayers = eventInfo and eventInfo.MaxPlayers

            if eventMaxPlayers then
                maxPlayers = eventMaxPlayers
            end
        end
    end
    self:SetMaxPlayers(maxPlayers)
end

-- Overrides PlayerGroupClass.SetMaxPlayers to prevent party leader from being removed
-- first.
function Party.SetMaxPlayers(self: Class, maxPlayers: number?)
    local maxPlayers = maxPlayers or 1
    self.Replica:Set({ "MaxPlayers" }, maxPlayers)

    -- TODO Trying to let players exceed limit, and instead don't allow leader to start
    -- without kicking

    -- local players = self:GetPlayers() local leader = self:GetLeader() local toRemove =
    -- {}

    -- if #players > maxPlayers then for index = #players, 1, -1 do local player =
    -- players[index] if player == leader then continue end

    --      table.insert(toRemove, player)

    --      if #players - #toRemove <= maxPlayers then
    --          break
    --      end
    --  end

    --  for _, player in toRemove do self:RemovePlayer(player) end end
end

function Party.AddPlayerToParty(self: Class, player: Player): boolean
    if self:HasPlayer(player) then
        return true
    end

    local leader = self:GetLeader()
    local isPartyFull = #self:GetPlayers() >= self:GetMaxPlayers()
    if isPartyFull then
        self:SendWarning(player, `{leader.DisplayName}'s party is full!`)
        return
    end

    -- Check QueueData again in case it changed before player accepted
    local queueData = self:GetQueueData()
    local players = self:GetPlayers()
    local toVerify = TableUtils.Extend(players, { player })
    local canAccess, reason = Party.VerifyAccess(self:GetLeader(), toVerify, queueData)
    if not canAccess then
        self:SendWarning(player, reason)
        return
    end

    if IsSpiritCityAct4(queueData) and not PlayerHasCrumblingFragment(player) then
        self:SendWarning(player, `You need a CrumblingFragment to join this act!`)
        return
    end

    local currentParty = Party.GetParty(player)
    if currentParty then
        currentParty:RemovePlayer(player)
    end

    self:SendSuccess(leader, `{player.DisplayName} has joined your party!`)
    self:SendSuccess(player, `You have joined {leader.DisplayName}'s party!`)
    self:AddPlayer(player)
    return true
end

function Party.InvitePlayer(self: Class, toInvite: Player)
    local leader = self:GetLeader()

    if leader == toInvite then
        return
    end

    if self.Cooldowns[toInvite] then
        local remainTime = Parameters.InviteCooldown - (os.time() - self.Cooldowns[toInvite])
        self:SendWarning(leader, `You must wait {remainTime}s before inviting {toInvite.DisplayName} again!`)
        return
    end

    -- Check party size
    local isPartyFull = #self:GetPlayers() >= self:GetMaxPlayers()
    if isPartyFull then
        self:SendWarning(leader, `Party is full!`)
        return
    end

    -- Check is invited player can access this stage
    local queueData = self:GetQueueData()
    local players = self:GetPlayers()
    local toVerify = TableUtils.Extend(players, { toInvite })
    local canAccess, reason = Party.VerifyAccess(leader, toVerify, queueData)
    if not canAccess then
        self:SendWarning(leader, reason)
        return
    end

    if IsSpiritCityAct4(queueData) and not PlayerHasCrumblingFragment(toInvite) then
        self:SendWarning(leader, `{toInvite.DisplayName} needs a CrumblingFragment to join this act!`)
        return
    end

    local prompt = PartyInviteClass.new(toInvite, {
        PartyData = self.Replica.Data,
        Duration = Parameters.InviteDuration
    })

    prompt.Responded:Connect(function(accepted: boolean)
        if not accepted then
            return
        end
        if leader then
            Nodes.END_MATCHMAKING:FireSelf(leader)
        end
        self:AddPlayerToParty(toInvite)
    end)

    self:SendSuccess(leader, `Invite sent to {toInvite.DisplayName}!`)
    self.Maid["Invite" .. toInvite.UserId] = prompt
    self.Cooldowns[toInvite] = os.time()

    self.Maid:GiveTask(task.delay(Parameters.InviteCooldown, function()
        self.Cooldowns[toInvite] = nil
    end))
end

--[[
    Requests
]]
function Party.Request_JoinParty(self: Class, requester: Player)
    local isInParty = Party.GetParty(requester)
    if isInParty then
        return
    end
    if not self:IsPublic() then
        return
    end
    self:AddPlayerToParty(requester)
end

function Party.Request_SetPublic(self: Class, requester: Player)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    local oldValue = self.Replica.Data.IsPublic
    self:SetPublic(not oldValue)
end

function Party.Request_RemovePlayer(self: Class, requester: Player, toRemove: number)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    toRemove = Players:GetPlayerByUserId(toRemove)

    if not self:HasPlayer(toRemove) then
        return
    end

    self.PlayerKicked:Fire(toRemove)
    self:RemovePlayer(toRemove)
    self:SendWarning(toRemove, `You have been removed from {requester.DisplayName}'s party!`)
    self:SendSuccess(requester, `Removed {toRemove.DisplayName} from the party!`)
end

function Party.Request_InvitePlayer(self: Class, requester: Player, toInvite: number)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    toInvite = Players:GetPlayerByUserId(toInvite)

    self:InvitePlayer(toInvite)
end

function Party.ValidateQueueData(queueData: Types.QueueData): boolean
    local gamemode = queueData.Gamemode
    local actName = queueData.ActName
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}

    if gamemode == "Sandbox" and queueData.MapName == "CthulhuEvent" then
        return false
    end
    -- Server-only starts (e.g. HalloweenDoors → PartyClass.new + StartGame).
    if gamemodeInfo.IgnoreClientQueueData then
        return false
    end
    if gamemodeInfo.MapLocked or gamemode == "Sandbox" then
        return true
    end

    if actName == "Infinite" and gamemode ~= "Infinite" then
        return false
    end

    local mapData = Information.Maps:GetMapData(queueData.Gamemode, queueData.MapName, true) or {}
    return next(mapData) ~= nil
end

function Party.Request_StartGame(self: Class, requester: Player)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    local queueData = self:GetQueueData()
    if not Party.ValidateQueueData(queueData) then
        self:SendGroupWarning(`Invaid queue data!`)
        return false
    end

    self:StartGame()
end

-- this is not being fired?
function Party.Request_SetQueueData(self: Class, requester: Player, queueData: Types.QueueData)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end
    if type(queueData) ~= "table" then
        return
    end

    if not Party.ValidateQueueData(queueData) then
        self:SendGroupWarning(`Invaid queue data!`)
        return false
    end

    return self:SetQueueData(queueData)
end

function Party.Request_SetLeader(self: Class, requester: Player, newLeader: number)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    newLeader = Players:GetPlayerByUserId(newLeader)

    if requester == newLeader then
        return
    end
    if not self:HasPlayer(newLeader) then
        return
    end

    self:SetLeader(newLeader)
end

function Party.Request_Leave(self: Class, requester: Player)
    if not self:HasPlayer(requester) then
        return
    end

    self:RemovePlayer(requester)
end

function Party.Request_Disband(self: Class, requester: Player)
    local currentLeader = self:GetLeader()
    if not requester or not currentLeader then
        return
    end
    if requester ~= currentLeader then
        return
    end

    self:Destroy()
end

-- External
function Party.CanAccessTournament(players: { Player }, queueData: Types.QueueData): (boolean, string)
    local tournamentId = queueData.TournamentId
    if not tournamentId then
        return false
    end

    local tournament = TournamentClass.Get(tournamentId)
    if not tournament or not tournament:ConfirmPartyIsTeam(players) then
        return false, `Finalized team required to start the game!`
    end
    if tournament.Parameters:IsSeasonEnded() then
        return false, `Season has ended!`
    end
    if tournament.VerifyAccess then
        local success, reason = tournament:VerifyAccess(players, queueData)
        if not success then
            return false, reason
        end
    end

    return true
end

function Party.CanAccessChallenge(players: { Player }, queueData: Types.QueueData): (boolean, string)
    local challenge = ChallengeClass.Get()
    local challengeType = queueData.ChallengeType
    local challengeIndex = queueData.ChallengeIndex

    for _, player in players do
        local canAttempt = challenge:CanAttempt(player, challengeType, challengeIndex, nil, true)
        if not canAttempt then
            return false, `{player.DisplayName} can't attempt this challenge right now!`
        end
    end
    return true
end

function Party.CanAccessEvent(players: { Player }, queueData: Types.QueueData, eventId: string?): (boolean, string)
    local eventId = eventId or queueData.EventId
    if not eventId then
        return false, `Event is unavailable!`
    end

    local eventClass = Nodes.EVENT_GET:InvokeSelf(eventId)
    if not eventClass then
        return false, `Event is unavailable!`
    end
    if not eventClass:GetActive() then
        return false, `This event has ended!`
    end

    if eventClass.CanAccessEvent then
        local canAccess, reason = eventClass:CanAccessEvent(players, queueData)
        if not canAccess then
            return false, reason
        end
    end
    return true
end

function Party.VerifyUnitEquipped(players: { Player }, queueData: Types.QueueData?)
    for _, player in players do
        local playerClass = PlayerClasses[player]
        local hotbarData = playerClass:GetHotbarData()

        if not next(hotbarData) then
            return false, player
        end
    end
    return true
end

function Party.VerifyAccess(leader: Player, players: { Player }, queueData: Types.QueueData)
    if not queueData or not next(queueData) then
        return true
    end
    if
        queueData.Gamemode == "Sandbox"
        and not Information.Maps:GetSandboxSelection(queueData.MapName, queueData.ActName)
    then
        return false, "This map or act is not available in Sandbox."
    end

    local gamemodeTypes = Information.Maps.GamemodeTypes
    local gamemode = queueData.Gamemode
    local gamemodeInfo = gamemodeTypes[gamemode]

    if not gamemodeTypes[gamemode] then
        warn(`Information not found for gamemode: {gamemode}`)
        return false, `Invalid gamemode {gamemode}!`
    end

    if gamemodeInfo.VerifyAccess then
        local leaderClass = PlayerClasses[leader]
        local allowed, reason = gamemodeInfo.VerifyAccess(queueData, leaderClass and leaderClass.Replica.Data)
        if not allowed then
            return false, reason
        end
    end

    -- Cthulhu's gate is authoritative even when a client omits EventId.
    if gamemode == "CthulhuEvent" then
        local eventInfo = Information.Events.CthulhuEvent
        if not eventInfo or not eventInfo:IsPlayWindowOpen(os.time()) then
            return false, "The Ancient One rises again next hour."
        end
    end

    -- forcibly check if the event is active
    if Information.Events[gamemode] then
        local canAccess, reason = Party.CanAccessEvent(players, queueData, gamemode)
        if not canAccess then
            return false, reason
        end
    end

    local mapName = queueData.MapName
    local actName = queueData.ActName
    local difficulty = queueData.Difficulty
    local extraData = queueData.ExtraData
    local mapInfo = Information.Maps:GetMapData(gamemode, mapName)
    local actInfo = Information.Maps:GetActData(gamemode, mapName, actName)

    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return false, `Invalid player {player.DisplayName}!`
        end

        if gamemode == "CthulhuEvent" and Information.Events.CthulhuEvent:HasWonWindow(playerClass.Replica.Data) then
            return false, `{player.DisplayName} already defeated the Ancient One this hour.`
        end

        if gamemodeInfo.RequiresMapProgression then
            if not playerClass:HasMapUnlocked(gamemode, mapName) then
                return false, `{player.DisplayName} hasn't unlocked this map yet!`
            end
        end
        if gamemodeInfo.RequiresActProgression then
            if not playerClass:HasActUnlocked(gamemode, mapName, actName, difficulty) then
                return false, `{player.DisplayName} hasn't unlocked this act yet!`
            end

            -- Require passed act to have progression index
            local actData = Information.Maps:GetActData(gamemode, mapName, actName)
            local progressionIndex = actData and actData.ProgressionIndex
            if not progressionIndex then
                return false, `Invalid act!`
            end
        end
        if gamemodeInfo.RequiredLevel then
            local playerLevel = playerClass:GetPlayerLevel()
            if playerLevel < gamemodeInfo.RequiredLevel then
                return false, `{player.DisplayName} must be level {gamemodeInfo.RequiredLevel}+!`
            end
        end

        for _, info in { gamemodeInfo, mapInfo, actInfo, queueData } do
            if info and info.RequiredAssets then
                local hasRequirements = playerClass:HasRecipe({ Requirements = info.RequiredAssets })
                if not hasRequirements then
                    return false, `{player.DisplayName} doesn't have the required items!`
                end
            end
        end

        if gamemode == "Challenge" and player == leader then
            local canAccess, reason = Party.CanAccessChallenge({ player }, queueData)
            if not canAccess then
                return false, reason
            end
        end
    end

    if gamemode == "Tournament" then
        local canAccess, reason = Party.CanAccessTournament(players, queueData)
        if not canAccess then
            return false, reason
        end
    end

    if gamemode == "EclipseEvent" then
        local canAccess, reason = Party.CanAccessEvent(players, queueData, "EclipseEvent")
        if not canAccess then
            return false, reason
        end
    end

    if gamemode == "InfernalCult" then
        local canAccess, reason = Party.CanAccessEvent(players, queueData, "ShoQuestlineEvent")
        if not canAccess then
            return false, reason
        end
    end

    if queueData.EventId then
        local canAccess, reason = Party.CanAccessEvent(players, queueData)
        if not canAccess then
            return false, reason
        end

        -- Check if event has VerifyPartyCanMatchmake, if true then allow
        local eventInfo = Information.Events[queueData.EventId]
        if eventInfo and eventInfo.VerifyPartyCanMatchmake then
            local ok, reason = eventInfo.VerifyPartyCanMatchmake(players)
            if not ok then
                return false, reason
            end
        end
    end
    return true
end

function Party.GetParty(player: Player): Class?
    for party: Class in activeParties do
        if party:HasPlayer(player) then
            return party
        end
    end
end

function Party.GetAll(): { Class }
    return activeParties
end

return Party
