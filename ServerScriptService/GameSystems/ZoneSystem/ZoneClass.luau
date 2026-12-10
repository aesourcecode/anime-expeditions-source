local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Utils = require(Shared:WaitForChild("Utils"))
local replicaToken = ReplicaService.Token("GameZone")

local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

local RATE_LIMIT = 1 / 10

local Zone = {}
Zone.__index = Zone

export type Params = {
    Name: string,
    Color: Color3?,

    CFrame: CFrame,
    CFrameOffset: CFrame?,

    Size: number?,
    SizeMultiplier: number?,
    Hidden: boolean?,
    ConstantSize: boolean?,
    DetectionMode: "Units"? | "Enemies"?,

    Owner: {}?,
    FollowOwner: boolean?
}

export type Properties = "Name" | "Color" | "CFrame" | "CFrameOffset" | "Size" | "SizeMultiplier"

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        GameID: string?,
        Owner: {},

        FollowTarget: boolean?,
        Target: {}?,

        DetectionMode: string?,
        TrackedTargets: { any },
        Inside: { any },
        InsideSet: { [any]: true }, -- the same targets as Inside, for IsInside
        LastUpdateTime: number,

        Maid: Maid.Class,

        Entered: Signal.Signal<any>,
        Exited: Signal.Signal<any>,
        Destroyed: Signal.Signal<>,
        Changed: Signal.Signal<string, any, any?>
    },
    Zone
))

-- // Constructor
function Zone.New(params: Params): Class
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Name = params.Name or "",
                Color = params.Color or Color3.new(0.207843, 0.207843, 0.207843),

                CFrame = params.CFrame,
                CFrameOffset = params.CFrameOffset or CFrame.identity,

                Size = params.Size or 10,
                SizeMultiplier = params.SizeMultiplier or 1,
                Hidden = params.Hidden,
                FollowOwner = params.FollowOwner
            }
        }),

        GameID = nil,
        Owner = params.Owner,
        DetectionMode = params.DetectionMode or "Enemies",
        TrackedTargets = {},
        Inside = {},
        InsideSet = {},
        LastUpdateTime = tick(),

        Maid = Maid.new(),
        Entered = Signal.new(),
        Exited = Signal.new(),
        Destroyed = Signal.new(),
        Changed = Signal.new()
    }, Zone)

    if self.Owner and self.Owner.GetGameID then
        self.GameID = self.Owner:GetGameID()
    end

    self.Maid:Add(RunService.Heartbeat:Connect(function(dt)
        self:Update(dt)
    end))
    self:Replicate()

    for _, value in self do
        if Signal:Is(value) then
            self.Maid:Add(value)
        end
    end

    return self
end

-- // Replication
function Zone.Replicate(self: Class)
    if self.Owner and self.Owner.Replica then
        self.Replica:SetParent(self.Owner.Replica)
    else
        warn("Owner replica not found, unable to replicate zone!")
    end
end

-- // Setters
function Zone.SetProperty(self: Class, property: Properties, value: any)
    local oldValue = self.Replica.Data[property]
    if oldValue == nil then
        warn(`Invalid Zone property: {property}`)
        return
    end

    if oldValue == value then
        return
    end

    self.Replica:Set({ property }, value)
    self.Changed:Fire(property, value, oldValue)
end

-- // Getters
function Zone.GetCFrame(self: Class): CFrame
    if self.Owner and self.Replica.Data.FollowOwner then
        return self.Owner:GetCFrame()
    end
    return self.Replica.Data.CFrame * self.Replica.Data.CFrameOffset
end

function Zone.GetSizeMultiplier(self: Class): number
    return self.Replica.Data.SizeMultiplier
end

function Zone.GetBaseSize(self: Class): number
    return self.Replica.Data.Size
end

function Zone.GetSize(self: Class): number
    return self:GetBaseSize() * self:GetSizeMultiplier()
end

function Zone.GetMagnitude(self: Class, target: {}): number
    if not next(target) or target.Alive == false then
        return math.huge
    end

    local targetCFrame = target and target:GetCFrame()
    if not targetCFrame then
        -- warn("Unable to get target CFrame!")
        return math.huge
    end

    local zoneCFrame = self:GetCFrame()
    if not zoneCFrame then
        -- warn("Unable to get Zone CFrame!")
        return math.huge
    end

    return Utils:GetMagnitude(targetCFrame, zoneCFrame, true)
end

function Zone.IsInRange(self: Class, target: {}): boolean
    return self:GetMagnitude(target) <= self:GetSize()
end

-- // Target Tracking
function Zone.GetDetectionMode(self: Class): string
    return self.DetectionMode or "Enemies"
end

function Zone.ConnectTargets(self: Class, gameClass: {})
    local detectionMode = self:GetDetectionMode()

    if detectionMode == "Units" then
        self:ConnectUnits(gameClass)
    else
        self:ConnectEnemies(gameClass)
    end
end

function Zone.ConnectEnemies(self: Class, gameClass: {})
    for _, enemy in gameClass.Enemies do
        self:TrackTarget(enemy)
    end

    self.Maid:Add(gameClass.EnemyAdded:Connect(function(enemy)
        self:TrackTarget(enemy)
    end))
end

function Zone.ConnectUnits(self: Class, gameClass: {})
    for _, gamePlayer in gameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            self:TrackTarget(unit)
        end
    end

    self.Maid:Add(gameClass.UnitAdded:Connect(function(unit)
        self:TrackTarget(unit)
    end))
end

function Zone.IsValidTarget(self: Class, target: {})
    return target and next(target)
end

function Zone.TrackTarget(self: Class, target: {})
    if typeof(target) ~= "table" or not next(target) then
        return
    end
    if self.GameID and target.GetGameID and target:GetGameID() ~= self.GameID then
        return
    end
    table.insert(self.TrackedTargets, target)

    local destroyed = target.Destroyed:Once(function()
        self:UntrackTarget(target)
    end)

    self.Maid:Add(destroyed)
end

function Zone.UntrackTarget(self: Class, target: {})
    local trackedIndex = table.find(self.TrackedTargets, target)
    if trackedIndex then
        table.remove(self.TrackedTargets, trackedIndex)
    end

    self:RemoveFromInside(target)
end

-- // Update
function Zone.CanUpdate(self: Class, rateLimit: number?): boolean
    return tick() - self.LastUpdateTime >= (rateLimit or RATE_LIMIT)
end

function Zone.AddToInside(self: Class, target: {})
    if not self:IsInside(target) then
        table.insert(self.Inside, target)
        self.InsideSet[target] = true
        self.Entered:Fire(target)
    end
end

function Zone.RemoveFromInside(self: Class, target: {})
    if self:IsInside(target) then
        table.remove(self.Inside, table.find(self.Inside, target))
        self.InsideSet[target] = nil
        self.Exited:Fire(target)
    end
end

function Zone.Update(self: Class, dt: number)
    if not self:CanUpdate() then
        return
    end
    self.LastUpdateTime = tick()

    for _, target in self.TrackedTargets do
        local isInside = self:IsInside(target)
        local isInRange = self:IsInRange(target)
        local isValid = self:IsValidTarget(target)

        if (isInside and not isInRange) or not isValid then
            self:RemoveFromInside(target)
        elseif isInRange and not isInside then
            self:AddToInside(target)
        end
    end
end

-- // Methods
function Zone.IsTracked(self: Class, target: {}): boolean
    return table.find(self.TrackedTargets, target) ~= nil
end

function Zone.IsInside(self: Class, target: {}): boolean
    return self.InsideSet[target] == true
end

function Zone.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return Zone
