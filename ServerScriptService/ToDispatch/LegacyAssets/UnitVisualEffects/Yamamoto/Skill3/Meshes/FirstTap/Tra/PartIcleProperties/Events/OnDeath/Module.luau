--[[
    Part-Icles event handler.

    Source emitters supported: Part / Beam / PointLight / Attachment / Model /
    Highlight / TrailEmitter / Blur / Bloom / ColorCorrection / Atmosphere /
    ImageLabel.

    Raw ParticleEmitters and raw Trails are NOT supported as event SOURCES (they
    have no event-binding UI). As event TARGETS they ARE supported: a raw PE
    target gets wrapped in a holder Part at the emit-position; a raw Trail target
    emits in-place (the position override is ignored).
]]
-- ============================================================================
--  READ ONLY  (data fields  -  writing has no engine effect)
-- ============================================================================
--   Shared (every event scope) payload.Source -- the source emitter Instance
--   payload.Particle, payload.RenderTemplate -- the live emitted clone (RenderTemplate is
--   a legacy alias) payload.WorldCFrame -- world-space CFrame (nil for screen types)
--   payload.WorldPosition -- world position (nil for screen types) payload.StartTime --
--   os.clock() at spawn payload.LifeTime -- configured lifetime in seconds (use
--   SetLifetime to change) payload.LifeProgress -- t in [0, 1] of life elapsed (clamped)
--   payload.TimeRemaining -- seconds until natural death (max(0, LifeTime - elapsed))
--   payload.SpeedMultiplier -- current bounce-attenuated speed scalar (1 by default)
--   payload.ChainDepth -- depth of this event in the cross-emitter chain (0 = root)
--
--   OnEmit only payload.EmitPosition -- Vector3 (alias for WorldPosition in OnEmit scope)
--   payload.EmitIndex -- 1-based batch index payload.EmitCount -- batch size when emitted
--   via burst (nil otherwise)
--
--   OnHit only payload.HitPosition -- Vector3 payload.HitNormal -- Vector3
--   payload.HitInstance, payload.Other -- the hit Instance (Other is an alias)
--
--   OnDeath only payload.DeathPosition -- Vector3 (alias for WorldPosition in OnDeath
--   scope) payload.Age -- particle age in seconds
--
--   OnDestruction only payload.DeathPosition -- Vector3 (alias for WorldPosition in
--   OnDestruction scope) payload.LingerElapsed -- seconds elapsed since linger started
--
-- ============================================================================
--  MUTATORS  (functions  -  call to change the live particle's state)
--             All mutators are available in every event scope.
-- ============================================================================
--   Emission control payload.Emit(target, mode) -- mode =
--   "AtPosition"|"AtSource"|"AtTarget"|"AtCFrame" payload.Kill() -- destroy/disable
--   particle; Animate-mode-aware payload.Resurrect() -- undo a Kill (clears
--   _killedManually + _forceDead)
--
--   Graph-channel override (auto-skip future graph writes on that channel)
--   payload.SetColor(color3) payload.SetTransparency(scalar) payload.SetSize(size) --
--   BasePart.Size (Vector3) / Model ScaleTo / ImageLabel UDim2
--
--   Graph-channel skip (manual gate; no value write) payload.SetSkipColor(bool)
--   payload.SetSkipTransparency(bool) payload.SetSkipSize(bool) -- Part only for now
--
--   Lifecycle payload.SetLifetime(seconds) -- set NEW total LifeTime; <=0.001 = instant
--   kill next frame payload.FreezeTime(bool) -- toggle effective-elapsed advance (true =
--   paused) payload.Pause(seconds) -- temporary FreezeTime; auto-clears after duration
--
--   Spatial / kinematic payload.Teleport(cframe) -- write VisualPart to a new CFrame
--   (Part/Attachment/Model only) payload.SetVelocity(vec3) -- replace BaseDirection
--   (unit) + speed override (magnitude) payload.SetSpeedMultiplier(scalar) --
--   multiplicative scalar applied per-step payload.AddSpin(vec3) -- add angular velocity
--   to pData._spinRate payload.AddImpulse(vec3) -- kick pData._accelVel
--   (acceleration-velocity accumulator)
return function(payload)
    -- your code here
end
