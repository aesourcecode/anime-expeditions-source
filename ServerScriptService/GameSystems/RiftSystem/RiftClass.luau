local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)
local Types = require(ReplicatedStorage.Shared.Types)

local PartyClass = require(ServerStorage.Modules.PartyClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local RiftClears = require(script.Parent.RiftClears)

local replicaToken = ReplicaService.Token("RiftPortal")

local RiftClass = {}
RiftClass.__index = RiftClass

export type StartInfo = {
    StartDuration: number,
    FullPartyStartDuration: number,
    FullPartyCount: number
}

export type Parameters = {
    RiftName: string?,
    QueueData: Types.QueueData,
    SpawnCFrame: CFrame,
    AppearOnSpawn: boolean?,
    ArrivalStartedAt: number?,
    ArrivalDuration: number?,
    MaxPlayers: number?,
    GameClass: any?,

    StartDuration: number?,
    FullPartyStartDuration: number?,
    FullPartyCount: number?,

    ActionText: string?,
    ObjectText: string?,
    OnEnter: ((rift: Class, player: Player) -> ())?,
    Owner: Player?,
    -- Information.TutorialHUD.Reveal key. Players whose tutorial hasn't reached it can't
    -- see or enter the rift.
    TutorialReveal: string?
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Maid: Maid.Class,
        PartyClass: PartyClass.Class?,
        StartInfo: StartInfo?,
        OnDestroyed: (() -> ())?,
        Owner: Player?
    },
    RiftClass
))

local PocketRiftsByOwner: { [Player]: Class } = {}

function RiftClass.new(params: Parameters): Class?
    assert(params and params.SpawnCFrame, "RiftClass.new: params.SpawnCFrame is required")
    assert(params and params.RiftName, "RiftClass.new: params.RiftName is required")

    local owner = params.Owner
    if owner and PocketRiftsByOwner[owner] then
        return nil
    end
    if owner then
        PocketRiftsByOwner[owner] = true :: any
    end

    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                RiftName = params.RiftName,
                QueueData = params.QueueData,
                SpawnCFrame = params.SpawnCFrame,
                CFrame = params.SpawnCFrame,
                MaxPlayers = params.MaxPlayers,
                ActionText = params.ActionText,
                ObjectText = params.ObjectText,
                IsActive = false,
                ArrivalStartedAt = params.ArrivalStartedAt,
                ArrivalDuration = params.ArrivalDuration,
                Players = {},
                OwnerUserId = params.Owner and params.Owner.UserId or nil,
                TutorialReveal = params.TutorialReveal
            }
        }),

        PlayerGroup = PlayerGroupClass.new(),
        GameClass = params.GameClass,
        OnEnter = params.OnEnter,
        Owner = params.Owner,
        -- optional start timer
        PartyClass = nil,
        StartInfo = if params.StartDuration
            then {
                StartDuration = params.StartDuration,
                FullPartyStartDuration = params.FullPartyStartDuration or 10,
                FullPartyCount = params.FullPartyCount or 4
            }
            else nil,

        Maid = Maid.new()
    }, RiftClass)

    if params.MaxPlayers then
        self.PlayerGroup:SetMaxPlayers(params.MaxPlayers)
    end

    if params.AppearOnSpawn then
        self:SetActive(true)
    end

    self.Maid:GiveTask(self.PlayerGroup)

    if params.Owner then
        local owner = params.Owner
        PocketRiftsByOwner[owner] = self
        self.Maid:GiveTask(Players.PlayerRemoving:Connect(function(leavingPlayer: Player)
            if leavingPlayer ~= owner then
                return
            end
            print(`{leavingPlayer.Name} left, pocket rift closed`)
            if self.Destroy then
                self:Destroy()
            end
        end))
    end

    -- Handle requests
    self.Maid:Add(self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end))

    self.Replica:Replicate()

    return self
end

function RiftClass.HasOpenPocketRift(player: Player): boolean
    return PocketRiftsByOwner[player] ~= nil
end

-- Server side of the client's TutorialHUD check: no key, no saved tutorial or a finished
-- tutorial reveals the rift.
function RiftClass.IsRevealedFor(revealKey: string?, player: Player): boolean
    local requiredStep = revealKey and TutorialHUD.Reveal[revealKey]
    if not requiredStep then
        return true
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    local tutorial = playerClass:Get({ "Tutorial" })
    return tutorial == nil or Information:IsTutorialStepUnlocked(tutorial, requiredStep)
end

function RiftClass.GetSpawnCFrame(self: Class): CFrame
    return self.Replica.Data.SpawnCFrame
end

function RiftClass.IsActive(self: Class): boolean
    return self.Replica.Data.IsActive == true
end

function RiftClass.SetActive(self: Class, setActive: boolean)
    self.Replica:Set({ "IsActive" }, setActive)
end

function RiftClass.HasPlayer(self: Class, player: Player): boolean
    return self.PlayerGroup:HasPlayer(player)
end

function RiftClass.GetPlayers(self: Class): { Player }
    return self.PlayerGroup:GetPlayers()
end

function RiftClass.AddPlayer(self: Class, player: Player)
    if not self:CanAddPlayer(player) then
        return
    end

    local result = self.PlayerGroup:AddPlayer(player)
    self.Replica:Set({ "Players" }, table.clone(self:GetPlayers()))
    self:EnsureParty(player)
    self:OnPartyCountChanged()
    return result
end

function RiftClass.RemovePlayer(self: Class, player: Player)
    local result = self.PlayerGroup:RemovePlayer(player)
    self.Replica:Set({ "Players" }, table.clone(self:GetPlayers()))
    return result
end

function RiftClass.CanAddPlayer(self: Class, player: Player): boolean
    if not self:IsActive() or self:HasPlayer(player) then
        return false
    end

    local maxPlayers = self.PlayerGroup:GetMaxPlayers()
    return not maxPlayers or #self:GetPlayers() < maxPlayers
end

function RiftClass.CanStartRift(self: Class): boolean
    local maxPlayers = self.PlayerGroup:GetMaxPlayers()
    local players = self.PlayerGroup:GetPlayers()
    if maxPlayers and #players > maxPlayers then
        return false
    end

    if not self:IsActive() then
        return false
    end

    return true
end

function RiftClass.GetQueueData(self: Class): Types.QueueData
    return self.Replica.Data.QueueData
end

function RiftClass.SetQueueData(self: Class, queueData: Types.QueueData)
    self.Replica:Set({ "QueueData" }, queueData)
end

-- Fully start the rift, teleporting all players into the rift game.
function RiftClass.StartRift(self: Class, params: Types.TeleportData?)
    if not self:CanStartRift() then
        return
    end

    local params = TableUtils.Merge({
        Players = table.clone(self:GetPlayers()),
        QueueData = TableUtils.Merge(self:GetQueueData(), { RiftName = self.Replica.Data.RiftName }),
        SessionStats = self.GameClass:GetSessionStats(),
        Teleport = false,
        FromRiftPortal = true
    }, params)

    self:SetActive(false)
    Nodes.START_GAME:FireSelf(params)
end

function RiftClass.Request_EnterRift(self: Class, player: Player)
    if not self:IsActive() then
        return
    end
    if not RiftClass.IsRevealedFor(self.Replica.Data.TutorialReveal, player) then
        return
    end
    if self.GameClass and not self.GameClass:HasPlayer(player) then
        return
    end

    if self.OnEnter then
        self.OnEnter(self, player)
        return
    end

    if self.StartInfo then
        local playerClass = PlayerClasses[player]
        if not playerClass or not RiftClears.CanEnter(playerClass) then
            if playerClass then
                local clears = RiftClears.Read(playerClass)
                local inProgress = if clears.InProgress ~= nil then tostring(clears.InProgress) else "nil"
                if RiftClears.AtCap(playerClass) then
                    playerClass:Debounce("EnterStarrkRift", 1, function()
                        playerClass:SendWarning("You have already cleared 2 rifts this hour!")
                    end)
                else
                    playerClass:Debounce("EnterStarrkRift", 1, function()
                        playerClass:SendWarning("You already have a rift in progress!")
                    end)
                end
                print(`{player.Name} blocked from the rift, Count: {clears.Count}, InProgress: {inProgress}`)
            end
            return
        end
    end

    self:AddPlayer(player)
end

function RiftClass.EnsureParty(self: Class, player: Player)
    local startInfo = self.StartInfo
    if not startInfo then
        return
    end

    if self.PartyClass then
        self.PartyClass:AddPlayer(player)
        print(`{player.Name} joined the rift, players: {#self:GetPlayers()}`)
        return
    end

    local queueData = table.clone(self:GetQueueData())
    queueData.HostUserId = player.UserId
    self:SetQueueData(queueData)

    local partyClass = PartyClass.new({
        Leader = player,
        QueueData = queueData,
        IsPublic = true,
        AlwaysReplicateAll = true
    })
    partyClass.FromRiftPortal = true
    self.PartyClass = partyClass
    self.Replica:Set({ "EndTime" }, os.time() + startInfo.StartDuration)
    print(`{player.Name} is the host, start timer: {startInfo.StartDuration}, Gamemode: {queueData.Gamemode}`)

    partyClass.GameStarting:Connect(function()
        local leader = partyClass:GetLeader()
        print(`party is starting the rift, leader: {leader and leader.Name}`)
        self.PartyClass = nil
        if self.Destroy then
            self:Destroy()
        end
    end)

    partyClass.PlayerRemoved:Connect(function(leavingPlayer: Player)
        if not self.PlayerGroup or not self.PlayerGroup:HasPlayer(leavingPlayer) then
            return
        end
        self.PlayerGroup:RemovePlayer(leavingPlayer)
        if self.Replica then
            self.Replica:Set({ "Players" }, table.clone(self:GetPlayers()))
            print(`{leavingPlayer.Name} left the rift, players: {#self:GetPlayers()}`)
        end
    end)

    partyClass.Destroying:Connect(function()
        if self.PartyClass == partyClass then
            self.PartyClass = nil
        end
    end)

    task.spawn(function()
        self:WatchStartTimer()
    end)
end

function RiftClass.OnPartyCountChanged(self: Class)
    local startInfo = self.StartInfo
    if not startInfo then
        return
    end
    if #self:GetPlayers() ~= startInfo.FullPartyCount then
        return
    end

    local endTime = self.Replica.Data.EndTime
    if not endTime then
        return
    end

    local fullEndTime = os.time() + startInfo.FullPartyStartDuration
    if endTime > fullEndTime then
        self.Replica:Set({ "EndTime" }, fullEndTime)
        print(`party is full, timer pulled to {startInfo.FullPartyStartDuration} seconds`)
    end
end

function RiftClass.WatchStartTimer(self: Class)
    while self.PartyClass do
        task.wait(0.5)
        local partyClass = self.PartyClass
        local endTime = self.Replica and self.Replica.Data and self.Replica.Data.EndTime
        if partyClass and endTime and os.time() >= endTime then
            print(`start timer hit`)
            local started = partyClass:StartGame()
            if not started then
                warn(`party refused to start`)
            elseif self.Destroy then
                self:Destroy()
                return
            end
        end
    end
end

function RiftClass.SetStartTimer(self: Class, seconds: number)
    if self.PartyClass then
        self.Replica:Set({ "EndTime" }, os.time() + seconds)
        print(`start timer set to {seconds} seconds`)
        return
    end

    if self.StartInfo then
        self.StartInfo.StartDuration = seconds
        print(`next host timer set to {seconds} seconds`)
    end
end

function RiftClass.Request_StartRift(self: Class, player: Player)
    if not self.PartyClass then
        return
    end
    self.PartyClass:Request_StartGame(player)
end

function RiftClass.Destroy(self: Class)
    local onDestroyed = self.OnDestroyed
    self.OnDestroyed = nil
    local owner = self.Owner

    local partyClass = self.PartyClass
    self.PartyClass = nil
    if partyClass then
        partyClass:Destroy()
    end

    self.Maid:Destroy()
    self.Replica:Destroy()

    if owner and PocketRiftsByOwner[owner] == self then
        PocketRiftsByOwner[owner] = nil
    end

    table.clear(self :: any)
    setmetatable(self :: any, nil)

    if onDestroyed then
        onDestroyed()
    end
end

return RiftClass
