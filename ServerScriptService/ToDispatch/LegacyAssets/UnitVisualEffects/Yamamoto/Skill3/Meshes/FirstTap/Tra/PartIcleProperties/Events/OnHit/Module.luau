-- Part-Icles event handler. v1 supports Part / Beam / PointLight / Attachment / Model /
-- Blur / Bloom / ColorCorrection / Atmosphere / ImageLabel emitters. Trail and raw
-- ParticleEmitters are NOT supported as event sources or targets.
--
-- Receives a payload table with these fields: payload.Source -- the source emitter
-- Instance payload.Particle -- the live emitted clone payload.RenderTemplate -- alias for
-- payload.Particle (legacy) payload.WorldCFrame -- world-space CFrame of the particle
-- (nil for screen types) payload.WorldPosition -- world position of the particle (nil for
-- screen types) payload.EmitPosition -- Vector3, OnEmit only (alias for WorldPosition)
-- payload.DeathPosition -- Vector3, OnDeath / OnDestruction (alias for WorldPosition)
-- payload.LingerElapsed -- number, OnDestruction only (PartLife duration)
-- payload.HitPosition -- Vector3, OnHit only payload.HitNormal -- Vector3, OnHit only
-- payload.HitInstance -- the hit Instance, OnHit only payload.Other -- alias for
-- HitInstance payload.EmitIndex -- 1-based batch index, OnEmit only payload.Age --
-- particle age in seconds, OnDeath only payload.Emit(target, mode) -- emit helper; mode =
-- "AtPosition"|"AtSource"|"AtTarget" payload.Kill() -- destroy/disable particle;
-- Animate-mode-aware
return function(payload)
    print("yippers")
    print(payload.HitInstance.Name)
end
