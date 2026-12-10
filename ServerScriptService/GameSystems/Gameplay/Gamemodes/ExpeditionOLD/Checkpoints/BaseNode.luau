local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local BaseNode = {}
BaseNode.__index = BaseNode

export type Class = typeof(setmetatable(
    {} :: {
        NodeType: string,
        GameClass: GameClass.Class,
        Maid: Maid.Class
    },
    BaseNode
))
export type Game = GameClass.Class
export type Unit = index<index<index<index<Game, "GamePlayers">, Player>, "GameUnits">, string>

function BaseNode.new(gameClass: GameClass.Class, nodeType: string): Class
    local self = setmetatable({}, BaseNode)
    self.NodeType = nodeType
    self.GameClass = gameClass
    self.Maid = Maid.new()
    return self
end

function BaseNode.SendNodeStarted(self: Class)
    self.GameClass.NodeStarted:Fire(self.NodeType)
end

function BaseNode.SendGameWarning(self: Class, params: Types.GameWarningParameters)
    return self.GameClass:SendGameWarning(params)
end

function BaseNode.Reset(self: Class)
    self.Maid:DoCleaning()
end

function BaseNode.Wait(self: Class, duration: number): boolean
    local startIncrement = self.GameClass.Replica.Data.GameIncrement
    self.GameClass.TimeManager:Wait(duration)
    return self.GameClass.Replica.Data.GameIncrement == startIncrement and self.GameClass:IsActive()
end

function BaseNode.Delay(self: Class, duration: number, callback: () -> ())
    local startIncrement = self.GameClass.Replica.Data.GameIncrement
    return self.GameClass.TimeManager:Delay(duration, function()
        if self.GameClass.Replica.Data.GameIncrement ~= startIncrement then
            return
        end
        if not self.GameClass:IsActive() then
            return
        end
        callback()
    end)
end

function BaseNode.WaitForSignal(self: Class, signal: any): boolean
    local startIncrement = self.GameClass.Replica.Data.GameIncrement
    signal:Wait()
    return self.GameClass.Replica.Data.GameIncrement == startIncrement and self.GameClass:IsActive()
end

function BaseNode.OnNodeReached(self: Class)
    self.GameClass:SetStatus(self.NodeType)
end

function BaseNode.SpeedBoostDuration(self: Class, duration: number?)
    local gameClass = self.GameClass
    gameClass:SetPayloadSpeed(ExpeditionsInfo.FastPayloadSpeed)
    self.Maid.SpeedBoost = self:Delay(duration or 4, function()
        gameClass:SetPayloadSpeed(ExpeditionsInfo.DefaultPayloadSpeed)
    end)
end

function BaseNode.SetAllUnitsRelocatable(self: Class, isEnabled: boolean)
    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            unit:SetCanRelocate(isEnabled)
        end
    end

    self.Maid.Relocatable = nil

    if isEnabled then
        local connectionMaid = Maid.new()

        local function connectGamePlayer(gamePlayer)
            connectionMaid:GiveTask(gamePlayer.UnitPlaced:Connect(function(newUnit)
                newUnit:SetCanRelocate(true)
            end))
        end

        for _, gamePlayer in self.GameClass.GamePlayers do
            connectGamePlayer(gamePlayer)
        end

        connectionMaid:GiveTask(self.GameClass.GamePlayerAdded:Connect(function(gamePlayer)
            connectGamePlayer(gamePlayer)
        end))

        self.Maid.Relocatable = connectionMaid
    end
end

function BaseNode.ChangeSpawningPaths(self: Class, pathGroup: string?)
    local mapClass = self.GameClass.MapClass
    local pathGroups = mapClass.PathGroups or {}
    local rawPaths = mapClass:GetRawPaths()
    if pathGroup then
        local chosenPaths = ExpeditionsInfo:GetRandomPathsFromGroup(pathGroups, pathGroup)
        local chosenSet = {}
        for _, p in chosenPaths do
            chosenSet[p] = true
        end

        for _, pathIndex in ExpeditionsInfo:GetAllPathsInGroup(pathGroups, pathGroup) do
            if chosenSet[pathIndex] then
                self.GameClass.MapClass:EnablePath(pathIndex)
            else
                self.GameClass.MapClass:DisablePath(pathIndex)
            end
        end

        for pathIndex in rawPaths do
            if
                not ExpeditionsInfo:IsPathGroup(pathGroups, pathIndex)
                and not ExpeditionsInfo:IsPathGroup(pathGroups, tonumber(pathIndex))
            then
                self.GameClass.MapClass:DisablePath(pathIndex)
            end
        end

        self.GameClass.MapClass.Replica:Set({ "ActivePathGroup" }, {
            Group = pathGroup,
            Paths = chosenPaths
        })
    else
        for _, pathIndex in ExpeditionsInfo:GetAllPathsInGroup(pathGroups, "Defense") do
            self.GameClass.MapClass:DisablePath(pathIndex)
        end
        for pathIndex in rawPaths do
            if
                not ExpeditionsInfo:IsPathGroup(pathGroups, pathIndex)
                and not ExpeditionsInfo:IsPathGroup(pathGroups, tonumber(pathIndex))
            then
                self.GameClass.MapClass:EnablePath(pathIndex)
            end
        end
        self.GameClass.MapClass.Replica:Set({ "ActivePathGroup" }, nil)
    end
end

function BaseNode.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return BaseNode
