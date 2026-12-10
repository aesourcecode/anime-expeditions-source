-- Presentation consumes server snapshots; it never requests or decides hits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Presentation = {}
Presentation.__index = Presentation

local Config = require(ReplicatedStorage.Shared.CthulhuRules).Presentation
local profiles = Config.Profiles

-- Own Cthulhu animation tracks and impact effects for one match.
function Presentation.new(parent)
    return setmetatable({ Parent = parent, Views = {}, Animations = {} }, Presentation)
end

local function destroyView(view)
    if view.Clock then
        view.Clock:Destroy()
    end
    view.Root:Destroy()
end

local function stopAnimation(state)
    if state.Track then
        state.Track:Stop(0)
        state.Track:Destroy()
    end
    -- A live idle supplies the next pose; forcing rest here causes a visible snap. Keep
    -- the neutral fallback for rigs whose idle is absent or still loading.
    if state.Model and state.Model.Parent and state.Model:GetAttribute("CthulhuIdleActive") ~= true then
        for _, bone in state.Model:GetDescendants() do
            if bone:IsA("Bone") then
                local rest = bone:GetAttribute("CthulhuRestTransform")
                if typeof(rest) == "CFrame" then
                    bone.Transform = rest
                end
            end
        end
    end
end

-- Release effects and let an active idle supply the next pose.
function Presentation:Clear()
    for id, view in self.Views do
        destroyView(view)
        self.Views[id] = nil
    end
    for id, state in self.Animations do
        stopAnimation(state)
        self.Animations[id] = nil
    end
end

-- Release presentation resources when the match view ends.
function Presentation:Destroy()
    self:Clear()
end

-- Clone authored particles and advance them on the match clock.
function Presentation:SpawnEffect(view, template, cframe, scale)
    local effect = template:Clone()
    effect:ScaleTo(scale)
    effect:PivotTo(cframe)
    effect.Parent = view.Root
    for _, emitter in effect:GetDescendants() do
        if emitter:IsA("ParticleEmitter") then
            table.insert(view.Particles, {
                Emitter = emitter,
                Rate = emitter.Rate,
                Start = tonumber(emitter:GetAttribute("TimeScale_Start")) or emitter.TimeScale,
                Finish = tonumber(emitter:GetAttribute("TimeScale_End")) or emitter.TimeScale,
                Duration = tonumber(emitter:GetAttribute("TimeScale_Duration")) or 0,
                Delay = tonumber(emitter:GetAttribute("EmitDelay")) or 0
            })
        end
    end
    -- The native helper owns authored burst counts, delays and enabled durations.
    view.Clock:Emit(effect)
end

-- Seek the authored clip across warning, impact and recovery.
function Presentation:UpdateAnimation(enemyId, data, now)
    local model = Nodes.GET_ENEMY_MODEL:InvokeSelf(enemyId)
    local profile = profiles[data.Presentation.Kind]
    local position = if now < data.ImpactTime
        then math.clamp((now - data.StartTime) / (data.ImpactTime - data.StartTime), 0, 1) * profile.Impact
        else profile.Impact + now - data.ImpactTime
    local state = self.Animations[enemyId]
    if state and (state.Id ~= data.Id or state.Model ~= model) then
        stopAnimation(state)
        self.Animations[enemyId] = nil
        state = nil
    end
    if not model or position >= profile.Length then
        if state then
            stopAnimation(state)
            self.Animations[enemyId] = nil
        end
        return
    end
    if not state then
        local folder = model:FindFirstChild("Animations")
        local animation = folder and folder:FindFirstChild(profile.Animation)
        -- Empty slots deliberately remain disabled until published IDs are supplied.
        if not animation or not animation:IsA("Animation") or animation.AnimationId == "" then
            return
        end
        local ok, track = pcall(function()
            return Utils:PlayAnimation(model, animation, Enum.AnimationPriority.Action4, false, true, true)
        end)
        state = { Id = data.Id, Model = model, Track = ok and track or nil }
        self.Animations[enemyId] = state
        if not state.Track then
            return
        end
        state.Track:Play(0, 1, 0)
    end
    if state.Track and state.Track.Length > 0 then
        -- Seeking the replicated match clock handles pause, speed and late subscribers.
        state.Track:AdjustSpeed(0)
        state.Track.TimePosition = math.min(position, state.Track.Length - 0.001)
    end
end

-- Apply Cthulhu snapshots and skip bursts a late subscriber has missed.
function Presentation:Update(attacks, now, speed)
    local templates = ReplicatedStorage.Assets.VisualEffects.OtherVFX:FindFirstChild("Cthulhu")
    local latest = {}
    for id, view in self.Views do
        if not attacks[id] or now >= attacks[id].EndTime then
            destroyView(view)
            self.Views[id] = nil
        end
    end
    for id, data in attacks do
        local info = data.Presentation
        local profile = info and profiles[info.Kind]
        if not profile or now >= data.EndTime then
            continue
        end
        local enemyId = info.EnemyId
        local previous = latest[enemyId]
        if
            not previous
            or data.StartTime > previous.StartTime
            or (data.StartTime == previous.StartTime and data.ImpactTime > previous.ImpactTime)
        then
            latest[enemyId] = data
        end
        local view = self.Views[id]
        if not view then
            local root = Instance.new("Folder")
            root.Name = "CthulhuPresentation_" .. id
            root.Parent = self.Parent
            view = { Root = root, Particles = {} }
            self.Views[id] = view
        end
        if data.State == "Impact" and not view.Emitted then
            view.Emitted = true
            -- Joining after the burst should not replay an old explosion.
            if templates and now - data.ImpactTime <= Config.BurstMaxAge then
                view.Clock = TimeManager.new(speed)
                local model = Nodes.GET_ENEMY_MODEL:InvokeSelf(enemyId)
                local template = templates:FindFirstChild(profile.Effect)
                if model and template then
                    self:SpawnEffect(view, template, model:GetPivot(), model:GetScale())
                end
                if profile.AreaEffect then
                    local stomp = templates:FindFirstChild(profile.AreaEffect)
                    if stomp then
                        for _, area in data.Areas do
                            self:SpawnEffect(
                                view,
                                stomp,
                                area.CFrame,
                                math.min(profile.MaxAreaScale, area.Radius / profile.AreaEffectRadius)
                            )
                        end
                    end
                end
                view.Root:SetAttribute("ImpactTime", data.ImpactTime)
            end
        end
        if view.Clock then
            if view.Clock.Speed ~= speed then
                view.Clock:SetSpeed(speed)
            end
            for _, particle in view.Particles do
                local age = math.max(0, now - data.ImpactTime - particle.Delay)
                local alpha = if particle.Duration > 0 then math.clamp(age / particle.Duration, 0, 1) else 1
                particle.Emitter.TimeScale =
                    math.clamp((particle.Start + (particle.Finish - particle.Start) * alpha) * speed, 0, 1)
                particle.Emitter.Rate = particle.Rate * speed
            end
        end
    end
    for enemyId, state in self.Animations do
        if not latest[enemyId] then
            stopAnimation(state)
            self.Animations[enemyId] = nil
        end
    end
    for enemyId, data in latest do
        self:UpdateAnimation(enemyId, data, now)
    end
end

return Presentation
