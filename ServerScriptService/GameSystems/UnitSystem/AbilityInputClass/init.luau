local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Maid = require("@packages/Maid")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("AbilityInput")

local activeInputsByPlayers: { [Player]: { [any]: boolean } } = {}

local AbilityInput = {}
AbilityInput.__index = AbilityInput

export type Parameters = {
    Player: Player,
    InputType: string,
    Title: string?,
    Description: string?,
    Timeout: number?,

    UnitData: Types.UnitData?,
    UnitClass: UnitClass.Class?,
    GameClass: GameClass.Class,
    TimeManager: TimeManager.Class?,

    OnResponse: ((...any) -> ())?,
    OnVerifyResponse: ((...any) -> ())?
}

export type Class = typeof(setmetatable(
    {} :: {
        Player: Player,
        PlayerClass: PlayerClasses.Class,
        Replica: ReplicaService.Replica,
        GameClass: GameClass.Class,
        TimeManager: TimeManager.Class,

        Parameters: Parameters,
        Maid: Maid.Class
    },
    AbilityInput
))

function AbilityInput.new(params: Parameters): Class
    local params: Parameters = params or {}
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                InputType = params.InputType,
                Title = params.Title,
                Description = params.Description,
                UnitData = params.UnitData,
                GameUnitID = params.UnitClass and params.UnitClass:GetReplicaID()
            }
        }),

        Player = params.Player,
        PlayerClass = PlayerClasses[params.Player],
        Parameters = params,
        GameClass = params.GameClass,
        TimeManager = params.TimeManager or params.GameClass.TimeManager,

        _verifyCallbacks = {},
        _responseCallbacks = {},
        Maid = Maid.new()
    }, AbilityInput)

    activeInputsByPlayers[self.Player] = activeInputsByPlayers[self.Player] or {}
    activeInputsByPlayers[self.Player][self :: {}] = true

    self.Maid:GiveTask(self.Replica.OnServerEvent:Connect(function(player: Player, responseType: unknown, ...: unknown)
        if player ~= self.Player then
            return
        end
        self:HandlePlayerResponse(responseType, ...)
    end))

    if params.Timeout then
        local endTime = self:GetTime() + params.Timeout
        self.Replica:Set({ "EndTime" }, endTime)

        self.Maid:GiveTask(task.spawn(function()
            while true do
                if self:GetTime() > endTime then
                    self:Cancel()
                end
                self.TimeManager:Wait(1)
            end
        end))
    end
    if params.OnResponse then
        self:OnResponse(params.OnResponse)
    end
    if params.OnVerifyResponse then
        self:OnVerifyResponse(params.OnVerifyResponse)
    end

    self.Replica:Subscribe(self.Player)

    return self
end

function AbilityInput.GetTime(self: Class): number
    if self.GameClass then
        return self.GameClass:GetTime()
    elseif self.TimeManager then
        return self.TimeManager.Time
    end
    return os.time()
end

function AbilityInput.TransformResponse<T>(self: Class, ...: T): T
    return ...
end

function AbilityInput.IsResponseValid(self: Class, ...: unknown): boolean
    for callback in self._verifyCallbacks do
        local result = callback(...)
        if result == false then
            return false
        end
    end
    return true
end

function AbilityInput.HandlePlayerResponse(self: Class, responseType: unknown, ...: unknown)
    if responseType == "Response" then
        local response = table.pack(self:TransformResponse(...))

        if self:IsResponseValid(table.unpack(response)) then
            self:HandleValidResponse(table.unpack(response))
        else
            self:HandleInvalidResponse(table.unpack(response))
        end
    else
        self:Cancel()
    end
end

function AbilityInput.HandleValidResponse(self: Class, ...)
    for callback in self._responseCallbacks do
        task.spawn(callback, ...)
    end
    if self.Destroy then
        self:Destroy()
    end
end

function AbilityInput.HandleInvalidResponse(self: Class)
    self:Cancel()
end

function AbilityInput.Cancel(self: Class)
    self:HandleValidResponse()
end

function AbilityInput.CancelForPlayer(player: Player)
    local playerInputs = activeInputsByPlayers[player]

    if not playerInputs then
        return
    end

    for input in playerInputs do
        input:Cancel()
    end
end

function AbilityInput.OnVerifyResponse(self: Class, callback: (response: any?) -> false?)
    self._verifyCallbacks[callback] = true

    return function()
        self._verifyCallbacks[callback] = nil
    end
end

function AbilityInput.OnResponse(self: Class, callback: (response: any?) -> ())
    self._responseCallbacks[callback] = true

    return function()
        self._responseCallbacks[callback] = nil
    end
end

function AbilityInput.WaitForResponse(self: Class)
    local thread = coroutine.running()

    local cleanup
    cleanup = self:OnResponse(function(...)
        cleanup()
        coroutine.resume(thread, ...)
    end)
    self.Maid:GiveTask(function()
        coroutine.resume(thread)
    end)
    return coroutine.yield(thread)
end

-- // Utils

function AbilityInput.GetUnitName(self: Class): string?
    local unitClass: UnitClass.Class? = self.Parameters.UnitClass
    if unitClass then
        return unitClass:GetUnitName()
    end
    local unitData = self.Parameters.UnitData
    if unitData then
        return unitData.Asset
    end
end

-- Verifies whether the passed cframe is within the AbilityInput's unit's range.
function AbilityInput.IsInRange(self: Class, cframe: CFrame): boolean
    local unitClass: UnitClass.Class? = self.Parameters.UnitClass
    if unitClass then
        local range = unitClass:GetStat("Range") or 1
        local unitCFrame = unitClass:GetCFrame()
        local unitPosition = unitCFrame.Position
        local targetPosition = cframe.Position

        local unitXYPosition = Vector3.new(unitPosition.X, 0, unitPosition.Z)
        local targetXYPosition = Vector3.new(targetPosition.X, 0, targetPosition.Z)
        local delta = unitXYPosition - targetXYPosition
        local magnitude = delta.Magnitude

        return magnitude <= range + 0.01
    end
    return true
end

-- Verifies whether the passed cframe is on a map path
function AbilityInput.IsOnPath(self: Class, targetCFrame: CFrame): boolean?
    local mapClass = self.GameClass.MapClass
    local targetPosition = targetCFrame.Position

    local pathIndex = EnemyUtils:GetClosestPathIndex(mapClass:GetPaths(), targetPosition)
    local waypoints = mapClass:GetPath(pathIndex)
    if not waypoints then
        return
    end

    local raycastIgnoreList = UnitUtils:GetRaycastIgnoreList()
    local closestPosition = EnemyUtils:GetClosestPositionOnPath(waypoints, targetPosition, nil, raycastIgnoreList)
    if not closestPosition then
        return
    end

    local delta = targetPosition - closestPosition
    local magnitude = delta.Magnitude
    return magnitude <= 0.01
end

function AbilityInput.Destroy(self: Class)
    local playerInputs = activeInputsByPlayers[self.Player]

    if playerInputs then
        playerInputs[self :: {}] = nil

        if not next(playerInputs) then
            activeInputsByPlayers[self.Player] = nil
        end
    end

    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return AbilityInput
