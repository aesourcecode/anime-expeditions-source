--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EmitDispatch: the one emit behind the Emit button and AutoEmit (Trails included, PEs with
    EmitDelay / EmitDuration, transformed items through Part:AbsoluteEmit).
    (deps) -> { doEmitOnce(validParents, pes, trails, beams) -> longest emit time }
    AutoEmit waits that time plus AutoEmitDelay between cycles.
]]

local Duration = require(script.Parent.Modules.Part.Duration)
local EngineAttr = require(script.Parent.Modules.Part.EngineAttr)
local ParticlesMod = require(script.Parent.Modules.Part.Particles)

return function(deps)
    local Part = deps.Part
    local Utility = deps.Utility
    local isPECoveredByParents = deps.isPECoveredByParents

    -- Text typed into a native emitter's attribute counts as a number, as in
    -- Particles.fireEmitter.
    local function numberOf(value, default)
        return tonumber(value) or default
    end

    -- Trails store EmitDuration as a "min,max" text range; transformed items store a
    -- number.
    local function resolveDuration(raw)
        if raw == nil then
            return 0
        end
        if typeof(raw) == "number" then
            return raw
        end
        local v = Utility.parseCSV(tostring(raw), 1)
        if not v then
            return 0
        end
        if #v >= 2 then
            return math.max(v[1], v[2])
        end
        if #v == 1 then
            return v[1]
        end
        return 0
    end

    -- The latest finish time (seconds from the cycle start) of an item and its
    -- transformed, PE and Trail descendants; a child's delay adds to its parents'
    -- (accumDelay). An item that does not fire (EmitCount and EmitDuration both <= 0, as
    -- in Particle:EnableEmit) adds nothing.
    local function descendantMaxEmitTime(item, accumDelay)
        local d, dur = 0, 0
        local fires = false
        local isTransformed = item:GetAttribute("Transformed")
        if isTransformed then
            -- The whole clone lifecycle, not just the emission window.
            local info = Duration.computeItemLifecycle(item)
            if info then
                d = info.emitDelay
                dur = info.emitDur + info.lifecycle
                fires = not info.infinite
                if info.infinite then
                    dur = 0
                end
            else
                d = 0
                dur = 0
                fires = false
            end
        elseif item:IsA("ParticleEmitter") then
            d = numberOf(item:GetAttribute("EmitDelay"), 0)
            dur = resolveDuration(item:GetAttribute("EmitDuration"))
            local count = numberOf(item:GetAttribute("EmitCount"), 1)
            fires = (count > 0) or (dur > 0)
            -- A particle's Lifetime runs past the emission window.
            if fires then
                local life = item.Lifetime
                if typeof(life) == "NumberRange" then
                    dur = dur + life.Max
                end
            end
        elseif item:IsA("Trail") then
            d = numberOf(item:GetAttribute("EmitDelay"), 0)
            dur = resolveDuration(item:GetAttribute("EmitDuration"))
            -- A Trail fires only with a duration; no EmitCount default applies.
            fires = dur > 0
            if fires then
                dur = dur + (item.Lifetime or 0)
            end
        end
        -- EnableEmit returns at once for these, so their descendants never fire either.
        if isTransformed and not fires then
            return 0
        end
        local myFinish = fires and (accumDelay + d + dur) or 0
        local maxChild = 0
        local childAccum = accumDelay + (fires and d or 0)
        for _, child in ipairs(item:GetChildren()) do
            -- The RenderTemplate's raw PEs and Trails fire with each clone and do not set
            -- the cycle, but its transformed descendants emit per clone and do.
            if child.Name == "RenderTemplate" then
                for _, desc in ipairs(child:GetDescendants()) do
                    if desc:GetAttribute("Transformed") then
                        local sub = descendantMaxEmitTime(desc, childAccum)
                        if sub > maxChild then
                            maxChild = sub
                        end
                    end
                end
                continue
            end
            local sub = descendantMaxEmitTime(child, childAccum)
            if sub > maxChild then
                maxChild = sub
            end
        end
        if myFinish > maxChild then
            return myFinish
        end
        return maxChild
    end

    local function doEmitOnce(validParents, pesList, trailsList, beamsList)
        local maxEmitTime = 0
        -- An item whose ancestor is also listed is emitted by that ancestor.
        for _, v in pairs(validParents) do
            local dominated = false
            for _, o in pairs(validParents) do
                if v ~= o and v:IsDescendantOf(o) then
                    dominated = true
                    break
                end
            end
            if not dominated then
                Part:AbsoluteEmit(v)
                local subFinish = descendantMaxEmitTime(v, 0)
                if subFinish > maxEmitTime then
                    maxEmitTime = subFinish
                end
            end
        end
        for _, pe in ipairs(pesList) do
            if not isPECoveredByParents(pe, validParents) then
                local count = numberOf(pe:GetAttribute("EmitCount"), 1)
                local emitDelay = numberOf(pe:GetAttribute("EmitDelay"), 0)
                local emitDuration = numberOf(pe:GetAttribute("EmitDuration"), 0)
                if count > 0 or emitDuration > 0 then
                    -- The runtime's one firing path: delay, count, duration and EmitMode.
                    ParticlesMod.fireEmitter(pe)
                    local life = pe.Lifetime
                    local lifeMax = (typeof(life) == "NumberRange" and life.Max) or 0
                    local finish = emitDelay + emitDuration + lifeMax
                    if finish > maxEmitTime then
                        maxEmitTime = finish
                    end
                end
            end
        end
        for _, trail in ipairs(trailsList) do
            -- Already fired by a transformed parent in this dispatch.
            if isPECoveredByParents(trail, validParents) then
                continue
            end
            local tDelay = numberOf(trail:GetAttribute("EmitDelay"), 0)
            local tDur = resolveDuration(trail:GetAttribute("EmitDuration"))
            if tDur > 0 then
                task.delay(tDelay, function()
                    if not (trail and trail.Parent) then
                        return
                    end
                    EngineAttr.writeProp(trail, "Enabled", true)
                    task.delay(tDur, function()
                        if trail and trail.Parent then
                            EngineAttr.writeProp(trail, "Enabled", false)
                        end
                    end)
                end)
                local finish = tDelay + tDur + (trail.Lifetime or 0)
                if finish > maxEmitTime then
                    maxEmitTime = finish
                end
            end
        end
        -- BeamNative (directAccess) emits as a Trail does: no duration, no emit.
        for _, beam in ipairs(beamsList or {}) do
            if isPECoveredByParents(beam, validParents) then
                continue
            end
            local bDelay = numberOf(beam:GetAttribute("EmitDelay"), 0)
            local bDur = numberOf(beam:GetAttribute("EmitDuration"), 0)
            if bDur > 0 then
                task.delay(bDelay, function()
                    if not (beam and beam.Parent) then
                        return
                    end
                    EngineAttr.writeProp(beam, "Enabled", true)
                    task.delay(bDur, function()
                        if beam and beam.Parent then
                            EngineAttr.writeProp(beam, "Enabled", false)
                        end
                    end)
                end)
                if bDelay + bDur > maxEmitTime then
                    maxEmitTime = bDelay + bDur
                end
            end
        end
        return maxEmitTime
    end

    return { doEmitOnce = doEmitOnce }
end
