--[[
    Container/Lines  -  what a Container asks of a Beam or a Trail: a native one in a copy, or the
    emitted visual of a transformed Beam or Trail the Container carries.

                 Beam                      Trail
      Scale      Width0, Width1            WidthScale
      Timescale  TextureSpeed              Lifetime, so that a slowed trail lasts longer and a
                                           stopped one stays where it is (see below)
      Brightness Brightness                Brightness
      Light +    LightInfluence and LightEmission, kept within 0..1
      Color      Color, through the Container's look (Container/Colors)
    Rate and Spread mean nothing to either. A transformed one's stream takes the Rate in
    Lifecycle's Enable loop, and its own clock the Timescale (UpdateBeam, UpdateTrail).

      Lines.kindOf(instance) -> "Beam" | "Trail" | nil
      Lines.base(line, kind) -> the values the line has now, to drive from
      Lines.scaled(sequence, factor) -> NumberSequence, every value and envelope multiplied
      Lines.lifetimeAhead(state, asked, lifetime) -> seconds: the Lifetime to give a trail now
      Lines.write(line, kind, base, asked, state)
          asked: a record as Container/Drive keeps it (scale, timescale, brightness,
          lightInfluence, lightEmission, look, colorStamp). state: a table the caller keeps for
          this line; a sequence is built again only when its source or what is asked has moved.
      Lines.carry(pData, kind, asked)
          at the emit of a transformed Beam or Trail a Container carries: keeps the record and
          the visual's values on the play, and keeps the visual out of the pool.
      Lines.driveBeam(pData) / Lines.driveTrail(pData)
          for UpdateBeam and UpdateTrail, once they have written what the item's own graphs ask
          this frame: that is read back as the base, with pData._driveBase for a property no
          graph of the item's own rewrites.
    A Trail under a Timescale. Measured in Studio (2026-10-08): a segment keeps the Lifetime it
    was born with. Raising Lifetime later never lengthens a segment already drawn, so a trail
    cannot be stopped when the timescale reaches 0: by then nothing new is drawn and what was
    drawn dies on time. Lowering it does age the segments drawn under a longer one faster.
    So a segment is BORN with the life it will need: lifetimeAhead reads the Container's
    Timescale graph forward from now until the trail's own lifetime of slowed time has passed
    (asked.play, asked.timing; at most the engine's 20 s), and that span is the Lifetime. While
    the timescale is nearly 0 the Lifetime is not lowered, which would age the held segments;
    once time runs again it is, and what was held goes quickly. The fade along a held trail
    keeps moving slowly: only where it lies is held.

    Mutates the line it is given, always a CLONE (a copy's Beam or Trail, an emitted visual),
    never one in a RenderTemplate.
    Cross-file: driveBeam and driveTrail know what UpdateBeam and UpdateTrail rewrite each frame
    (AnimatedProps, ParentScale, the blender states) and that a Trail's scalar graphs are only
    written when its step changes, so they are sampled again here.
]]

local Clock = require(script.Parent.Clock)
local ClockTime = require(script.Parent.Parent.ClockTime)
local Colors = require(script.Parent.Colors)
local GraphMod = require(script.Parent.Parent.Graph)

-- The engine keeps a Trail's Lifetime within these.
local LONGEST_TRAIL = 20
local SHORTEST_TRAIL = 0.01
-- A new WidthScale sequence when the scale moved by this share of itself.
local SCALE_STEP = 0.005
-- The slices the Timescale graph is read ahead in, in seconds of the play.
local AHEAD_STEP = 1 / 30
-- Under this timescale a trail's Lifetime is never lowered.
local HOLD_BELOW = 0.25

local Lines = {}

function Lines.kindOf(instance)
    if instance:IsA("Beam") then
        return "Beam"
    end
    if instance:IsA("Trail") then
        return "Trail"
    end
    return nil
end

function Lines.base(line, kind)
    local base = {
        brightness = line.Brightness,
        lightInfluence = line.LightInfluence,
        lightEmission = line.LightEmission,
        color = line.Color
    }
    if kind == "Beam" then
        base.width0 = line.Width0
        base.width1 = line.Width1
        base.curveSize0 = line.CurveSize0
        base.curveSize1 = line.CurveSize1
        base.textureSpeed = ClockTime.unclockedTextureSpeed(line)
    else
        base.widthScale = line.WidthScale
        base.lifetime = line.Lifetime
    end
    return base
end

function Lines.scaled(sequence, factor)
    local keypoints = {}
    for index, keypoint in ipairs(sequence.Keypoints) do
        keypoints[index] =
            NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * factor, keypoint.Envelope * factor)
    end
    return NumberSequence.new(keypoints)
end

-- The Container's timescale for this record at `at` seconds into the play, by its own
-- clock.
local function timescaleAt(asked, at)
    local play = asked.play
    local position = Clock.position(play.Mode, at, play.ContainerLife, asked.timing)
    return math.max(
        GraphMod.QueryPointsWithTime(position, play.ActiveGraphs.DriveTimescale, play.Seeds.DriveTimescale),
        0
    )
end

-- Slowed time is summed in fixed slices from where the trail was first seen: `nowSlice`
-- and `endSlice` are the slices the present and the end of the span are in, `nowSum` and
-- `endSum` the slowed time before each. Both ends only move forward, and a slice read
-- twice gives the same value, so nothing drifts.
function Lines.lifetimeAhead(state, asked, lifetime)
    local play = asked.play
    local now = play._stepAt or 0
    if state.aheadFor ~= lifetime or now < state.nowSlice * AHEAD_STEP then
        state.aheadFor = lifetime
        state.nowSlice = math.floor(now / AHEAD_STEP)
        state.nowSum = 0
        state.endSlice = state.nowSlice
        state.endSum = 0
    end
    while (state.nowSlice + 1) * AHEAD_STEP <= now do
        state.nowSum += timescaleAt(asked, (state.nowSlice + 0.5) * AHEAD_STEP) * AHEAD_STEP
        state.nowSlice += 1
    end
    local passed = state.nowSum
        + (now - state.nowSlice * AHEAD_STEP) * timescaleAt(asked, (state.nowSlice + 0.5) * AHEAD_STEP)
    if state.endSlice < state.nowSlice then
        state.endSlice = state.nowSlice
        state.endSum = state.nowSum
    end
    local last = 0
    while state.endSum - passed < lifetime and state.endSlice * AHEAD_STEP - now < LONGEST_TRAIL do
        last = timescaleAt(asked, (state.endSlice + 0.5) * AHEAD_STEP)
        state.endSum += last * AHEAD_STEP
        state.endSlice += 1
        state.endLast = last
    end
    local need = state.endSlice * AHEAD_STEP - now
    local over = state.endSum - passed - lifetime
    local closing = state.endLast or 0
    if over > 0 and closing > 0 then
        need -= over / closing
    end
    return math.clamp(need, SHORTEST_TRAIL, LONGEST_TRAIL)
end

-- The Lifetime a Trail takes now. asked.slowed: the Container has a Timescale for this
-- kind.
local function trailLife(base, asked, state)
    if not asked.slowed then
        return base.lifetime
    end
    local need = Lines.lifetimeAhead(state, asked, base.lifetime)
    local held = state.lifetime
    if held and held > need and asked.timescale < HOLD_BELOW then
        need = held
    end
    state.lifetime = need
    return need
end

function Lines.write(line, kind, base, asked, state)
    local scale = asked.scale
    if kind == "Beam" then
        line.Width0 = base.width0 * scale
        line.Width1 = base.width1 * scale
        -- The curve grows with the beam: its attachments are set apart by the same Scale
        -- (NestedScale).
        if base.curveSize0 then
            line.CurveSize0 = base.curveSize0 * scale
            line.CurveSize1 = base.curveSize1 * scale
        end
        -- nil for a transformed Beam whose texture runs on its own clock (UpdateBeam).
        if base.textureSpeed then
            line.TextureSpeed = base.textureSpeed * asked.timescale * ClockTime.of(line)
        end
    else
        local last = state.scale
        if
            state.widthFrom ~= base.widthScale
            or last == nil
            or math.abs(scale - last) > SCALE_STEP * math.max(last, SCALE_STEP)
        then
            state.widthFrom = base.widthScale
            state.scale = scale
            state.width = Lines.scaled(base.widthScale, scale)
        end
        line.WidthScale = state.width
        line.Lifetime = trailLife(base, asked, state)
    end
    line.Brightness = base.brightness * asked.brightness
    line.LightInfluence = math.clamp(base.lightInfluence + asked.lightInfluence, 0, 1)
    line.LightEmission = math.clamp(base.lightEmission + asked.lightEmission, 0, 1)

    -- base.color is nil while an event holds the line's colour (pData.SkipColor).
    local look = asked.look
    if look and base.color then
        if state.colorFrom ~= base.color or state.colorStamp ~= asked.colorStamp then
            state.colorFrom = base.color
            state.colorStamp = asked.colorStamp
            state.color = Colors.sequence(base.color, look)
        end
        line.Color = state.color
    end
end

-- The visual is destroyed at release (pData._noPool): the pool would hand what is written
-- here to the next play that took it. Never called for an Animate play, whose visual is
-- the live RenderTemplate.
local function hasStates(states)
    return states ~= nil and #states >= 1
end

function Lines.driveBeam(pData)
    local beam = pData.VisualPart
    local base = pData._driveBase
    local animated = pData.AnimatedProps
    local authored = pData._driveAuthored
    local rescaled = pData.ParentScale ~= nil
    authored.width0 = (animated.Width0 or rescaled) and beam.Width0 or base.width0
    authored.width1 = (animated.Width1 or rescaled) and beam.Width1 or base.width1
    authored.curveSize0 = (animated.CurveSize0 or rescaled) and beam.CurveSize0 or base.curveSize0
    authored.curveSize1 = (animated.CurveSize1 or rescaled) and beam.CurveSize1 or base.curveSize1
    authored.brightness = animated.Brightness and beam.Brightness or base.brightness
    authored.lightInfluence = animated.LightInfluence and beam.LightInfluence or base.lightInfluence
    authored.lightEmission = animated.LightEmission and beam.LightEmission or base.lightEmission
    authored.textureSpeed = nil
    if not animated.TextureSpeed then
        authored.textureSpeed = base.textureSpeed
    end
    authored.color = base.color
    if pData.SkipColor then
        authored.color = nil
    elseif hasStates(pData.ColorStates) then
        authored.color = beam.Color
    end
    Lines.write(beam, "Beam", authored, pData._drive, pData._driveState)
end

function Lines.driveTrail(pData)
    local trail = pData.VisualPart
    local base = pData._driveBase
    local authored = pData._driveAuthored
    local blended = not pData.SkipColor
    authored.widthScale = base.widthScale
    if blended and hasStates(pData.WidthStates) then
        authored.widthScale = trail.WidthScale
    end
    authored.color = base.color
    if not blended then
        authored.color = nil
    elseif hasStates(pData.ColorStates) then
        authored.color = trail.Color
    end
    authored.lifetime = base.lifetime

    local graphs = pData.Graphs
    local seeds = pData.Seeds
    local stepped = pData.CurrentStep / math.max(pData.TotalKeyFrames, 1)
    authored.brightness = base.brightness
    if graphs.Brightness then
        authored.brightness = GraphMod.QueryPointsWithTime(stepped, graphs.Brightness, seeds.Brightness)
    end
    authored.lightInfluence = base.lightInfluence
    if graphs.LightInfluence then
        authored.lightInfluence = GraphMod.QueryPointsWithTime(stepped, graphs.LightInfluence, seeds.LightInfluence)
    end
    authored.lightEmission = base.lightEmission
    if graphs.LightEmission then
        authored.lightEmission = GraphMod.QueryPointsWithTime(stepped, graphs.LightEmission, seeds.LightEmission)
    end
    Lines.write(trail, "Trail", authored, pData._drive, pData._driveState)
end

-- The visual is destroyed at release (pData._noPool): the pool would hand what is written
-- here to the next play that took it. Never called for an Animate play, whose visual is
-- the live RenderTemplate. The first write is made here, so the visual never shows
-- undriven.
function Lines.carry(pData, kind, asked)
    pData._drive = asked
    pData._driveBase = Lines.base(pData.VisualPart, kind)
    pData._driveAuthored = {}
    pData._driveState = {}
    pData._noPool = true
    if kind == "Beam" then
        Lines.driveBeam(pData)
    else
        Lines.driveTrail(pData)
    end
end

return Lines
