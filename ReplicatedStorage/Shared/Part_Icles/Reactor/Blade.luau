--[[
    Blade  -  the cut of a Linear Force that has a Cut (Force/init: record.cut). Maths on Vector3
    and CFrame values only, no instances.

    The blade is the Force's own shape: a box as wide as its Width, as tall as its Height, from
    its Inner to its Range along the way it heads. The cut goes across the THINNER of Width and
    Height: a narrow, tall Force cuts as a blade on edge, a wide, low one as a sheet lying flat,
    and the plane of the cut holds the heading and the box's wider side. What the box takes out
    of a part is the kerf, so the thinner of the two is how wide a cut is, and where the box
    ends inside a part the cut ends too (Reactor/Carve).

    Blade.of(field, cut) -> blade, or nil for any shape but Linear and for a blade with no length
        field: Force/Fields'. blade = { frame, size, origin, heading, normal, across, kerf }
          frame, size   the box in the world: X its width, Y its height, Z its length
          origin        the Force's place, a point of the cut's plane
          heading       the unit way the Force heads; it lies in the plane
          normal        the plane's unit normal: the box's thinner side
          across        the unit way across the blade, in the plane: the box's wider side
          kerf          the cut's width, never under LEAST_KERF
        cut: the Force's record.cut, or nil. With cut.noise over 0 the cut is JAGGED: the
        blade's box bent along a zig-zag (Reactor/Ribbon sweeps a thin box through the
        ribbon's frames, once for all that the Force cuts), so every part and piece is cut
        along the very same surface, as wide as the kerf, ending where the blade ends. The
        zig-zag runs along one way of the blade and is straight along the other: lengthwise
        (along the heading) or crosswise, whichever a part shows more of (Blade.ribbonFor).
        A joint lies every cut.noiseScale studs, at most MOST_JOINTS of them, and strays
        from the plane by up to cut.noise, held to STEEPEST of the stretch between two
        joints: steeper, and the ribbon's slopes would pinch its kerf shut. blade.size is
        then the box that holds either ribbon (wider by blade.stray to both sides) and
        blade.flat the clean box.
    Blade.ribbon(blade, lengthwise) -> nil for a clean blade, else
        { key, lengthwise, tool, frames, straight, length, stray, joints, step, flat }: a box
        of size `tool` set at each of `frames` (in the blade's own space, blade.frame) and
        joined up, then stretched to `length` along the axis `straight` ("X", "Y" or "Z" of
        that space), is the cutter: the engine sweeps a short box many times faster than a
        long one. key is the Force's cut table, which Reactor/Ribbon keeps one cutter by.
    Blade.ribbonFor(blade, frame, size, toSpace) -> ribbon, the blade's frame in `toSpace`
        The ribbon that suits a part of box `size` at `frame`: lengthwise when the blade runs
        farther through that box along its heading than across it. Asked with the WHOLE
        part's box for every piece of that part, so that its pieces share one surface. nil
        for a clean blade.
    Blade.touches(blade, frame, size) -> whether the blade's box meets the box `size` at `frame`
    Blade.side(blade, position) -> 1 where the normal points, -1 on the other side of the plane
    Blade.slope(blade) -> over, downhill, sine, cosine
        over      the side (1 or -1) that lies on top of the cut, 0 for an upright cut
        downhill  the unit way down the cut's slope, in the plane; nil for an upright or level cut
        sine, cosine   of the angle between the cut and level ground
    Blade.inPart(blade, frame) -> the blade's frame in the space of a part at `frame`
]]

local Sites = require(script.Parent.Sites)

local Blade = {}

-- A blade thinner than this is cut this wide: the engine's solid modelling needs some
-- width.
local LEAST_KERF = 0.1
-- Noise under this many studs is a clean cut.
local LEAST_NOISE = 0.01
-- A jag is never shorter than this, and a ribbon never has more joints than MOST_JOINTS.
local LEAST_GRAIN = 0.5
local MOST_JOINTS = 96
-- The most a joint strays, as a share of the stretch between two joints.
local STEEPEST = 0.9
-- A ribbon is this much thicker than the kerf: its slopes take that off it again.
local THICKER = 1.25
-- A joint strays by itself for this share of its stray, and for the rest with a slow
-- wander that takes WANDER joints from one turn to the next.
local OWN_SHARE = 0.65
local WANDER = 4
-- A ribbon's box is this thin along its path, and no longer than this along its straight
-- way while it is swept: Reactor/Ribbon stretches what comes of it.
local TOOL_DEPTH = 0.05
local SWEPT_LENGTH = 8
local SIGNS = { -1, 1 }
-- A cut whose normal is this near level is upright: neither side lies on the other.
local UPRIGHT = 0.05
-- A cut whose normal is this near straight up is level: nothing slides on it.
local LEVEL = 0.02
local TINY = 1e-6

local UP = Vector3.new(0, 1, 0)

local X_AXIS = Vector3.new(1, 0, 0)
local Y_AXIS = Vector3.new(0, 1, 0)
local Z_AXIS = Vector3.new(0, 0, 1)

-- How many joints a path of `length` gets, and how far apart they lie.
local function jointsOf(length, grain)
    local count = math.clamp(math.ceil(length / grain), 1, MOST_JOINTS)
    return count, length / count
end

-- The strays of a zig-zag of `count` stretches: every joint within `amount` of the plane.
local function straysOf(count, amount, random)
    local knots = {}
    for knot = 0, math.ceil(count / WANDER) + 1 do
        knots[knot] = random() * 2 - 1
    end
    local strays = table.create(count + 1)
    for joint = 0, count do
        local at = joint / WANDER
        local low = math.floor(at)
        local wander = knots[low] + (knots[low + 1] - knots[low]) * (at - low)
        strays[joint + 1] = (OWN_SHARE * (random() * 2 - 1) + (1 - OWN_SHARE) * wander) * amount
    end
    return strays
end

function Blade.of(field, cut)
    if field.shape ~= "Linear" then
        return nil
    end
    local length = field.range - field.inner
    if length <= 0 then
        return nil
    end
    local origin = field.origin
    local width = field.halfWidth * 2
    local height = field.halfHeight * 2
    local normal = origin.RightVector
    local across = origin.UpVector
    local thinIsWidth = true
    if height < width then
        thinIsWidth = false
        normal = origin.UpVector
        across = origin.RightVector
        height = math.max(height, LEAST_KERF)
        width = math.max(width, height)
    else
        width = math.max(width, LEAST_KERF)
        height = math.max(height, width)
    end
    local blade = {
        frame = origin * CFrame.new(0, 0, -(field.inner + field.range) / 2),
        size = Vector3.new(width, height, length),
        origin = origin.Position,
        heading = origin.LookVector,
        normal = normal,
        across = across,
        kerf = math.min(width, height),
        thinIsWidth = thinIsWidth
    }
    if cut and (cut.noise or 0) > LEAST_NOISE then
        local grain = math.max(cut.noiseScale or 0, LEAST_GRAIN)
        local _, alongStep = jointsOf(length, grain)
        local _, acrossStep = jointsOf(math.max(width, height), grain)
        blade.key = cut
        blade.noise = cut.noise
        blade.grain = grain
        blade.flat = blade.size
        blade.ribbons = {}
        blade.stray = math.min(cut.noise, STEEPEST * math.max(alongStep, acrossStep))
        if blade.thinIsWidth then
            blade.size += Vector3.new(2 * blade.stray, 0, 0)
        else
            blade.size += Vector3.new(0, 2 * blade.stray, 0)
        end
    end
    return blade
end

function Blade.ribbon(blade, lengthwise)
    if not blade.noise then
        return nil
    end
    local kept = blade.ribbons[lengthwise]
    if kept then
        return kept
    end
    local flat = blade.flat
    local thin, across, acrossName, wide = Y_AXIS, X_AXIS, "X", flat.X
    if blade.thinIsWidth then
        thin, across, acrossName, wide = X_AXIS, Y_AXIS, "Y", flat.Y
    end
    -- The zig-zag runs along `way`; along `ruling` the ribbon is straight.
    local way, ruling, straight, pathLength, rulingLength = across, Z_AXIS, "Z", wide, flat.Z
    if lengthwise then
        way, ruling, straight, pathLength, rulingLength = Z_AXIS, across, acrossName, flat.Z, wide
    end
    local joints, step = jointsOf(pathLength, blade.grain)
    local stray = math.min(blade.noise, STEEPEST * step)
    local strays = straysOf(joints, stray, Sites.sequence(Sites.seedAt(blade.origin)))
    -- The box is only moved from joint to joint, never turned: the engine joins two boxes
    -- that stand alike ten times faster than two that are turned to each other.
    local depth = thin:Cross(ruling)
    local frames = table.create(joints + 1)
    for joint = 0, joints do
        frames[joint + 1] =
            CFrame.fromMatrix(way * (-pathLength / 2 + joint * step) + thin * strays[joint + 1], thin, ruling, depth)
    end
    local ribbon = {
        key = blade.key,
        lengthwise = lengthwise,
        tool = Vector3.new(blade.kerf * THICKER, math.min(rulingLength, SWEPT_LENGTH), TOOL_DEPTH),
        frames = frames,
        straight = straight,
        length = rulingLength,
        stray = stray,
        joints = joints,
        step = step,
        flat = flat
    }
    blade.ribbons[lengthwise] = ribbon
    return ribbon
end

-- The three unit axes of a frame.
local function axesOf(frame)
    return { frame.XVector, frame.YVector, frame.ZVector }
end

-- How far a box of half-lengths `half` along `axes` reaches along `direction`.
local function reach(axes, half, direction)
    return math.abs(axes[1]:Dot(direction)) * half.X
        + math.abs(axes[2]:Dot(direction)) * half.Y
        + math.abs(axes[3]:Dot(direction)) * half.Z
end

-- Two boxes are apart when some axis separates them: one of their six face normals or one
-- of the nine cross products of their edges (the separating axis test).
function Blade.touches(blade, frame, size)
    local bladeAxes = axesOf(blade.frame)
    local partAxes = axesOf(frame)
    local bladeHalf = blade.size / 2
    local partHalf = size / 2
    local between = frame.Position - blade.frame.Position
    local function separates(axis)
        local length = axis.Magnitude
        if length < TINY then
            return false
        end
        local unit = axis / length
        return math.abs(between:Dot(unit)) > reach(bladeAxes, bladeHalf, unit) + reach(partAxes, partHalf, unit)
    end
    for index = 1, 3 do
        if separates(bladeAxes[index]) or separates(partAxes[index]) then
            return false
        end
    end
    for _, bladeAxis in ipairs(bladeAxes) do
        for _, partAxis in ipairs(partAxes) do
            if separates(bladeAxis:Cross(partAxis)) then
                return false
            end
        end
    end
    return true
end

function Blade.ribbonFor(blade, frame, size, toSpace)
    if not blade.noise then
        return nil, nil
    end
    -- The box's shadow on the blade's plane, in the blade's own space.
    local own = blade.frame
    local half = size / 2
    local lowAlong, highAlong, lowAcross, highAcross = math.huge, -math.huge, math.huge, -math.huge
    for _, x in ipairs(SIGNS) do
        for _, y in ipairs(SIGNS) do
            for _, z in ipairs(SIGNS) do
                local corner =
                    own:PointToObjectSpace(frame:PointToWorldSpace(Vector3.new(x * half.X, y * half.Y, z * half.Z)))
                local across = corner.X
                if blade.thinIsWidth then
                    across = corner.Y
                end
                lowAlong = math.min(lowAlong, corner.Z)
                highAlong = math.max(highAlong, corner.Z)
                lowAcross = math.min(lowAcross, across)
                highAcross = math.max(highAcross, across)
            end
        end
    end
    local flat = blade.flat
    local wide = flat.X
    if blade.thinIsWidth then
        wide = flat.Y
    end
    local alongRun = math.min(highAlong, flat.Z / 2) - math.max(lowAlong, -flat.Z / 2)
    local acrossRun = math.min(highAcross, wide / 2) - math.max(lowAcross, -wide / 2)
    return Blade.ribbon(blade, alongRun >= acrossRun), toSpace * own
end

function Blade.side(blade, position)
    if (position - blade.origin):Dot(blade.normal) >= 0 then
        return 1
    end
    return -1
end

function Blade.slope(blade)
    local normal = blade.normal
    local rise = normal:Dot(UP)
    local cosine = math.abs(rise)
    local sine = math.sqrt(math.max(1 - cosine * cosine, 0))
    if cosine < UPRIGHT then
        return 0, nil, sine, cosine
    end
    local over = 1
    if rise < 0 then
        over = -1
    end
    if sine < LEVEL then
        return over, nil, sine, cosine
    end
    -- Straight down, laid onto the plane.
    local down = -UP + normal * rise
    return over, down.Unit, sine, cosine
end

function Blade.inPart(blade, frame)
    return frame:ToObjectSpace(blade.frame)
end

return Blade
