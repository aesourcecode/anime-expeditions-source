local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Maid = require("@packages/Maid")
local Utils = require(ReplicatedStorage.Shared.Utils)

local FOLIAGE_TAG = "Foliage"
local IMPULSE = 0.8
local VELOCITY = 0.012
local MAX_ANGLE = math.rad(15)
local STIFFNESS = 18
local DAMPING = 2.6
local _RECOVERY = 0.25

local COOLDOWN = 0.2

local function unitOrZero(v)
    return v.Magnitude > 1e-6 and v.Unit or Vector3.zero
end

local function horizontal(v)
    return Vector3.new(v.X, 0, v.Z)
end

local Effect = {}
Effect.__index = Effect

function Effect.new(params: {}?)
    local params = params or {}
    local self = setmetatable({
        Parameters = params,
        Maid = Maid.new()
    }, Effect)

    self.Foliage = {}

    self.Maid.CollectionAdded = CollectionService:GetInstanceAddedSignal(FOLIAGE_TAG):Connect(function(part: BasePart)
        self:OnAdded(part)
    end)
    self.Maid.CollectionRemoved = CollectionService:GetInstanceRemovedSignal(FOLIAGE_TAG):Connect(function(
        part: BasePart
    )
        self:OnRemoved(part)
    end)
    for _, part: BasePart in CollectionService:GetTagged(FOLIAGE_TAG) do
        self:OnAdded(part)
    end

    self.Maid:GiveTask(RunService.RenderStepped:Connect(function(dt)
        for part, state in self.Foliage do
            local a, w = state.angle, state.angVel
            local accel = -STIFFNESS * a - DAMPING * w

            w += accel * dt
            a += w * dt

            local cap = math.clamp(a, -MAX_ANGLE, MAX_ANGLE)
            if a ~= cap then
                a = cap
                w *= 0.5
            end

            state.angle, state.angVel = a, w

            local rot = CFrame.fromAxisAngle(state.axis, a)
            part.CFrame = state.baseCF * rot
        end
    end))

    return self
end

function Effect:Impulse(part: BasePart, hit: BasePart)
    if not self.Foliage[part] then
        return
    end

    local state = self.Foliage[part]
    local now = os.clock()

    if now - state.lastTouch < COOLDOWN then
        return
    end
    state.lastTouch = now

    local folPos = part.Position
    local hitPos = hit.Position
    local dir = unitOrZero(horizontal(folPos - hitPos))
    if dir == Vector3.zero then
        dir = Vector3.new(1, 0, 0)
    end

    local axis = Vector3.yAxis:Cross(dir)
    if axis.Magnitude < 1e-6 then
        axis = Vector3.xAxis
    end
    state.axis = axis

    local vMag = hit.AssemblyLinearVelocity and hit.AssemblyLinearVelocity.Magnitude or 0
    local impulse = IMPULSE + vMag * VELOCITY
    state.angVel += impulse

    Utils.Effects:PlaySoundEffectInPosition({ "Foliage_1", "Foliage_2" }, folPos)
end

function Effect:OnAdded(part: BasePart)
    if self.Foliage[part] then
        return
    end

    part.CanTouch = true
    self.Foliage[part] = {
        baseCF = part.CFrame,
        angle = 0,
        angVel = 0,
        axis = Vector3.xAxis,
        lastTouch = 0,
        conn = part.Touched:Connect(function(hit: BasePart)
            if not Players:GetPlayerFromCharacter(hit.Parent) then
                return
            end
            self:Impulse(part, hit)
        end)
    }
end

function Effect:OnRemoved(part: BasePart)
    if not self.Foliage[part] then
        return
    end

    part.CFrame = self.Foliage[part].baseCF
    if self.Foliage[part].conn then
        self.Foliage[part].conn:Disconnect()
    end
    self.Foliage[part] = nil
end

function Effect:Destroy()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
