--[[
    ClockTime  -  the shared helpers behind a clock scale (ClockScale.luau): a speed multiplier
    an outside clock puts on an item, on top of whatever the item is authored to do.
      ClockTime.ATTR                       "_clockScale", the attribute that holds it (nil = 1)
      ClockTime.get(inst) -> number?       the scale on an instance, nil without one
      ClockTime.of(inst) -> number         the same, 1 without one (and for a nil instance)
      ClockTime.ts(pData, ts) -> number    a particle's effective timescale times its clock scale
      ClockTime.advance(pData, dt)         slides StartTime so real-time reads ((now - StartTime)
                                           / LifeTime, graphFinished, Age) run on the clock
      ClockTime.heldFor(pData, waited)     real seconds of `waited` the particle's clock held back
      ClockTime.delay(inst, seconds, fn)   task.delay on `inst`'s clock, read every frame, so a
                                           scale set (or changed) mid-delay is honoured
      ClockTime.changed(inst)              ClockScale calls it when `inst`'s scale changes
      ClockTime.composeNative(pe)          writes a native emitter's TimeScale:
                                           (SetTimescale override or authored) x clock scale
      ClockTime.unclockedTimeScale(pe)     that TimeScale without the clock scale
      ClockTime.composeBeam(beam)          writes a native beam's TextureSpeed: its own speed x
                                           clock scale
      ClockTime.unclockedTextureSpeed(beam)   that TextureSpeed without the clock scale
      ClockTime.setTextureSpeed(beam, speed)  sets the beam's own speed, under the clock scale
    Native emitter attributes: _origTimeScale (authored, stashed once, shared with Timescale.luau),
    _tsNative (SetTimescale's override), _clockScale. Native beam attributes: _baseTextureSpeed
    (its own speed, held only while the beam has a clock scale), _clockScale. Without a clock
    scale nothing here changes what the engine did before.
]]

local RunService = game:GetService("RunService")
local EngineAttr = require(script.Parent.EngineAttr)

local ATTR = "_clockScale"

local ClockTime = {}
ClockTime.ATTR = ATTR

function ClockTime.get(inst)
    if not inst then
        return nil
    end
    return inst:GetAttribute(ATTR)
end

function ClockTime.of(inst)
    if not inst then
        return 1
    end
    return inst:GetAttribute(ATTR) or 1
end

function ClockTime.ts(pData, ts)
    local scale = pData._clockScale
    if scale then
        return ts * scale
    end
    return ts
end

function ClockTime.advance(pData, dt)
    local scale = pData._clockScale
    if scale and pData.StartTime then
        pData.StartTime += dt * (1 - scale)
    end
end

function ClockTime.heldFor(pData, waited)
    local scale = pData and pData._clockScale
    if scale then
        return waited * (1 - scale)
    end
    return 0
end

-- -- Scaled delays ---- Every delay starts as a plain task.delay, listed under its
-- instance. When that instance's scale changes, its listed delays leave task.delay for
-- the frame-stepped list, with the real time they had left. A delay started on a scaled
-- instance is frame-stepped from the start.

local waiting = {} -- [Instance] = { entry, ... } (strong; every entry leaves when it fires)
local stepped = {} -- entries counting down on their instance's clock
local heartbeat = nil

local function step(dt)
    local index = #stepped
    while index >= 1 do
        local entry = stepped[index]
        local inst = entry.inst
        -- A destroyed instance fires now: the callbacks guard on Parent themselves.
        local due = inst.Parent == nil
        if not due then
            entry.remaining -= dt * (inst:GetAttribute(ATTR) or 1)
            due = entry.remaining <= 0
        end
        if due then
            stepped[index] = stepped[#stepped]
            stepped[#stepped] = nil
            task.spawn(entry.fn)
        end
        index -= 1
    end
    if #stepped == 0 and heartbeat then
        heartbeat:Disconnect()
        heartbeat = nil
    end
end

local function stepFrom(entry)
    stepped[#stepped + 1] = entry
    if not heartbeat then
        heartbeat = RunService.Heartbeat:Connect(step)
    end
end

local function fireWaiting(entry)
    if entry.moved then
        return
    end
    local list = waiting[entry.inst]
    if list then
        for index = #list, 1, -1 do
            if list[index] == entry then
                list[index] = list[#list]
                list[#list] = nil
                break
            end
        end
        if #list == 0 then
            waiting[entry.inst] = nil
        end
    end
    entry.fn()
end

function ClockTime.delay(inst, seconds, fn)
    if not inst then
        task.delay(seconds, fn)
        return
    end
    local entry = { inst = inst, fn = fn }
    if inst:GetAttribute(ATTR) ~= nil then
        entry.remaining = seconds
        stepFrom(entry)
        return
    end
    entry.seconds = seconds
    entry.startedAt = os.clock()
    local list = waiting[inst]
    if not list then
        list = {}
        waiting[inst] = list
    end
    list[#list + 1] = entry
    task.delay(seconds, fireWaiting, entry)
end

function ClockTime.changed(inst)
    local list = waiting[inst]
    if not list then
        return
    end
    waiting[inst] = nil
    local now = os.clock()
    for _, entry in ipairs(list) do
        entry.moved = true
        entry.remaining = entry.seconds - (now - entry.startedAt)
        stepFrom(entry)
    end
end

-- -- Native ParticleEmitter TimeScale ----

function ClockTime.composeNative(pe)
    local orig = pe:GetAttribute("_origTimeScale")
    local override = pe:GetAttribute("_tsNative")
    local scale = pe:GetAttribute(ATTR)
    if orig == nil then
        if override == nil and scale == nil then
            return
        end
        orig = pe.TimeScale
        EngineAttr.write(pe, "_origTimeScale", orig)
    end
    local base = override or orig
    if scale ~= nil then
        pcall(function()
            pe.TimeScale = math.clamp(base * scale, 0, 1)
        end)
    else
        pcall(function()
            pe.TimeScale = base
        end)
    end
    -- Nothing left on it: the authored value is back and the stash goes.
    if override == nil and scale == nil then
        EngineAttr.write(pe, "_origTimeScale", nil)
    end
end

function ClockTime.unclockedTimeScale(pe)
    if pe:GetAttribute(ATTR) == nil then
        return pe.TimeScale
    end
    return pe:GetAttribute("_tsNative") or pe:GetAttribute("_origTimeScale") or pe.TimeScale
end

-- -- Native Beam TextureSpeed ----

local BEAM_BASE = "_baseTextureSpeed"

function ClockTime.composeBeam(beam)
    local scale = beam:GetAttribute(ATTR)
    local base = beam:GetAttribute(BEAM_BASE)
    if scale == nil then
        -- The clock let go: the property holds the beam's own speed again and the stash
        -- goes.
        if base == nil then
            return
        end
        pcall(function()
            beam.TextureSpeed = base
        end)
        EngineAttr.write(beam, BEAM_BASE, nil)
        return
    end
    if base == nil then
        base = beam.TextureSpeed
        EngineAttr.write(beam, BEAM_BASE, base)
    end
    pcall(function()
        beam.TextureSpeed = base * scale
    end)
end

function ClockTime.unclockedTextureSpeed(beam)
    return beam:GetAttribute(BEAM_BASE) or beam.TextureSpeed
end

function ClockTime.setTextureSpeed(beam, speed)
    local scale = beam:GetAttribute(ATTR)
    if scale == nil then
        beam.TextureSpeed = speed
        return
    end
    EngineAttr.write(beam, BEAM_BASE, speed)
    beam.TextureSpeed = speed * scale
end

return ClockTime
