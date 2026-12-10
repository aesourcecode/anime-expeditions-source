local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage.Colors)
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Types = require(FusionPackage.Types)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PartyView = require(FusionPackage.Components.Menu.PartyView),
    YieldScreenTransition = require(FusionPackage.Components.HUD.ScreenTransition.Yield)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:GetState("PartyView", false)
local viewingQueueData = scope:GetState("ViewingQueueData", {})
local localQueueData = scope:GetState("LocalPartyQueueData")
local viewingPage = scope:Value()

local isInParty = scope:IsValid(Dependencies.PartyData, "table")
local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
local _isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")
local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")

Nodes.REGISTER_MENU:InvokeSelf("Play", isEnabled, function(enabled: boolean)
    scope:YieldScreenTransition({
        Gradient = Colors.Gradients.Play
    })
end)

scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            scope:PartyView({
                QueueData = viewingQueueData,
                Page = viewingPage
            })
            table.insert(scope, function()
                viewingQueueData:set({})
                viewingPage:set(nil)
            end)
        end
    end))
    :onChange(function() end)

scope:Observer(isInParty):onChange(function()
    local isInParty = peek(isInParty)
    local isInGame = peek(Shared.IsInGame)

    if isInParty and not isInGame then
        Nodes.TOGGLE_MENU:FireSelf("Play", true)
    elseif not isInParty and isInGame then
        Nodes.TOGGLE_MENU:FireSelf("Play", false)
    end
end)

scope:BindAction("StartMatchmaking", function(queueData)
    if peek(isMatchmaking) then
        Nodes.REQUEST_LEAVE_MATCHMAKING:Request()
    else
        local success = Nodes.REQUEST_ENTER_MATCHMAKING:Request(queueData)
        if success then
            localQueueData:set(queueData)
        end
    end
end)

scope:BindAction("CancelMatchmaking", function()
    Nodes.REQUEST_LEAVE_MATCHMAKING:Request()
end)

scope:Observer(isMatchmaking):onChange(function()
    if not peek(isMatchmaking) then
        task.delay(3.5, function()
            local oldValue = peek(localQueueData)

            if oldValue == peek(localQueueData) then
                localQueueData:set(nil)
            end
        end)
    end
end)

scope:BindAction("PartyInvitePlayer", function(player: Player, queueData: Types.QueueData?)
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()

    -- If not in party yet, create party, then invite player
    if not partyDataReplica then
        local requestSignal = Nodes.PARTY_CREATE:Request(queueData or peek(localQueueData) or {})
        requestSignal:Timeout(5)
        requestSignal:Once(function()
            partyDataReplica = Nodes.PARTY_WAIT_FOR_CURRENT_REPLICA:InvokeSelf()
            partyDataReplica:FireServer("InvitePlayer", player)
        end)
    else
        partyDataReplica:FireServer("InvitePlayer", player)
    end
end)
scope:BindAction("PartyRemovePlayer", function(player: Player)
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if partyDataReplica then
        partyDataReplica:FireServer("RemovePlayer", player)
    end
end)
scope:BindAction("PartySetQueueData", function(queueData: Types.QueueData)
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if partyDataReplica then
        partyDataReplica:FireServer("SetQueueData", queueData)
    else
        localQueueData:set(queueData)
    end
end)
scope:BindAction("PartyStartGame", function(queueData: Types.QueueData)
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if not partyDataReplica then
        local requestSignal = Nodes.PARTY_CREATE:Request(queueData)
        requestSignal:Timeout(5)
        requestSignal:Once(function()
            partyDataReplica = Nodes.PARTY_WAIT_FOR_CURRENT_REPLICA:InvokeSelf()
            partyDataReplica:FireServer("StartGame")
        end)
    else
        partyDataReplica:FireServer("StartGame")
    end
end)
scope:BindAction("PartySetPublic", function(queueData: Types.QueueData)
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if not partyDataReplica then
        local requestSignal = Nodes.PARTY_CREATE:Request(queueData)
        requestSignal:Timeout(5)
        requestSignal:Once(function()
            partyDataReplica = Nodes.PARTY_WAIT_FOR_CURRENT_REPLICA:InvokeSelf()
            partyDataReplica:FireServer("SetPublic")
        end)
    else
        partyDataReplica:FireServer("SetPublic")
    end
end)

scope:BindAction("PartyDisband", function()
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if partyDataReplica then
        partyDataReplica:FireServer("Disband")
    end
end)
scope:BindAction("PartyLeave", function()
    local partyDataReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()
    if partyDataReplica then
        partyDataReplica:FireServer("Leave")
    end
end)
scope:BindAction("PartyJoinParty", function(leader: Player)
    Nodes.PARTY_JOIN_BY_LEADER:FireServer(leader)
end)

scope:BindAction("ViewTournament", function(tournamentId: string?)
    if peek(Shared.IsInGame) and not peek(isInParty) then
        return
    end

    viewingQueueData:set({
        Gamemode = "Tournament",
        Tournament = tournamentId
    })
    Nodes.TOGGLE_MENU:FireSelf("Play", true)
end)

-- Returns whether the local player is high enough level for the specified gamemode
local function hasSufficientLevel(gamemode: string): (boolean, number)
    local gamemodeInfo = Information.Gamemodes[gamemode] or {}
    local requiredLevel = gamemodeInfo.RequiredLevel or 0
    local playerLevel = peek(playerLevel) or 0
    return playerLevel >= requiredLevel, requiredLevel
end

scope:BindAction(
    "ViewGamemode",
    function(gamemode: string?, mapName: string?, actName: string?, difficulty: string?, page: string?)
        if peek(Shared.IsInGame) and not peek(isInParty) then
            return
        end

        -- Level Requirement
        local isAllowed, requiredLevel = hasSufficientLevel(gamemode)
        if not isAllowed then
            Nodes.CLIENT_WARN:FireSelf(`You must be level {requiredLevel}+ to access this gamemode!`)
            return
        end

        -- Portal
        if gamemode == "Portal" then
            Actions.ItemInventory_ViewParameters({
                Category = "Portal"
            })
            return
        end

        -- Event Gamemode
        local Events = Dependencies.Information.Events
        local gamemodeInfo = Information.Gamemodes[gamemode] or {}
        local eventId = gamemodeInfo.EventId or gamemode
        if Events[eventId] and not Events[eventId].HideFromMenu then
            Actions.ViewEventGamemode(eventId)
            return
        end

        -- Eclipse Gamemode
        if gamemode == "EclipseEvent" then
            local eventInfoStates = peek(Shared.Events) or {}
            local eventInfo = peek(eventInfoStates.EclipseEvent)
            if not eventInfo then
                return
            end

            local playerData = peek(Dependencies.PlayerData)
            local isTagVisible = eventInfo:IsMapTagVisible(playerData)
            if not isTagVisible then
                return
            end

            local taggedMapName = eventInfo:GetTaggedMap()
            if not taggedMapName then
                return
            end

            mapName = taggedMapName
        end

        -- Infernal Cult Gamemode
        if gamemode == "InfernalCult" then
            local eventInfoStates = peek(Shared.Events) or {}
            local eventInfo = peek(eventInfoStates.ShoQuestlineEvent)
            if not eventInfo then
                return
            end

            local playerData = peek(Dependencies.PlayerData)
            local isTagVisible = eventInfo:IsMapTagVisible(playerData)
            if not isTagVisible then
                return
            end

            local taggedMapName = eventInfo:GetTaggedMap()
            if not taggedMapName then
                return
            end

            mapName = taggedMapName
        end

        viewingQueueData:set({
            Gamemode = gamemode,
            MapName = mapName,
            ActName = actName,
            Difficulty = difficulty
        })
        viewingPage:set(page)
        Nodes.TOGGLE_MENU:FireSelf("Play", true)
        return true
    end
)

scope:BindAction(
    "Navigation_EnterGamemode",
    function(gamemode: string?, mapName: string?, actName: string?, difficulty: string?)
        local playerData = peek(Dependencies.PlayerData)
        local completedMaps = playerData.CompletedMaps
        local closestActName =
            Information.Maps:GetClosestAllowedActName(completedMaps, gamemode, mapName, actName, difficulty)
        Actions.ViewGamemode(gamemode, mapName, closestActName, difficulty)
    end
)

Nodes.CLIENT_PARTY_REPLICA_CLEARED:Connect(function()
    if peek(Shared.IsInGame) then
        Nodes.TOGGLE_MENU:FireSelf("Play", false)
    end
end)
