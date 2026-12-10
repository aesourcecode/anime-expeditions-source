local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("PlayerGroupData")
local activeGroups = {}

export type Parameters = {
    Type: string?,
    Replicates: boolean?,
    IsGameParty: boolean?
}

local PlayerGroup = {}
PlayerGroup.__index = PlayerGroup
export type Class = typeof(setmetatable(
    {} :: {
        ID: string?,
        Replica: ReplicaService.Replica,
        Parameters: Parameters,
        PlayerMaids: { [Player]: Maid.Class },
        PlayerClasses: { [Player]: PlayerClasses.Class },
        Replicated: boolean,
        ReplicatedAll: boolean,

        -- Signals
        PlayerAdded: Signal.Signal<Player>,
        PlayerRemoving: Signal.Signal<Player>,
        PlayerRemoved: Signal.Signal<Player>,
        Destroying: Signal.Signal<>,

        Maid: Maid.Class
    },
    PlayerGroup
))

function PlayerGroup.new(params: Parameters?): Class
    local params: Parameters = params or {}
    local self: Class = setmetatable({
        ID = nil,
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Type = params.Type,
                IsGameParty = params.IsGameParty,
                Players = {},
                MaxPlayers = nil
            }
        }),

        PlayerClasses = {},
        PlayerMaids = {},
        Parameters = params,
        Replicated = false,
        ReplicatedAll = false,

        -- Signals
        PlayerAdded = Signal.new(),
        PlayerRemoving = Signal.new(),
        PlayerRemoved = Signal.new(),
        Destroying = Signal.new(),

        Maid = Maid.new()
    }, PlayerGroup)

    self.ID = tostring(self.Replica.Id)

    if params.Replicates then
        self:Replicate()
    end

    -- Remove players when logged out
    self.Maid:GiveTask(Players.PlayerRemoving:Connect(function(player: Player)
        if self:HasPlayer(player) then
            self:RemovePlayer(player)
        end
    end))

    self.Maid:GiveTask(function()
        self:RemovePlayers(self:GetPlayers(), true)
    end)

    self.Maid:GiveTask(self.PlayerAdded)
    self.Maid:GiveTask(self.PlayerRemoving)
    self.Maid:GiveTask(self.PlayerRemoved)
    self.Maid:GiveTask(self.Destroying)

    activeGroups[self] = true

    self.Maid:Add(function()
        activeGroups[self] = nil
    end)

    return self
end

-- Returns an array of the PlayerGroup's current players.
function PlayerGroup.GetPlayers(self: Class): { Player }
    return self.Replica.Data.Players
end

-- Returns the PlayerGroup's max player limit (if it exists)
function PlayerGroup.GetMaxPlayers(self: Class): number?
    return self.Replica.Data.MaxPlayers
end

-- Returns whether the PlayerGroup contains the specified player.
function PlayerGroup.HasPlayer(self: Class, player: Player): boolean
    local players = self.Replica.Data.Players
    return table.find(players, player) ~= nil
end

function PlayerGroup.IsGameParty(self: Class): boolean
    return self.Replica.Data.IsGameParty
end

-- Sets the PlayerGroup's max player limit. If current amount of players exceeds the
-- limit, removes excess players.
function PlayerGroup.SetMaxPlayers(self: Class, maxPlayers: number?)
    self.Replica:Set({ "MaxPlayers" }, maxPlayers)

    if not maxPlayers then
        return
    end

    local players = self:GetPlayers()
    if #players > maxPlayers then
        for index = #players, maxPlayers + 1, -1 do
            self:RemovePlayer(players[index])
        end
    end
end

-- Adds a Maid task that gets cleaned up when the specified player is removed from the
-- group
function PlayerGroup.GiveTask(self: Class, player: Player, ...)
    local playerMaid = self:GetMaid(player)
    if playerMaid then
        return playerMaid:GiveTask(...)
    end
end

-- Returns the PlayerGroup's internal Maid.
function PlayerGroup.GetMaid(self: Class, player: Player): Maid.Class
    return self.PlayerMaids[player]
end

function PlayerGroup.IsValidPlayer(self: Class, player: Player?): boolean
    if typeof(player) ~= "Instance" then
        return false
    end
    if not player:IsA("Player") then
        return false
    end
    return true
end

-- Adds a player to the PlayerGroup.
function PlayerGroup.AddPlayer(self: Class, player: Player): Maid.Class?
    if not self:IsValidPlayer(player) then
        return
    end
    if self:HasPlayer(player) then
        return
    end

    local playerMaid = Maid.new()
    local playerMaidKey = `_{player.Name}`
    self.Maid[playerMaidKey] = playerMaid
    self.PlayerMaids[player] = playerMaid
    self.PlayerClasses[player] = PlayerClasses[player]

    self.Replica:TableInsert({ "Players" }, player)
    self.PlayerAdded:Fire(player)

    playerMaid:GiveTask(function()
        self.PlayerMaids[player] = nil

        local players = self:GetPlayers()
        local removeIndex = table.find(players, player)
        if removeIndex then
            self.Replica:TableRemove({ "Players" }, removeIndex)
        end
    end)

    return playerMaid
end

function PlayerGroup.GetPlayersWithSetting(self: Class, settingName): { [number]: Player }
    local players = self:GetPlayers()
    local output = {}

    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        if playerClass:GetSettingValue(settingName) then
            table.insert(output, player)
        end
    end

    return output
end

-- Adds an array of players to the PlayerGroup.
function PlayerGroup.AddPlayers(self: Class, players: { Player })
    for _, player in players do
        self:AddPlayer(player)
    end
end

-- Removes a player from the PlayerGroup.
function PlayerGroup.RemovePlayer(self: Class, player: Player, isDestroying: boolean?)
    self.PlayerRemoving:Fire(player)

    local playerMaidKey = `_{player.Name}`
    self.Maid[playerMaidKey] = nil
    self.PlayerMaids[player] = nil
    self.PlayerClasses[player] = nil
    self.PlayerRemoved:Fire(player)
end

-- Removes an array of players from the PlayerGroup.
function PlayerGroup.RemovePlayers(self: Class, players: { Player }, isDestroying: boolean?)
    for _, player in players do
        self:RemovePlayer(player, isDestroying)
    end
end

-- Replicates the passed replica to all current and future players. Removed players are
-- automatically unsubscribed from the replica.
function PlayerGroup.AddReplica(self: Class, replica: ReplicaService.Replica)
    local replicaMaid = Maid.new()
    self.Maid[replica] = replicaMaid
    replica.Maid:Add(replicaMaid)

    for _, player in self:GetPlayers() do
        replica:Subscribe(player)
    end

    -- Group Replication
    replicaMaid:GiveTask(self.PlayerAdded:Connect(function(player: Player)
        if self.ReplicatedAll then
            return
        end
        replica:Subscribe(player)
    end))
    replicaMaid:GiveTask(self.PlayerRemoved:Connect(function(player: Player)
        if self.ReplicatedAll then
            return
        end
        replica:Unsubscribe(player)
    end))

    -- Server Replication
    replicaMaid:GiveTask(Nodes.REPLICA_SUBSCRIBE_READY_SERVER:Connect(function(player: Player)
        if not self.ReplicatedAll then
            return
        end
        replica:Subscribe(player)
    end))

    replicaMaid:GiveTask(function()
        local players = if self.ReplicatedAll then Players:GetPlayers() else self:GetPlayers()
        for _, player in players do
            replica:Unsubscribe(player)
        end
    end)

    return replicaMaid
end

-- Ends replication of the passed replica, unsubscribing all players and cleaning up all
-- connections.
function PlayerGroup.RemoveReplica(self: Class, replica: ReplicaService.Replica)
    self.Maid[replica] = nil
end

-- Replicate the PlayerGroup to all of its own players.
function PlayerGroup.Replicate(self: Class)
    if self.Replicated then
        return
    end

    self:AddReplica(self.Replica)
    self.Replicated = true
end

-- Ends replication of the PlayerGroup for all of its own players.
function PlayerGroup.EndReplication(self: Class)
    if self.Replicated then
        return
    end

    self:RemoveReplica(self.Replica)
    self.Replicated = false
end

-- Replicate the PlayerGroup to all players in the server.
function PlayerGroup.ReplicateAll(self: Class)
    if self.ReplicatedAll then
        return
    end

    if not self.Replicated then
        error(`Must call ":Replicate()" before calling ":ReplicateAll()"!`)
    end
    self.ReplicatedAll = true

    for _, player in Players:GetPlayers() do
        self.Replica:Subscribe(player)
    end
end

-- Ends replication of the PlayerGroup for external players.
function PlayerGroup.EndReplicationAll(self: Class)
    if not self.ReplicatedAll then
        return
    end

    self.ReplicatedAll = false

    for _, player in Players:GetPlayers() do
        if self:HasPlayer(player) then
            continue
        end
        self.Replica:Unsubscribe(player)
    end
end

-- Group msges
function PlayerGroup.SendGroupWarning(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end
        playerClass:SendWarning(message, lifetime)
    end
end

function PlayerGroup.SendGroupSuccess(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end
        playerClass:SendSuccess(message, lifetime)
    end
end

function PlayerGroup.SendGroupDefault(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end
        playerClass:SendDefault(message, lifetime)
    end
end

-- Per player msges
function PlayerGroup.SendDefault(self: Class, player: Player, message: string, lifetime: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:SendDefault(message, lifetime)
end

function PlayerGroup.SendSuccess(self: Class, player: Player, message: string, lifetime: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:SendSuccess(message, lifetime)
end

function PlayerGroup.SendWarning(self: Class, player: Player, message: string, lifetime: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:SendWarning(message, lifetime)
end

function PlayerGroup.GetGroup(player: Player): Class?
    for party: Class in activeGroups do
        if party:HasPlayer(player) then
            return party
        end
    end
end

function PlayerGroup.GetAll(): { Class }
    return activeGroups
end

function PlayerGroup.Destroy(self: Class)
    self.Destroying:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return PlayerGroup
