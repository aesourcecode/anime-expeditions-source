--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    LifecycleRelease Mixin  -  end-of-life helpers shared by Engine reclaim paths and finishAnimate:
    _fireOnDeath / _fireOnDestruction (event dispatch) and _releaseOrDestroy (pool release vs Destroy).
]]

local TypeRegistry = require(script.Parent.TypeRegistry)
local Events = require(script.Parent.Events)
local Pool = require(script.Parent.Pool)
local VisualHost = require(script.Parent.VisualHost)
local NestedScale = require(script.Parent.NestedScale)

return function(Particle)
    -- Animate pData whose VisualPart IS the source's live RenderTemplate. Every destroy
    -- path (Deactivate, cap-reject, PlayHandle / Disable sweeps) must restore it, never
    -- Destroy it.
    function Particle:_isLiveRTAnimate(pData)
        if not pData.IsAnimate then
            return false
        end
        local t = pData.Type
        return t == "Part"
            or t == "Attachment"
            or t == "Beam"
            or t == "Model"
            or t == "Highlight"
            or t == "TrailEmitter"
    end

    -- Bookkeeping every ActiveEmits removal route runs (Engine death / one-shot finish /
    -- Deactivate, Disable sweep, PlayHandle:Disable, cancelAnimation, cap-reject): flips
    -- the nested-alive flag so pending nested closures and duration loops stop. Callers
    -- still pop the entry from ActiveEmits.
    function Particle:_reclaimPData(pData)
        if pData._nestedAlive then
            pData._nestedAlive[1] = false
        end
        -- The play has ended (RollLock: a copy the pool keeps lends no spin from it).
        pData._reclaimed = true
        -- A play that keeps state outside its pData lets go of it here (Force/init: the
        -- Registry record; Reactor/HandOver: a mesh's place on the list of plays that may
        -- react).
        if pData._onReclaim then
            pData._onReclaim(pData)
        end
    end

    -- OnDeath fire helper; manual Kill suppresses unless fireOnDeath=true.
    function Particle:_fireOnDeath(pData)
        if pData.Events and pData.Events.OnDeath and (not pData._killedManually or pData._fireOnDeathOverride) then
            Events.fire(self, pData, "OnDeath", pData.EventChainCtx, nil)
        end
    end

    function Particle:_fireOnDestruction(pData, visualPart)
        if not (pData.Events and pData.Events.OnDestruction) then
            return
        end
        -- Clone-backed types need the visual still parented; VisualPart-less types
        -- (CameraShake, Distortion) resolve their origin through Events.getWorldCF
        -- instead.
        local hasOrigin = (visualPart and visualPart.Parent) or (not visualPart and Events.getWorldCF(pData) ~= nil)
        if hasOrigin then
            Events.fire(self, pData, "OnDestruction", pData.EventChainCtx, nil)
        end
    end

    -- Releases the visual to the pool when eligible, else Destroy. Animate visuals never
    -- pool, nor does a copy whose emitters a Container wrote to (pData._noPool,
    -- Container/Drive.adopt). The carrier (if any) is released only after the visual is
    -- destroyed or re-parented into the pool: destroying the carrier first would take a
    -- pooled child with it.
    function Particle:_releaseOrDestroy(pData, visualPart)
        self:_releaseVisual(pData, visualPart)
        if pData._carrier then
            VisualHost.releaseCarrier(pData._carrier)
            pData._carrier = nil
        end
    end

    function Particle:_releaseVisual(pData, visualPart)
        -- Fan-out clones (Lightning per-segment lights) always destroy, never pool. Runs
        -- before the early returns so a dead visualPart still sweeps its extras.
        if pData._extraLights then
            for _, extraLight in ipairs(pData._extraLights) do
                pcall(function()
                    extraLight:Destroy()
                end)
            end
            pData._extraLights = nil
        end
        if pData._impactDisk then
            pcall(function()
                pData._impactDisk:Destroy()
            end)
            pData._impactDisk = nil
        end
        if self:_isLiveRTAnimate(pData) then
            if pData.AnimateItem then
                self:_cancelAnimation(pData.AnimateItem)
            end
            return
        end
        if not visualPart then
            return
        end
        if not visualPart.Parent then
            return
        end
        if pData.IsAnimate or pData._noPool or not pData._sourceRT or not pData._poolKind then
            Pool.dropCloneMap(visualPart)
            pcall(function()
                visualPart:Destroy()
            end)
            return
        end
        -- A pooled copy goes back as it was copied (NestedScale: its attachments and
        -- beams).
        if pData._scaledContent then
            NestedScale.restore(pData._scaledContent)
        end
        -- Live Rate read so pool cap tracks emitter rate.
        local rate
        local source = pData._sourceItem
        if source and source.Parent then
            local cfg = TypeRegistry.getConfig(source)
            if cfg then
                rate = cfg:GetAttribute("Rate")
            end
        end
        Pool.release(visualPart, pData._sourceRT, pData._poolKind, rate)
    end
end
