local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Geometry = require(ReplicatedStorage.Shared.AttackGeometry)
local Targets = require(script.Targets)

local Attack = {}
Attack.__index = Attack

-- Presentation keys are bounded data; server adapters decide which clips they render.
local function isPresentationKey(value)
    return type(value) == "string" and #value > 0 and #value <= 128 and string.match(value, "^[%w_%.:%-]+$") ~= nil
end

-- Create a server scheduler with an injectable clock and target resolver.
function Attack.new(context)
    assert(type(context.Now) == "function" and type(context.IsActive) == "function")
    assert(type(context.GetTargets) == "function" and type(context.IsValidTarget) == "function")
    return setmetatable({
        Context = context,
        Active = {},
        Count = 0,
        Sequence = 0,
        Destroyed = false
    }, Attack)
end

-- Bind the scheduler to a match and its replication lifecycle.
function Attack.ForGame(gameClass)
    assert(RunService:IsServer() or not RunService:IsRunning(), "Server-only attack service")
    local service = Attack.new({
        Now = function()
            return gameClass.TimeManager.Time
        end,
        IsActive = function()
            return next(gameClass) ~= nil and gameClass:IsActive()
        end,
        GetTargets = function(kinds)
            return Targets.Get(gameClass, kinds)
        end,
        IsValidTarget = function(target)
            return Targets.IsValid(gameClass, target)
        end,
        Publish = function(id, data)
            if gameClass.Replica and not gameClass.Replica.Destroyed then
                gameClass.Replica:Set({ "TelegraphedAttacks", id }, data)
            end
        end
    })
    service.Prefix = HttpService:GenerateGUID(false)
    gameClass.Replica:Set({ "TelegraphedAttacks" }, {})
    service.Game = gameClass
    service.ClockConnection = gameClass.TimeManager.Changed:Connect(function()
        service:SyncClock()
    end)
    service.Heartbeat = RunService.Heartbeat:Connect(function()
        service:Step()
    end)
    gameClass.GameMaid:Add(service)
    service:SyncClock()
    return service
end

-- Publish the clock anchor used by every client presentation.
function Attack:SyncClock()
    if self.Destroyed then
        return
    end
    local clock = self.Game.TimeManager
    self.Game.Replica:Set({ "TelegraphClock" }, {
        Time = clock.Time,
        ServerTime = workspace:GetServerTimeNow(),
        Speed = if clock.Paused then 0 else clock.Speed
    })
end

-- Send a descriptor snapshot or remove it from replication.
function Attack:_Publish(id, data)
    if self.Context.Publish then
        self.Context.Publish(id, data)
    end
end

-- Validate server input and publish a warning before resolving any hits.
function Attack:Cast(spec)
    assert(not self.Destroyed and self.Context.IsActive(), "Cannot cast outside active match")
    assert(self.Count < 32, "Too many active attacks")
    assert(type(spec) == "table" and type(spec.Areas) == "table" and #spec.Areas >= 1 and #spec.Areas <= 32)
    assert(Geometry.IsFinite(spec.Windup) and spec.Windup >= 0.25 and spec.Windup <= 60, "Invalid Windup")
    assert(
        type(spec.OnHit) == "function" or type(spec.OnImpact) == "function",
        "Attack requires server effect callback"
    )
    assert(type(spec.Targets) == "table" and (spec.Targets.Players == true or spec.Targets.Units == true))
    local visualDuration = spec.VisualDuration or 0.45
    assert(
        Geometry.IsFinite(visualDuration) and visualDuration >= 0.45 and visualDuration <= 10,
        "Invalid visual duration"
    )
    if spec.Color ~= nil then
        assert(typeof(spec.Color) == "Color3", "Invalid warning color")
        for _, channel in { spec.Color.R, spec.Color.G, spec.Color.B } do
            assert(Geometry.IsFinite(channel) and channel >= 0 and channel <= 1, "Invalid warning color")
        end
    end

    local presentation
    if spec.Presentation then
        assert(type(spec.Presentation) == "table", "Invalid presentation")
        assert(isPresentationKey(spec.Presentation.Kind), "Invalid presentation kind")
        assert(isPresentationKey(spec.Presentation.EnemyId), "Invalid presentation source")
        presentation = table.freeze({
            Kind = spec.Presentation.Kind,
            EnemyId = spec.Presentation.EnemyId
        })
    end
    local areas = {}
    for _, area in spec.Areas do
        table.insert(areas, Geometry.Normalize(area))
    end
    local now = self.Context.Now()
    assert(Geometry.IsFinite(now), "Invalid attack clock")
    self.Sequence += 1
    local id = (self.Prefix or "Attack") .. ":" .. self.Sequence
    local record = {
        Id = id,
        Areas = table.freeze(areas),
        StartTime = now,
        ImpactTime = now + spec.Windup,
        EndTime = now + spec.Windup + visualDuration,
        Presentation = presentation,
        Label = string.sub(tostring(spec.Label or "DANGER"), 1, 40),
        Theme = spec.Theme or "Danger",
        State = "Warning",
        TargetId = spec.TargetId,
        Color = spec.Color
    }
    self.Active[id] = {
        Data = record,
        Targets = table.clone(spec.Targets),
        OnHit = spec.OnHit,
        OnImpact = spec.OnImpact,
        IsValid = spec.IsValid,
        OnCancel = spec.OnCancel,
        Resolved = {}
    }
    self.Count += 1
    if self.Game then
        self:SyncClock()
    end
    self:_Publish(id, record)
    return id
end

-- Remove one attack and notify its cancellation handler.
function Attack:Cancel(id, reason)
    local entry = self.Active[id]
    if not entry then
        return false
    end
    self.Active[id] = nil
    self.Count -= 1
    self:_Publish(id, nil)
    if entry.OnCancel then
        local ok, err = pcall(entry.OnCancel, reason or "Cancelled")
        if not ok then
            warn("Telegraph cancellation: " .. tostring(err))
        end
    end
    return true
end

-- Cancel a stable snapshot so handlers may remove other attacks.
function Attack:CancelAll(reason)
    for id in table.clone(self.Active) do
        self:Cancel(id, reason)
    end
end

-- Resolve each target once at impact, then retire completed visuals.
function Attack:Step()
    if self.Destroyed then
        return
    end
    if not self.Context.IsActive() then
        self:CancelAll("MatchEnded")
        return
    end
    local now = self.Context.Now()
    for id, entry in table.clone(self.Active) do
        if self.Active[id] ~= entry then
            continue
        end
        local valid, result = true, true
        if entry.IsValid then
            valid, result = pcall(entry.IsValid)
        end
        if not valid or not result then
            self:Cancel(id, "SourceGone")
            continue
        end
        local data = entry.Data
        if data.State == "Warning" and now >= data.ImpactTime then
            -- Mark first, before callbacks can re-enter Step or cancel another attack.
            data = table.clone(data)
            data.State = "Impact"
            entry.Data = data
            self:_Publish(id, data)
            local ok, err = pcall(function()
                if entry.OnImpact then
                    entry.OnImpact(id)
                end
                if not entry.OnHit or self.Active[id] ~= entry or not self.Context.IsActive() then
                    return
                end
                for _, target in self.Context.GetTargets(entry.Targets) do
                    if self.Active[id] ~= entry or not self.Context.IsActive() then
                        break
                    end
                    if entry.Resolved[target.Key] or not self.Context.IsValidTarget(target) then
                        continue
                    end
                    for _, area in data.Areas do
                        if Geometry.Contains(area, target.Position, target.Padding) then
                            entry.Resolved[target.Key] = true
                            local hitOK, hitError = pcall(entry.OnHit, target, id)
                            if not hitOK then
                                warn("Telegraph hit: " .. tostring(hitError))
                            end
                            break
                        end
                    end
                end
            end)
            if not ok then
                warn("Telegraph impact: " .. tostring(err))
                self:Cancel(id, "EffectError")
            end
        end
        if self.Active[id] == entry and now >= data.EndTime then
            -- Normal completion does not invoke cancellation handlers.
            self.Active[id] = nil
            self.Count -= 1
            self:_Publish(id, nil)
        end
    end
end

-- Disconnect the scheduler and cancel all remaining attacks.
function Attack:Destroy()
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    if self.Heartbeat then
        self.Heartbeat:Disconnect()
    end
    if self.ClockConnection then
        self.ClockConnection:Disconnect()
    end
    self:CancelAll("Destroyed")
end

return Attack
