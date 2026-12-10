--[[
    Container/Drive  -  the driven ParticleEmitters, Beams and Trails of ONE emitted copy of a
    Container's RenderTemplate: what each started with, and the writes a Container's graphs make.
      Drive.collect(copy) -> records
          one record per ParticleEmitter in the copy that no nested transformed item owns:
          { emitter, timing = { delay, duration, life }, base = { ... } }
      Drive.collectLines(copy) -> records
          one record per native Beam or Trail in the copy: { line, kind = "Beam" | "Trail",
          timing, base, state } and what is asked of it, as a carried record holds it. What a
          Beam or a Trail does with that is Container/Lines.
      Drive.collectCarried(renderTemplate, readLifetime) -> records, byItem
          one record per transformed item the RenderTemplate carries (the outermost ones; what
          they carry rides their own particles and shares their record). readLifetime(item) ->
          the item's Lifetime NumberRange or nil. A record holds the item's timing and what the
          Container asks of its particles right now:
            kind                                  "Beam" or "Trail" for a transformed one,
                                                  "Reactor" for a Force, else "Mesh": whose
                                                  "Apply to" it answers to
            rate, scale, timescale, brightness   multipliers (1 = nothing)
            spreadX, spreadY                      degrees added at spawn
            lightInfluence, lightEmission         added (0 = nothing)
            look, colorStamp                      the Container's colour as Colors.prepare left
                                                  it (nil without one) and a counter that goes
                                                  up whenever it changes
          The mesh code reads a record through pData._drive / emitCtx._containerDrive
          (Emit.luau, Update.luau, DecalLayers.luau, Lifecycle.luau) and never writes it.
          A transformed Beam or Trail reads it in its own update (Container/Lines.driveBeam,
          driveTrail). A Force takes its timescale for its own clock and hands the record to
          the Reactors it reaches as their time (Force/Registry: record.time), read while
          record.play is not _released. record.play is the Container's play (Container/init sets it),
          record.emitters and record.lines the native emitters, Beams and Trails adopted from
          the item's emitted copies.
      Drive.stream(record, rate, dt) -> rate, streamDt
          a carried item's Enabled stream (Lifecycle's Enable loop): its Rate times the
          Container's Rate graph, and the time that passed for it in dt real seconds, which the
          Container's Timescale runs as it runs the particles (none while frozen or reversed).
          A nil record changes nothing.
      Drive.adopt(record, carriedPlay) -> number of emitters, Beams and Trails taken
          hands the native ParticleEmitters, Beams and Trails in a carried play's emitted copy to the Container's
          play: they take its values at once, before the copy fires them, then follow the
          carried item's place on the graphs, as the Container's own emitters follow theirs.
          Nothing is taken from an Animate play (its visual is the live RenderTemplate), from
          a Container's own play (it drives its own), or once the Container's play is over.
          A play that gave emitters is marked _noPool: its copy is destroyed at release, since
          the pool would hand the written values to the next play that took the copy.
      Drive.activeGraphs(graphs) -> { [key] = graph }
          the graphs that do something: one that is its neutral value throughout (1 for a
          multiplier, 0 for an offset) is left out and its property never written
      Drive.slowestTimescale(records, graphs) -> number   for Clock.playLength
      Drive.lowestTimescale(graphs) -> number   the Timescale graph's lowest value, 1 without one
      Drive.colorGraph(sequence, mode) -> sequence or nil
          the Container's colour when it does something in that Color Mode (Container/Colors)
      Drive.apply(record, values, play)
          values: graph key -> the graph's value now, for the active graphs only.
          play (optional): its _color, ColorMode and ColorReference drive the emitter's Color,
          and its Skips keep a kind out of a property (GetDataRig: Skips.Emitter for native
          emitters, Skips[record.kind] for a line or a carried record).
      Drive.step(play, elapsed)
          moves every record to where the play's clock holds it. play: the fields Container/init
          keeps on its pData (Mode, ContainerLife, Driven, Lines, Carried, ActiveGraphs, Seeds,
          ColorGraph, ColorMode, ColorReference, _values, _color, _sampledPosition). A record
          whose position did not move is not written again. An adopted emitter whose copy is
          gone leaves its record's list.
    Mutates the emitters of the COPY. The RenderTemplate it was copied from is never written, so
    an authored emitter keeps its values whatever happens to a play.
    Engine behaviour this leans on: Size and Color are read by particles already in the air, so
    they follow; Rate and SpreadAngle only shape particles spawned after the write.
    Size and Color are sequences and a write allocates one: they are rebuilt only when the scale
    or the Container's colour has moved by a step.
]]

local Clock = require(script.Parent.Clock)
local Colors = require(script.Parent.Colors)
local Lines = require(script.Parent.Lines)
local GraphMod = require(script.Parent.Parent.Graph)
local TypeData = require(script.Parent.Parent.TypeRegistry.TypeData)
-- Clock scale (ClockScale.luau): bases leave it out, driven TimeScale writes put it back.
local ClockTime = require(script.Parent.Parent.ClockTime)

local DRIVE_GRAPHS = TypeData.ContainerDriveGraphs

-- A new Size sequence when the scale moved by this share of itself; a new Color when a
-- channel of the Container's colour moved by this much.
local SCALE_STEP = 0.005
local COLOR_STEP = 1 / 128
local NO_SKIPS = {}

local Drive = {}

local function hasTransformedAncestor(instance, root)
    local parent = instance.Parent
    while parent and parent ~= root do
        if parent:GetAttribute("Transformed") then
            return true
        end
        parent = parent.Parent
    end
    return false
end

function Drive.collect(copy)
    local records = {}
    for _, descendant in ipairs(copy:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") and not hasTransformedAncestor(descendant, copy) then
            table.insert(records, {
                emitter = descendant,
                timing = {
                    delay = math.max(tonumber(descendant:GetAttribute("EmitDelay")) or 0, 0),
                    duration = Clock.maxDuration(descendant:GetAttribute("EmitDuration")),
                    life = descendant.Lifetime.Max
                },
                base = {
                    rate = descendant.Rate,
                    size = descendant.Size,
                    timeScale = ClockTime.unclockedTimeScale(descendant),
                    brightness = descendant.Brightness,
                    color = descendant.Color,
                    spread = descendant.SpreadAngle,
                    lightInfluence = descendant.LightInfluence,
                    lightEmission = descendant.LightEmission
                }
            })
        end
    end
    return records
end

-- What a Container asks of one thing it does not write itself, or of a Beam or a Trail:
-- every value neutral until the play's first step.
local function newAsked(kind, instance, life)
    return {
        kind = kind,
        timing = {
            delay = math.max(tonumber(instance:GetAttribute("EmitDelay")) or 0, 0),
            duration = Clock.maxDuration(instance:GetAttribute("EmitDuration")),
            life = life
        },
        rate = 1,
        scale = 1,
        timescale = 1,
        brightness = 1,
        spreadX = 0,
        spreadY = 0,
        lightInfluence = 0,
        lightEmission = 0,
        look = nil,
        colorStamp = 0
    }
end

function Drive.collectLines(copy)
    local records = {}
    for _, descendant in ipairs(copy:GetDescendants()) do
        local kind = Lines.kindOf(descendant)
        if kind and not descendant:GetAttribute("Transformed") and not hasTransformedAncestor(descendant, copy) then
            local life = 0
            if kind == "Trail" then
                life = descendant.Lifetime
            end
            local record = newAsked(kind, descendant, life)
            record.line = descendant
            record.base = Lines.base(descendant, kind)
            record.state = {}
            table.insert(records, record)
        end
    end
    return records
end

function Drive.collectCarried(renderTemplate, readLifetime)
    local records = {}
    local byItem = {}
    local function visit(node)
        for _, child in ipairs(node:GetChildren()) do
            if child:GetAttribute("Transformed") then
                local lifetime = readLifetime(child)
                local life = 0
                if typeof(lifetime) == "NumberRange" then
                    life = lifetime.Max
                end
                local kind = Lines.kindOf(child) or "Mesh"
                if child:GetAttribute("IsForce") == true then
                    kind = "Reactor"
                end
                local record = newAsked(kind, child, life)
                record.item = child
                table.insert(records, record)
                byItem[child] = record
            else
                visit(child)
            end
        end
    end
    visit(renderTemplate)
    return records, byItem
end

local function isNeutral(graph, neutral)
    for _, keypoint in ipairs(graph.Keypoints) do
        if keypoint.Value ~= neutral or keypoint.Envelope ~= 0 then
            return false
        end
    end
    return true
end

function Drive.activeGraphs(graphs)
    local active = {}
    for key, kind in pairs(DRIVE_GRAPHS) do
        local graph = graphs[key]
        local neutral = 0
        if kind == "multiply" then
            neutral = 1
        end
        if graph and not isNeutral(graph, neutral) then
            active[key] = graph
        end
    end
    return active
end

function Drive.lowestTimescale(graphs)
    local lowestFactor = 1
    local graph = graphs.DriveTimescale
    if graph then
        for _, keypoint in ipairs(graph.Keypoints) do
            lowestFactor = math.min(lowestFactor, math.max(keypoint.Value - keypoint.Envelope, 0))
        end
    end
    return lowestFactor
end

function Drive.slowestTimescale(records, graphs)
    local lowestFactor = Drive.lowestTimescale(graphs)
    local slowest = 1
    for _, record in ipairs(records) do
        slowest = math.min(slowest, record.base.timeScale * lowestFactor)
    end
    return slowest
end

function Drive.colorGraph(sequence, mode)
    if typeof(sequence) ~= "ColorSequence" or Colors.isNeutral(sequence, mode) then
        return nil
    end
    return sequence
end

local function colorMoved(last, now)
    return math.abs(now.R - last.R) > COLOR_STEP
        or math.abs(now.G - last.G) > COLOR_STEP
        or math.abs(now.B - last.B) > COLOR_STEP
end

function Drive.apply(record, values, play)
    local emitter = record.emitter
    local base = record.base
    local skips = NO_SKIPS
    if play and play.Skips then
        skips = play.Skips.Emitter
    end

    local rateFactor = values.DriveRate
    if rateFactor and not skips.DriveRate then
        emitter.Rate = base.rate * math.max(rateFactor, 0)
    end

    local scale = values.DriveScale
    if scale and not skips.DriveScale then
        scale = math.max(scale, 0)
        local last = record.appliedScale
        if last == nil or math.abs(scale - last) > SCALE_STEP * math.max(last, SCALE_STEP) then
            record.appliedScale = scale
            emitter.Size = Lines.scaled(base.size, scale)
        end
    end

    local timeFactor = values.DriveTimescale
    if timeFactor and not skips.DriveTimescale then
        emitter.TimeScale = math.clamp(base.timeScale * timeFactor * ClockTime.of(emitter), 0, 1)
    end

    local brightnessFactor = values.DriveBrightness
    if brightnessFactor and not skips.DriveBrightness then
        emitter.Brightness = base.brightness * math.max(brightnessFactor, 0)
    end

    local driven = play and play._color
    if driven and not skips.DriveColor then
        local last = record.appliedColor
        if last == nil or colorMoved(last, driven) then
            record.appliedColor = driven
            emitter.Color = Colors.apply(base.color, driven, play.ColorMode, play.ColorReference)
        end
    end

    local spreadX = values.DriveSpreadX
    local spreadY = values.DriveSpreadY
    if (spreadX or spreadY) and not skips.DriveSpreadX then
        emitter.SpreadAngle = Vector2.new(base.spread.X + (spreadX or 0), base.spread.Y + (spreadY or 0))
    end

    local influence = values.DriveLightInfluence
    if influence and not skips.DriveLightInfluence then
        emitter.LightInfluence = math.clamp(base.lightInfluence + influence, 0, 1)
    end

    local emission = values.DriveLightEmission
    if emission and not skips.DriveLightEmission then
        emitter.LightEmission = math.clamp(base.lightEmission + emission, 0, 1)
    end
end

-- Samples the active graphs at `position` into the play's scratch table, once per
-- position: in Absolute mode every emitter shares one.
local function sampleAt(play, position)
    if play._sampledPosition == position then
        return
    end
    play._sampledPosition = position
    local values = play._values
    for key, graph in pairs(play.ActiveGraphs) do
        values[key] = GraphMod.QueryPointsWithTime(position, graph, play.Seeds[key])
    end
    if play.ColorGraph then
        play._color = GraphMod.QueryColorPointWithTime(position, play.ColorGraph)
    end
end

-- Puts what the play asks for at this moment on a record: a carried one, for the item's
-- own code to read, or a line's, for Lines.write. Its kind says whose "Apply to" it
-- answers to.
local function ask(record, values, play)
    local skips = NO_SKIPS
    if play.Skips then
        skips = play.Skips[record.kind or "Mesh"] or NO_SKIPS
    end
    record.rate = 1
    record.scale = 1
    record.timescale = 1
    record.brightness = 1
    record.spreadX = 0
    record.spreadY = 0
    record.lightInfluence = 0
    record.lightEmission = 0
    -- For a Trail's Lifetime (Container/Lines.lifetimeAhead reads the graph forward).
    record.slowed = values.DriveTimescale ~= nil and not skips.DriveTimescale
    if not skips.DriveLightInfluence then
        record.lightInfluence = values.DriveLightInfluence or 0
    end
    if not skips.DriveLightEmission then
        record.lightEmission = values.DriveLightEmission or 0
    end
    if not skips.DriveRate then
        record.rate = math.max(values.DriveRate or 1, 0)
    end
    if not skips.DriveScale then
        record.scale = math.max(values.DriveScale or 1, 0)
    end
    if not skips.DriveTimescale then
        record.timescale = values.DriveTimescale or 1
    end
    if not skips.DriveBrightness then
        record.brightness = math.max(values.DriveBrightness or 1, 0)
    end
    if not skips.DriveSpreadX then
        record.spreadX = values.DriveSpreadX or 0
        record.spreadY = values.DriveSpreadY or 0
    end
    local driven = play._color
    if skips.DriveColor then
        driven = nil
    end
    if driven and (record.asked == nil or colorMoved(record.asked, driven)) then
        record.asked = driven
        record.look = Colors.prepare(record.look or {}, driven, play.ColorMode, play.ColorReference)
        record.colorStamp += 1
    end
end

-- One line record: what the play asks of its kind now, written to the Beam or Trail.
local function driveLine(record, play)
    record.play = play
    ask(record, play._values, play)
    Lines.write(record.line, record.kind, record.base, record, record.state)
end

-- The emitters, or the lines, a carried record adopted: one whose copy is gone leaves the
-- list, the others take the play's values when the record's place on the graphs has
-- moved.
local function driveAdopted(list, moved, play)
    local index = 1
    while index <= #list do
        local adopted = list[index]
        local instance = adopted.emitter or adopted.line
        if instance.Parent == nil then
            list[index] = list[#list]
            list[#list] = nil
        else
            -- A Trail's Lifetime looks ahead, so it moves while its place on the graphs
            -- holds.
            if adopted.line and (moved or adopted.kind == "Trail") then
                driveLine(adopted, play)
            elseif moved and adopted.emitter then
                Drive.apply(adopted, play._values, play)
            end
            index += 1
        end
    end
end

-- A slowed Container emits fewer particles per second, as a native emitter under a lower
-- TimeScale does.
function Drive.stream(record, rate, dt)
    if not record then
        return rate, dt
    end
    return rate * record.rate, dt * math.max(record.timescale, 0)
end

function Drive.adopt(record, carriedPlay)
    local play = record and record.play
    if not play or play._released or not play._drives then
        return 0
    end
    if carriedPlay.IsAnimate or carriedPlay.Type == "Container" or not carriedPlay.VisualPart then
        return 0
    end
    local found = Drive.collect(carriedPlay.VisualPart)
    local lines = Drive.collectLines(carriedPlay.VisualPart)
    if #found + #lines == 0 then
        return 0
    end
    sampleAt(play, record.position or 0)
    record.emitters = record.emitters or {}
    for _, adopted in ipairs(found) do
        Drive.apply(adopted, play._values, play)
        table.insert(record.emitters, adopted)
    end
    record.lines = record.lines or {}
    for _, adopted in ipairs(lines) do
        -- On the carried item's clock, as its values are: a Trail reads the graph ahead
        -- by it.
        adopted.timing = record.timing
        driveLine(adopted, play)
        table.insert(record.lines, adopted)
    end
    carriedPlay._noPool = true
    return #found + #lines
end

function Drive.step(play, elapsed)
    play._stepAt = elapsed
    for _, record in ipairs(play.Driven) do
        local position = Clock.position(play.Mode, elapsed, play.ContainerLife, record.timing)
        if position ~= record.position then
            record.position = position
            sampleAt(play, position)
            Drive.apply(record, play._values, play)
        end
    end
    for _, record in ipairs(play.Lines) do
        local position = Clock.position(play.Mode, elapsed, play.ContainerLife, record.timing)
        if position ~= record.position or record.kind == "Trail" then
            record.position = position
            sampleAt(play, position)
            driveLine(record, play)
        end
    end
    for _, record in ipairs(play.Carried) do
        local position = Clock.position(play.Mode, elapsed, play.ContainerLife, record.timing)
        local moved = position ~= record.position
        if moved then
            record.position = position
            sampleAt(play, position)
            ask(record, play._values, play)
        end
        if record.emitters then
            driveAdopted(record.emitters, moved, play)
        end
        if record.lines then
            if not moved then
                sampleAt(play, position)
            end
            driveAdopted(record.lines, moved, play)
        end
    end
end

return Drive
