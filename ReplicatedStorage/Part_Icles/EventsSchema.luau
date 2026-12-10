--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    EventsSchema  -  reads, writes and repairs an item's Events tree:
    PartIcleProperties/Events/<event Configuration>/{EmitTarget, Module}, with Enabled, EmitMode,
    ScriptEnabled and ChainDepthLimit as attributes. Trail has none.
]]

local TypeRegistry = require(script.Parent.TypeRegistry)
local HitFilter = require(script.Parent.HitFilter)

local EventsSchema = {}

local EVENTS_FOLDER_NAME = "Events"
local EVENT_NAMES = { "OnEmit", "OnDeath", "OnDestruction", "OnHit" }
EventsSchema.EVENT_NAMES = EVENT_NAMES
EventsSchema.EVENTS_FOLDER_NAME = EVENTS_FOLDER_NAME

local EMIT_MODES = { AtPosition = true, AtSource = true, AtTarget = true, AtCFrame = true }
EventsSchema.EMIT_MODES = EMIT_MODES

-- The hint under the Mode dropdown, per mode.
EventsSchema.EMIT_MODE_HINTS = {
    AtPosition = "Spawns where the event happened (emit, death or hit point).",
    AtSource = "Spawns at the source emitter's current position.",
    AtTarget = "Spawns at the target's own authored placement.",
    AtCFrame = "Spawns at the event position and rotation."
}

-- OnHit Collision: Off (pass-through) / Kill (snap+destroy) / Stop (freeze) / Bounce
-- (reflect).
local COLLISION_MODES = { Off = true, Kill = true, Stop = true, Bounce = true }
EventsSchema.COLLISION_MODES = COLLISION_MODES

local function clampDepthValue(v)
    local n = tonumber(v)
    if not n then
        return 4
    end
    return math.clamp(math.floor(n), 1, 32)
end

local function safeEmitMode(v)
    if type(v) == "string" and EMIT_MODES[v] then
        return v
    end
    return "AtPosition"
end

local function safeCollisionMode(v)
    if type(v) == "string" and COLLISION_MODES[v] then
        return v
    end
    return "Off"
end

local function clampUnit(v, lo, hi, default)
    local n = tonumber(v)
    if not n then
        return default
    end
    if n < lo then
        return lo
    end
    if n > hi then
        return hi
    end
    return n
end

EventsSchema.clampChainDepth = clampDepthValue
EventsSchema.safeEmitMode = safeEmitMode
EventsSchema.safeCollisionMode = safeCollisionMode
EventsSchema.clampUnit = clampUnit

-- The events each type offers. OnDestruction only where Events.getWorldCF finds an
-- origin.
local VALID_PER_TYPE = {
    Part = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = true },
    Beam = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Attachment = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = true },
    Model = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = true },
    PointLight = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Sound = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Highlight = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    TrailEmitter = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Atmosphere = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Blur = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Bloom = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    ColorCorrection = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    ImageLabel = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    -- Lightning OnHit: Seek mode only, at each strike point found.
    Lightning = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = true },
    CameraShake = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    -- Rocks OnHit: once a burst, at the first chunk's contact; physics does the bouncing.
    Rocks = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = true },
    Rope = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false },
    Distortion = { OnEmit = true, OnDeath = true, OnDestruction = true, OnHit = false }
}

-- Off by default, so making an event does not arm it.
local DEFAULT_ATTRS = {
    Enabled = false,
    EmitMode = "AtPosition",
    ScriptEnabled = false,
    ChainDepthLimit = 4,
    Collision = "Off",
    -- 0..1 each: restitution along the normal, damping along the surface, spin from the
    -- slide.
    Bounciness = 0.7,
    Friction = 0.2,
    Spin = 0.5,
    -- 0: every step. 0..0.5.
    HitCheckInterval = 0
}

-- A new Module's source: the payload reference. [==[ ]==] so its block comment does not
-- end it.
local DEFAULT_MODULE_SOURCE = [==[--[[
    Part-Icles event script.

    This function runs once every time this event happens to ONE particle.
    `payload` describes that particle and gives you functions to change it.
    The script only runs while the event's "Script" toggle is on. Errors show in
    the Output window and never stop the effect.
    Keep the last three lines: the file must return a function that takes `payload`.
]]

-- WHEN DOES THIS RUN?
--   OnEmit         the particle was just created
--   OnHit          the particle touched something (Part / Attachment / Model / Lightning / Rocks emitters only)
--   OnDeath        the particle's lifetime ran out, or something killed it
--   OnDestruction  the particle is removed for good (after its Linger time, if it has one)

-- QUICK EXAMPLE  (OnDeath: spawn a second effect only if the particle lived longer than a second)
--   return function(payload)
--       if payload.Age > 1 then
--           payload.Emit(workspace.Sparks, "AtPosition")
--       end
--   end

-- ============================================================================
--  THINGS YOU CAN READ  (plain values; changing them does nothing)
-- ============================================================================
--   In every event
--     payload.Source            the emitter you set up in the plugin (the original)
--     payload.Particle          the copy flying around right now (nil for Camera Shake / Distortion)
--     payload.WorldPosition     where the particle is, as a Vector3 (nil for screen effects)
--     payload.WorldCFrame       the same with rotation, as a CFrame (nil for screen effects)
--     payload.LifeTime          how many seconds the particle is set to live
--     payload.LifeProgress      0 = just born, 1 = about to die
--     payload.TimeRemaining     seconds left before it dies on its own
--     payload.StartTime         os.clock() at the moment it was created
--     payload.SpeedMultiplier   current speed scale (1 = normal; bounces lower it)
--     payload.ChainDepth        0 normally; 1, 2, ... when this particle was itself spawned by an event
--     payload.RenderTemplate    old name for payload.Particle
--
--   OnEmit only
--     payload.EmitPosition      same as WorldPosition
--     payload.EmitIndex         which particle of the burst this is (1 = first)
--     payload.EmitCount         how many particles the burst made (nil for a single emit)
--
--   OnHit only
--     payload.HitInstance       the part it touched (payload.Other is the same thing)
--     payload.HitPosition       the exact contact point (Vector3)
--     payload.HitNormal         the direction the surface faces at that point (Vector3, length 1)
--
--   OnDeath only
--     payload.DeathPosition     same as WorldPosition
--     payload.Age               how many seconds it really lived (less than LifeTime when killed early)
--
--   OnDestruction only
--     payload.DeathPosition     same as WorldPosition
--     payload.LingerElapsed     seconds spent in Linger before removal (0 without Linger)

-- ============================================================================
--  THINGS YOU CAN DO  (functions; they change this one particle only)
-- ============================================================================
--   Spawn and end
--     payload.Emit(target, mode)      fire another emitter from here. target = an emitter, a Folder or a
--                                     Model of emitters. mode = "AtPosition" | "AtSource" | "AtTarget" |
--                                     "AtCFrame"; leave it out to use this event's Mode dropdown
--     payload.Kill()                  remove the particle now (OnDeath does not fire for it)
--     payload.Resurrect()             cancel a Kill made earlier in this same script
--
--   Look
--     payload.SetColor(color3)        set the colour and stop the Color graph from changing it
--     payload.SetTransparency(0..1)   set the transparency and stop the Transparency graph
--     payload.SetSize(size)           set the size and stop the Size graph (Vector3; UDim2 for ImageLabel)
--     payload.SetSkipColor(true)      stop only the graph, keep the current value (false resumes it)
--     payload.SetSkipTransparency(true)
--     payload.SetSkipSize(true)       Parts only
--
--   Time
--     payload.SetLifetime(seconds)    new total lifetime, counted from birth (a tiny value = dies next frame)
--     payload.Pause(seconds)          freeze the particle for that long, then continue
--     payload.FreezeTime(true)        freeze until you call FreezeTime(false)
--
--   Motion
--     payload.Teleport(cframe)        move the particle there (Part / Attachment / Model only)
--     payload.SetVelocity(vector3)    fly in that direction at that speed; SetVelocity(nil) restores the authored speed
--     payload.SetSpeedMultiplier(n)   scale the speed (2 = twice as fast, 0.5 = half)
--     payload.AddImpulse(vector3)     give it a push (added to its velocity)
--     payload.AddSpin(vector3)        make it tumble (spin speed per axis)

-- GOOD TO KNOW
--   * The script has its own thread: task.wait() and loops are fine, but after a wait the
--     particle may already be gone.
--   * payload.Source.Parent is nil when the emitter was deleted mid-flight; check it first.
--   * In Animate mode, payload.Particle IS the original RenderTemplate: what you change stays changed.

return function(payload)
    -- your code here
end
]==]

-- The Events folder, or nil (Trail, or none made yet).
local function getConfig(item)
    if not item then
        return nil
    end
    local typeDef = TypeRegistry.getTypeFor(item)
    if not typeDef or typeDef.directAccess then
        return nil
    end
    return TypeRegistry.getConfig(item)
end

local function getTypeName(item)
    local _, typeName = TypeRegistry.getTypeFor(item)
    return typeName
end

-- - The Events folder, or nil when none is made yet (and for Trail).
function EventsSchema.read(item)
    local config = getConfig(item)
    if not config then
        return nil
    end
    local folder = config:FindFirstChild(EVENTS_FOLDER_NAME)
    if folder and folder:IsA("Folder") then
        return folder
    end
    return nil
end

-- - Whether the event applies to the item's type.
function EventsSchema.isValidForItem(item, eventName)
    local typeName = getTypeName(item)
    if not typeName then
        return false
    end
    return EventsSchema.isValidForTypeName(typeName, eventName)
end

-- - The same by type name, for the Events section, built before any item is selected.
function EventsSchema.isValidForTypeName(typeName, eventName)
    local valid = VALID_PER_TYPE[typeName]
    return valid and valid[eventName] == true or false
end

-- - Why target cannot spawn at an event's origin (AtPosition, AtSource, AtCFrame), or
--   nil.
-- - Read by Events/EmitTarget and the Events section's badge; a container qualifies when
--   a child does.
function EventsSchema.emitCapabilityReason(target)
    if not target then
        return "no target"
    end
    if target:IsA("Folder") then
        for _, child in ipairs(target:GetChildren()) do
            if EventsSchema.emitCapabilityReason(child) == nil then
                return nil
            end
        end
        return "the folder holds nothing with a position"
    end
    if target:GetAttribute("Transformed") and (target:GetAttribute("EmissionMode") or "Emit") == "Animate" then
        return "Animate-mode targets animate their own instance"
    end
    if target:IsA("BasePart") or target:IsA("Attachment") or target:IsA("Model") or target:IsA("ParticleEmitter") then
        return nil
    end
    -- A light or a sound rides a carrier at the origin (Particle._rideHost), unless Emit
    -- Into places it or the sound plays in 2D.
    if target:GetAttribute("Transformed") and (target:IsA("Light") or target:IsA("Sound")) then
        local emitInto = target:FindFirstChild("EmitParent")
        if emitInto and emitInto:IsA("ObjectValue") and emitInto.Value then
            return "it plays in its Emit Into"
        end
        local config = TypeRegistry.getConfig(target)
        if target:IsA("Sound") and config and config:GetAttribute("Local2D") == true then
            return "a 2D sound has no position"
        end
        local holder = target.Parent
        if holder and (holder:IsA("BasePart") or holder:IsA("Attachment")) then
            return nil
        end
        return target.ClassName .. " is not inside a part or an attachment"
    end
    return target.ClassName .. " has no position to move"
end

function EventsSchema.emitCapability(target)
    return EventsSchema.emitCapabilityReason(target) == nil
end

-- - The event's Configuration, or nil.
function EventsSchema.readEvent(item, eventName)
    local folder = EventsSchema.read(item)
    if not folder then
        return nil
    end
    local cfg = folder:FindFirstChild(eventName)
    if cfg and cfg:IsA("Configuration") then
        return cfg
    end
    return nil
end

-- - The enabled events as plain tables (values read now, not live Configurations), or nil
--   when
-- - there are none. An event marked ImportedUntrusted is skipped until trusted. Each: {
--   Enabled,
-- - EmitMode, ScriptEnabled, ChainDepthLimit, EmitTarget, Module (when ScriptEnabled) }.
function EventsSchema.readEnabled(item)
    local folder = EventsSchema.read(item)
    if not folder then
        return nil
    end
    local out
    for _, name in ipairs(EVENT_NAMES) do
        -- An event the type does not take is skipped, even one edited in by hand (a Beam
        -- has no CFrame).
        if not EventsSchema.isValidForItem(item, name) then
            continue
        end
        local cfg = folder:FindFirstChild(name)
        if
            cfg
            and cfg:IsA("Configuration")
            and cfg:GetAttribute("Enabled") == true
            and not cfg:GetAttribute("ImportedUntrusted")
        then
            local et = cfg:FindFirstChild("EmitTarget")
            local scriptOn = cfg:GetAttribute("ScriptEnabled") == true
            local mod = scriptOn and cfg:FindFirstChild("Module") or nil
            if mod and not mod:IsA("ModuleScript") then
                mod = nil
            end
            out = out or {}
            out[name] = {
                Enabled = true,
                EventName = name,
                EmitMode = safeEmitMode(cfg:GetAttribute("EmitMode")),
                ScriptEnabled = scriptOn,
                ChainDepthLimit = clampDepthValue(cfg:GetAttribute("ChainDepthLimit")),
                EmitTarget = et and et:IsA("ObjectValue") and et.Value or nil,
                Module = mod,
                -- Read by OnHit only.
                Collision = safeCollisionMode(cfg:GetAttribute("Collision")),
                Bounciness = clampUnit(cfg:GetAttribute("Bounciness"), 0, 1, 0.7),
                Friction = clampUnit(cfg:GetAttribute("Friction"), 0, 1, 0.2),
                Spin = clampUnit(cfg:GetAttribute("Spin"), 0, 2, 0.5),
                HitCheckInterval = clampUnit(cfg:GetAttribute("HitCheckInterval"), 0, 0.5, 0)
            }
        end
    end
    return out
end

-- - The Events folder, made when missing.
function EventsSchema.ensure(item)
    local config = getConfig(item)
    if not config then
        return nil
    end
    local folder = config:FindFirstChild(EVENTS_FOLDER_NAME)
    if folder and folder:IsA("Folder") then
        return folder
    end
    -- Something else of that name is taken out (never destroyed: undo would lose it).
    if folder then
        folder.Parent = nil
    end
    folder = Instance.new("Folder")
    folder.Name = EVENTS_FOLDER_NAME
    folder.Parent = config
    return folder
end

-- - The event's Configuration, made with its defaults and Module when missing; nil where
--   the type
-- - does not take the event.
function EventsSchema.ensureEvent(item, eventName)
    if not EventsSchema.isValidForItem(item, eventName) then
        return nil
    end
    local folder = EventsSchema.ensure(item)
    if not folder then
        return nil
    end
    local cfg = folder:FindFirstChild(eventName)
    if cfg and cfg:IsA("Configuration") then
        return cfg
    end
    if cfg then
        cfg.Parent = nil
    end
    cfg = Instance.new("Configuration")
    cfg.Name = eventName
    for attrName, attrVal in pairs(DEFAULT_ATTRS) do
        cfg:SetAttribute(attrName, attrVal)
    end
    local emitTarget = Instance.new("ObjectValue")
    emitTarget.Name = "EmitTarget"
    emitTarget.Value = nil
    emitTarget.Parent = cfg
    local moduleScript = Instance.new("ModuleScript")
    moduleScript.Name = "Module"
    moduleScript.Source = DEFAULT_MODULE_SOURCE
    moduleScript.Parent = cfg
    cfg.Parent = folder
    return cfg
end

-- - Switches an event; switching off keeps its Configuration and Module.
function EventsSchema.setEnabled(item, eventName, enabled)
    if enabled then
        local cfg = EventsSchema.ensureEvent(item, eventName)
        if not cfg then
            return nil
        end
        cfg:SetAttribute("Enabled", true)
        -- Never trusts: only trustEvent / trustAllEvents clear ImportedUntrusted.
        return cfg
    end
    local cfg = EventsSchema.readEvent(item, eventName)
    if not cfg then
        return nil
    end
    cfg:SetAttribute("Enabled", false)
    return cfg
end

-- - Trusts one event (clears ImportedUntrusted) once the user has read its Module.
function EventsSchema.trustEvent(item, eventName)
    local cfg = EventsSchema.readEvent(item, eventName)
    if not cfg then
        return false
    end
    if cfg:GetAttribute("ImportedUntrusted") then
        cfg:SetAttribute("ImportedUntrusted", nil)
        return true
    end
    return false
end

-- - Trusts every event of the item (the Inventory's Trust Asset); the caller confirms
--   first.
function EventsSchema.trustAllEvents(item)
    local folder = EventsSchema.read(item)
    if not folder then
        return false
    end
    local cleared = false
    for _, cfg in ipairs(folder:GetChildren()) do
        if cfg:IsA("Configuration") and cfg:GetAttribute("ImportedUntrusted") then
            cfg:SetAttribute("ImportedUntrusted", nil)
            cleared = true
        end
    end
    return cleared
end

-- - Marks every event of an imported item untrusted and off: its Module may run anything.
--   Only
-- - trustEvent / trustAllEvents clear the mark.
function EventsSchema.stampImportedUntrusted(item)
    local folder = EventsSchema.read(item)
    if not folder then
        return false
    end
    local stamped = false
    for _, cfg in ipairs(folder:GetChildren()) do
        if cfg:IsA("Configuration") then
            cfg:SetAttribute("ImportedUntrusted", true)
            cfg:SetAttribute("Enabled", false)
            stamped = true
        end
    end
    return stamped
end

-- - Removes the event's Configuration and its Module source (Reset Event); the caller
--   confirms.
-- - True when something went.
function EventsSchema.deleteEvent(item, eventName)
    local cfg = EventsSchema.readEvent(item, eventName)
    if not cfg then
        return false
    end
    cfg.Parent = nil
    -- An empty folder goes too: no folder means no events made.
    local folder = EventsSchema.read(item)
    if folder and #folder:GetChildren() == 0 then
        folder.Parent = nil
    end
    return true
end

-- - Repairs the tree (Migrate.fix): unknown and inapplicable events go, defaults and the
--   EmitTarget
-- - and Module children are filled in, values clamped, an old per-event CollisionGroup /
-- - ExcludeList moves to HitFilter, stray compiled copies go. True on a change.
function EventsSchema.sanitize(item)
    local folder = EventsSchema.read(item)
    if not folder then
        return false
    end
    local changed = false
    local validSet = {}
    for _, n in ipairs(EVENT_NAMES) do
        validSet[n] = true
    end
    for _, child in ipairs(folder:GetChildren()) do
        -- Anything but a known event's Configuration goes.
        if not (child:IsA("Configuration") and validSet[child.Name]) then
            child.Parent = nil
            changed = true
        elseif not EventsSchema.isValidForItem(item, child.Name) then
            -- A known event this type does not take.
            child.Parent = nil
            changed = true
        else
            for attrName, defaultVal in pairs(DEFAULT_ATTRS) do
                if child:GetAttribute(attrName) == nil then
                    child:SetAttribute(attrName, defaultVal)
                    changed = true
                end
            end
            -- 1..32; anything else becomes 4.
            local depth = child:GetAttribute("ChainDepthLimit")
            local clamped = clampDepthValue(depth)
            if depth ~= clamped then
                child:SetAttribute("ChainDepthLimit", clamped)
                changed = true
            end
            -- An unknown mode becomes AtPosition.
            local mode = child:GetAttribute("EmitMode")
            local safe = safeEmitMode(mode)
            if mode ~= safe then
                child:SetAttribute("EmitMode", safe)
                changed = true
            end
            -- An unknown collision becomes Off.
            local cmode = child:GetAttribute("Collision")
            local csafe = safeCollisionMode(cmode)
            if cmode ~= csafe then
                child:SetAttribute("Collision", csafe)
                changed = true
            end
            -- Clamped, and filled in when missing.
            local physicsRows = {
                { name = "Bounciness", lo = 0, hi = 1, default = 0.7 },
                { name = "Friction", lo = 0, hi = 1, default = 0.2 },
                { name = "Spin", lo = 0, hi = 2, default = 0.5 },
                { name = "HitCheckInterval", lo = 0, hi = 0.5, default = 0 }
            }
            for _, row in ipairs(physicsRows) do
                local raw = child:GetAttribute(row.name)
                local clamped = clampUnit(raw, row.lo, row.hi, row.default)
                if raw ~= clamped then
                    child:SetAttribute(row.name, clamped)
                    changed = true
                end
            end
            if HitFilter.migrateFromEvent(item, child) then
                changed = true
            end
            local et = child:FindFirstChild("EmitTarget")
            if not et or not et:IsA("ObjectValue") then
                if et then
                    et.Parent = nil
                end
                et = Instance.new("ObjectValue")
                et.Name = "EmitTarget"
                et.Parent = child
                changed = true
            end
            local mod = child:FindFirstChild("Module")
            if not mod or not mod:IsA("ModuleScript") then
                if mod then
                    mod.Parent = nil
                end
                mod = Instance.new("ModuleScript")
                mod.Name = "Module"
                mod.Source = DEFAULT_MODULE_SOURCE
                mod.Parent = child
                changed = true
            end
            -- Stray compiled copies.
            for _, sub in ipairs(child:GetChildren()) do
                if sub.Name == "_CompiledEventModule" then
                    sub.Parent = nil
                    changed = true
                end
            end
        end
    end
    if #folder:GetChildren() == 0 then
        folder.Parent = nil
        changed = true
    end
    return changed
end

-- - The Events tree as a plain table (the clipboard), or nil. ImportedUntrusted travels
--   with it,
-- - so a paste never trusts by accident. EmitTargetPresent tells "no target" from "not
--   copied".
function EventsSchema.snapshot(item)
    local folder = EventsSchema.read(item)
    if not folder then
        return nil
    end
    local snap
    for _, name in ipairs(EVENT_NAMES) do
        local cfg = folder:FindFirstChild(name)
        if cfg and cfg:IsA("Configuration") then
            snap = snap or {}
            local entry = {
                Enabled = cfg:GetAttribute("Enabled"),
                EmitMode = cfg:GetAttribute("EmitMode"),
                ScriptEnabled = cfg:GetAttribute("ScriptEnabled"),
                ChainDepthLimit = cfg:GetAttribute("ChainDepthLimit"),
                Collision = cfg:GetAttribute("Collision"),
                Bounciness = cfg:GetAttribute("Bounciness"),
                Friction = cfg:GetAttribute("Friction"),
                Spin = cfg:GetAttribute("Spin"),
                HitCheckInterval = cfg:GetAttribute("HitCheckInterval"),
                ImportedUntrusted = cfg:GetAttribute("ImportedUntrusted") == true
            }
            local et = cfg:FindFirstChild("EmitTarget")
            -- The live target for a paste in this session; FullName for a message
            -- elsewhere.
            if et and et:IsA("ObjectValue") then
                entry.EmitTargetPresent = true
                entry.EmitTargetValue = et.Value
                entry.EmitTargetPath = et.Value and et.Value:GetFullName() or nil
            end
            local mod = cfg:FindFirstChild("Module")
            if mod and mod:IsA("ModuleScript") then
                entry.ModuleSource = mod.Source
            end
            snap[name] = entry
        end
    end
    return snap
end

-- - Writes a snapshot onto an item: events the type does not take are dropped, existing
--   ones
-- - updated, missing ones made.
function EventsSchema.apply(item, snap)
    if not snap then
        return false
    end
    local applied = false
    for name, entry in pairs(snap) do
        if EventsSchema.isValidForItem(item, name) then
            local cfg = EventsSchema.ensureEvent(item, name)
            if cfg then
                if entry.Enabled ~= nil then
                    cfg:SetAttribute("Enabled", entry.Enabled == true)
                end
                if entry.EmitMode ~= nil then
                    cfg:SetAttribute("EmitMode", safeEmitMode(entry.EmitMode))
                end
                if entry.ScriptEnabled ~= nil then
                    cfg:SetAttribute("ScriptEnabled", entry.ScriptEnabled == true)
                end
                if entry.ChainDepthLimit ~= nil then
                    cfg:SetAttribute("ChainDepthLimit", clampDepthValue(entry.ChainDepthLimit))
                end
                if entry.Collision ~= nil then
                    cfg:SetAttribute("Collision", safeCollisionMode(entry.Collision))
                end
                if entry.Bounciness ~= nil then
                    cfg:SetAttribute("Bounciness", clampUnit(entry.Bounciness, 0, 1, 0.7))
                end
                if entry.Friction ~= nil then
                    cfg:SetAttribute("Friction", clampUnit(entry.Friction, 0, 1, 0.2))
                end
                if entry.Spin ~= nil then
                    cfg:SetAttribute("Spin", clampUnit(entry.Spin, 0, 2, 0.5))
                end
                if entry.HitCheckInterval ~= nil then
                    cfg:SetAttribute("HitCheckInterval", clampUnit(entry.HitCheckInterval, 0, 0.5, 0))
                end
                -- An untrusted source stays untrusted; a trusted one, pasted by the user,
                -- clears the mark.
                if entry.ImportedUntrusted == true then
                    cfg:SetAttribute("ImportedUntrusted", true)
                else
                    cfg:SetAttribute("ImportedUntrusted", nil)
                end
                local et = cfg:FindFirstChild("EmitTarget")
                if et and et:IsA("ObjectValue") and entry.EmitTargetPresent then
                    -- Written even when nil, so a paste clears a stale target.
                    et.Value = entry.EmitTargetValue
                end
                local mod = cfg:FindFirstChild("Module")
                if mod and mod:IsA("ModuleScript") and entry.ModuleSource ~= nil then
                    mod.Source = entry.ModuleSource
                end
                applied = true
            end
        end
    end
    return applied
end

return EventsSchema
