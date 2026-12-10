local Particle = {}

-- The clock's Maid holds the wait, so a destroyed clock drops it instead of firing it
-- early
local function afterEmitDelay(timeManager, emitter: Instance, callback: () -> ())
    timeManager.Maid:GiveTask(timeManager:Delay(emitter:GetAttribute("EmitDelay") or 0.001, callback))
end

local function emitAfterDelay(timeManager, emitter: ParticleEmitter)
    afterEmitDelay(timeManager, emitter, function()
        timeManager:TrackParticles(emitter)
        emitter:Emit(emitter:GetAttribute("EmitCount"))
    end)
end

local function enableAfterDelay(timeManager, emitter: ParticleEmitter | Trail)
    afterEmitDelay(timeManager, emitter, function()
        if emitter:IsA("ParticleEmitter") then
            timeManager:TrackParticles(emitter)
        end
        emitter.Enabled = true
        timeManager:Wait(emitter:GetAttribute("EmitDuration"))
        emitter.Enabled = false
    end)
end

Particle.Emit = function(timeManager, part: Part)
    for i, v in part:GetDescendants() do
        if v:IsA("ParticleEmitter") then
            emitAfterDelay(timeManager, v)
        end
    end
end

Particle.EmitTrail = function(timeManager, v: Trail)
    if v:GetAttribute("EmitDuration") then
        enableAfterDelay(timeManager, v)
    end
end

Particle.EnableEmitSingle = function(timeManager, v: Instance)
    if v:IsA("Trail") then
        Particle.EmitTrail(timeManager, v)
    end
    if v:IsA("ParticleEmitter") then
        if v:GetAttribute("EmitCount") then
            emitAfterDelay(timeManager, v)
        end
        if v:GetAttribute("EmitDuration") then
            enableAfterDelay(timeManager, v)
        end
    end
end

Particle.EnableEmit = function(timeManager, part)
    for i, v in part:GetDescendants() do
        Particle.EnableEmitSingle(timeManager, v)
    end
end

Particle.EnableEmitChildrenAndRepeatForAttachments = function(timeManager, part)
    for i, v in part:GetChildren() do
        Particle.EnableEmitSingle(timeManager, v)
        if v:IsA("Attachment") then
            Particle.EnableEmitChildrenAndRepeatForAttachments(timeManager, v)
        end
    end
end
return Particle
