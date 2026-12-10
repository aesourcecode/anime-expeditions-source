local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local TableUtils = require(Shared.Utils.Table)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("VotePrompt")

export type Parameters = {
    ReplicaToken: string?,
    Title: string?,
    Text: string?,
    AcceptText: string?,
    DeclineText: string?,
    DisableDecline: boolean?,
    EndTime: number?,
    VotePercentage: number?,
    AutoDestroy: boolean?,
    OnVerifyResponse: ((player: Player, ...any) -> false?)?,
    OnCompleted: () -> ()
}
local DefaultParameters: Parameters = {
    ReplicaToken = replicaToken,
    AutoDestroy = true
}

local VotePrompt = {}
VotePrompt.__index = VotePrompt

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,

        Maid: Maid.Class
    },
    VotePrompt
))

function VotePrompt.new(params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params or {})
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = params.ReplicaToken,
            Data = {
                Parameters = params,
                Players = {},
                Responses = {},
                Result = nil
            }
        }),

        Maid = Maid.new(),

        _verifyCallbacks = {},
        _completeCallbacks = {}
    }, VotePrompt)

    self:ConnectResponse()

    if params.EndTime then
        self.Maid:GiveTask(task.spawn(function()
            local endTime = params.EndTime or math.huge
            while os.time() < endTime do
                task.wait(1)
            end

            if self:GetResult() == nil and self:DetermineResult() == nil then
                self:SetResult(self:GetDefaultResponse())
            end
        end))
    end
    if params.OnVerifyResponse then
        self:OnVerifyResponse(params.OnVerifyResponse)
    end
    if params.OnCompleted then
        self:OnCompleted(params.OnCompleted)
    end

    self.Maid:GiveTask(Players.PlayerRemoving:Connect(function(player: Player)
        if self:HasPlayer(player) then
            self:RemovePlayer(player)
        end
    end))

    return self
end

function VotePrompt.GetParameters(self: Class): Parameters
    return self.Replica.Data.Parameters or {}
end
function VotePrompt.GetResult(self: Class)
    return self.Replica.Data.Result
end
function VotePrompt.GetResponses(self: Class): { Player }
    return self.Replica.Data.Responses
end
function VotePrompt.GetPlayers(self: Class): { Player }
    return self.Replica.Data.Players
end
function VotePrompt.HasPlayer(self: Class, player: Player)
    local players = self:GetPlayers()
    return table.find(players, player) ~= nil
end

function VotePrompt.AddPlayer(self: Class, player: Player)
    if not self:HasPlayer(player) then
        self.Replica:TableInsert({ "Players" }, player)
        self.Replica:Subscribe(player)
    end
end

function VotePrompt.AddPlayers(self: Class, players: { Player })
    for _, player in players do
        self:AddPlayer(player)
    end
end

function VotePrompt.RemovePlayer(self: Class, player: Player)
    local players = self:GetPlayers()
    local index = table.find(players, player)
    if index then
        self.Replica:TableRemove({ "Players" }, index)
        self.Replica:Unsubscribe(player)

        return self:DetermineResult()
    end
end

function VotePrompt.RemovePlayers(self: Class, players: { Player })
    for _, player in players do
        self:RemovePlayer(player)
    end
end

function VotePrompt.RemoveAllPlayers(self: Class)
    local players = self:GetPlayers()
    self:RemovePlayers(players)
end

function VotePrompt.ClearResponse(self: Class, player: Player)
    self.Replica:Set({ "Responses", player }, nil)
end

function VotePrompt.ClearAllResponses(self: Class)
    self.Replica:Set({ "Responses" }, {})
end

function VotePrompt.ConnectResponse(self: Class)
    self.Maid.ResponseEvent = self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        if not self:HasPlayer(player) then
            warn(`Player {player} responded to a vote prompt they don't belong to`)
            return
        end
        if self:GetResult() ~= nil then
            return
        end

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end)
end

function VotePrompt.IsResponseValid(self: Class, player: Player, ...: unknown): boolean
    for _, callback in self._verifyCallbacks do
        local result = callback(player, ...)
        if result == false then
            return false
        end
    end
    return true
end

function VotePrompt.GetDefaultResponse(self: Class)
    return nil
end

function VotePrompt.OnVerifyResponse(self: Class, callback: (response: any?) -> false?)
    table.insert(self._verifyCallbacks, callback)

    return function()
        local index = table.find(self._verifyCallbacks)
        if index then
            table.remove(self._verifyCallbacks, index)
        end
    end
end

function VotePrompt.OnCompleted(self: Class, callback: (result: any?) -> ())
    table.insert(self._completeCallbacks, callback)

    return function()
        local index = table.find(self._completeCallbacks)
        if index then
            table.remove(self._completeCallbacks, index)
        end
    end
end

function VotePrompt.SetResult(self: Class, result: any?)
    self.Replica:Set({ "Result" }, result)

    local parameters = self:GetParameters()

    for _, callback in self._completeCallbacks do
        task.spawn(callback, result)
    end

    if parameters.AutoDestroy and self.Destroy then
        self:Destroy()
    end
end

function VotePrompt.DetermineResult(self: Class): any?
    local parameters = self:GetParameters()
    local responses = self:GetResponses()
    local players = self:GetPlayers()

    local totalCount = math.max(#players, 0)

    if totalCount <= 0 then
        return
    end

    local requiredPercentage = parameters.VotePercentage or 0.5
    local acceptCount, voteCount = 0, 0

    for player, response in responses do
        voteCount += 1

        if response then
            acceptCount += 1
        end
    end
    if acceptCount / totalCount >= requiredPercentage then
        self:SetResult(true)
        return true
    elseif voteCount >= totalCount then
        self:SetResult(false)
        return false
    end
end

function VotePrompt.Request_Response(self: Class, player: Player, response: any?): any?
    assert(type(response) == "boolean" or response == nil, `invalid response {response}`)

    local parameters = self:GetParameters()
    if parameters.DisableDecline and response == false then
        warn(`Player {player} tried to decline when not allowed to`)
        return
    end

    if not self:IsResponseValid(player, response) then
        return
    end

    self.Replica:Set({ "Responses", player }, response)

    return self:DetermineResult()
end

function VotePrompt.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return VotePrompt
