--[[
    Matte/View  -  where a shape's layer stands for a camera. Maths only.

    A layer is a picture (a ViewportFrame) shown on a quad where its shape is: being a real
    surface there, the engine hides it behind whatever stands nearer and draws it over what
    stands farther. Inside the picture, the field (the texture) fills the camera's view from
    behind the shape.

    The field is laid from square planes (Matte/Field): each repeats the picture `span` times
    across itself, or shows that share of it when span is under 1. A picture `scale` view
    heights tall is laid with the plane that covers the view by itself; where that plane
    would outgrow a part, planes that hold fewer whole pictures are laid side by side.

      View.along(cameraFrame, position) -> studs along the camera's view (negative behind it)
      View.farthest(fieldOfView, aspect) -> the greatest distance a view-filling plane can
          stand at: a part is at most MAX_PART studs wide
      View.depth(wanted, fieldOfView, aspect) -> `wanted` held between NEAREST and that
      View.quad(cameraFrame, fieldOfView, aspect, depth) -> CFrame, Vector3
          the quad: its Back face looks at the camera
      View.behind(reach) -> how far the field stands: behind `reach`, the farthest a shape
          reaches along the view
      View.fit(fieldOfView, aspect, distance, scale, spans) -> index, side, columns, rows
          which plane of `spans` (ascending), how large, and how many side by side
      View.tile(distance, side, column, columns, row, rows) -> CFrame
          a plane's place in the camera's own frame; the middle one is centred on the view
      View.sheet(out, cameraFrame, fieldOfView, aspect, screenHigh, shapeFrame, shapeSize) -> out or nil
          the sheet one shape's layer is shown on. The engine hides a layer by its sheet's
          distance, so the sheet lies in a face of the shape's own box: the face that looks
          largest from the eye (kept until another looks a fifth larger). The whole shape is
          behind that plane, so nothing the shape stands on or in front of can cut its
          picture, and what stands in front of the plane hides it. A flat shape's sheet is its
          own surface. The quad is the box's shadow on that plane, cast from the eye, cut to
          what the camera sees.
          The layer's camera stands at the game camera's EYE with a skewed frame that stands
          for a camera hanging squarely over the quad's middle: a map that keeps every point
          of the sheet's plane keeps the picture on it, so the picture lines up from any
          direction, however low the eye is over the plane. The engine reads a camera's frame
          by dotting an offset with each axis, and refuses a frame holding a number much over 1
          (measured in Studio, 2026-10-13): the axes are scaled to length 1 at most.
          With the eye inside the box the sheet faces the camera and fills the view where the
          camera's line leaves the box. nil when the shape is out of the view. Fills and
          returns `out`: face (0 facing, else the axis 1..3 with the side's sign), quadFrame,
          quadSize, eyeFrame, eyeFov, canvasX, canvasY
      View.MODES: a Matte's View Mode. Tilted gives every shape the sheet above; the others
          put all the shapes on ONE sheet. Semi Tilt lays that sheet as View.sheet lays one
          shape's, for the box around all the shapes along the axes of the one that looks
          largest:
      View.groupStart(group, leadFrame), View.groupAdd(group, shapeFrame, shapeSize),
      View.groupBox(group) -> CFrame, Vector3
          that box, grown one shape at a time in a table the caller keeps
      View.groupWorld(group), View.groupAlong(group, from, to)
          start the box along the world's axes, or with its Z along the line from one point
          to another (the world's axes when the two are nearly one point): the box around the
          pieces of one emit (Matte/Twins), which has no shape to take its axes from
          The other three face the camera and fill its view:
      View.sharedDepth(mode, nearest, middle) -> how far ahead that sheet stands: the shapes'
          mean distance (Middle), the nearest any of them reaches (Front), or right at the
          camera, over everything (On Top)
      View.facing(out, cameraFrame, fieldOfView, aspect, screenHigh, depth) -> out
          that sheet, with the game's own camera frame
      View.glow(brightness, edge) -> layerBrightness, pictureTint, edgeTint
          a layer has ONE brightness for all it shows. With the mask's edge `edge` times as
          bright as the picture, the layer takes the brighter of the two and the other's
          colour is multiplied by its tint, which makes up for the difference
]]

local View = {}

-- A Matte's View Mode, as stored; TypeDataMatte.VIEW_MODES and the panel's dropdown
-- repeat these strings.
View.MODES = { Tilted = "Tilted", SemiTilt = "Semi Tilt", Middle = "Middle", Front = "Front", OnTop = "On Top" }

-- A layer never stands nearer to the camera than this.
View.NEAREST = 0.5
-- Where an On Top sheet stands: past the camera's own near plane, nearer than anything
-- worth showing.
local ON_TOP = 1
-- The engine's limit on a part's size.
local MAX_PART = 2048
-- How thick the quad and a field plane are.
View.THICKNESS = 0.05
-- The field stands this far behind the farthest shape: by this share of its distance, and
-- by at least this many studs.
local FIELD_SHARE = 0.5
-- The picture's plane stands this far out at most in a layer's own scene
-- (View.shrinkFor).
local SCENE_REACH = 300
-- A plane overshoots the view by up to the step between two spans; a scene's reach keeps
-- such a plane this share of a part's size, since the scale in use is a frame old.
local SPAN_STEP = 4
local SCENE_SLACK = 0.9
local FIELD_BEYOND = 40
-- Planes laid side by side, each way, at most.
local MOST_ACROSS = 5
local SMALLEST_SCALE = 1e-4
-- A face counts as seen while the eye stands at least this share of its distance over it.
local FLATTEST = 0.002
-- The face a sheet lies in is kept until another looks this much larger.
local KEEPS = 1.2
-- A layer's camera sees between these, in degrees.
local NARROWEST_VIEW = 1
local WIDEST_VIEW = 120
-- A sheet's quad is this much larger than the shape's shadow, and the view it is cut to
-- this much wider.
local SHEET_MARGIN = 1.02
-- A layer's picture is at most this many pixels a side.
local MOST_PIXELS = 2048
-- A line shorter than this gives a group's box no direction.
local SHORTEST_LINE = 0.05
-- A line steeper than this is squared up against the world's X axis, not its Y.
local UPRIGHT = 0.9

-- A picture's sides come in steps, each 1.41 times the one before, and a picture is made
-- smaller only after it has been far too large for a while: a new size is a new picture
-- for the engine to set up, and a sheet cut to a moving shape would ask for one every
-- frame.
local LEAST_SIDE = 32
local STEPS_A_DOUBLING = 2
local ROOMY = 2.2
local SHRINK_AFTER = 45
-- All the layers shown together hold about this many screens of pixels, and none less
-- than LEAST_SHARE of one.
local PIXEL_BUDGET = 3
local LEAST_SHARE = 0.125
-- Past MANY_LAYERS at once the layers share what that many hold at LEAST_SHARE, each
-- drawn smaller again, down to FEWEST_SHARE of a screen.
local MANY_LAYERS = 48
local FEWEST_SHARE = 1 / 32

-- The step a side that needs `pixels` takes: the first that holds them.
local function stepOf(pixels)
    local steps = math.ceil(math.log(math.max(pixels, LEAST_SIDE) / LEAST_SIDE, 2) * STEPS_A_DOUBLING - 1e-9)
    return math.min(math.floor(LEAST_SIDE * 2 ^ (steps / STEPS_A_DOUBLING) + 0.5), MOST_PIXELS)
end

-- The size of the picture of a sheet that needs wantedX by wantedY pixels and may hold
-- `most` in all. `out` keeps the steps it stands on (keptX, keptY): they grow at once and
-- shrink late.
local function picture(out, wantedX, wantedY, most)
    local stepX = stepOf(wantedX)
    local stepY = stepOf(wantedY)
    local keptX = out.keptX
    local keptY = out.keptY
    if not keptX or keptX < stepX or keptY < stepY then
        keptX = math.max(keptX or 0, stepX)
        keptY = math.max(keptY or 0, stepY)
        out.roomy = 0
    elseif keptX * keptY > ROOMY * stepX * stepY then
        out.roomy = (out.roomy or 0) + 1
        if out.roomy > SHRINK_AFTER then
            keptX = stepX
            keptY = stepY
            out.roomy = 0
        end
    else
        out.roomy = 0
    end
    out.keptX = keptX
    out.keptY = keptY
    if keptX * keptY <= most then
        return keptX, keptY
    end
    local fit = math.sqrt(most / (keptX * keptY))
    return math.max(math.floor(keptX * fit), 1), math.max(math.floor(keptY * fit), 1)
end

-- The share of a screen's pixels each of `count` layers may hold, in steps so it changes
-- seldom.
function View.shareOf(count)
    if count <= PIXEL_BUDGET then
        return 1
    end
    if count > MANY_LAYERS then
        local crowded = math.ceil(math.log(count / MANY_LAYERS, 2) * STEPS_A_DOUBLING - 1e-9)
        return math.max(LEAST_SHARE * 2 ^ (-crowded / STEPS_A_DOUBLING), FEWEST_SHARE)
    end
    local steps = math.ceil(math.log(count / PIXEL_BUDGET, 2) * STEPS_A_DOUBLING - 1e-9)
    return math.max(2 ^ (-steps / STEPS_A_DOUBLING), LEAST_SHARE)
end

local function heightAt(fieldOfView, distance)
    return 2 * distance * math.tan(math.rad(fieldOfView / 2))
end

-- Planes of `side` that cover `extent` with one centred: an odd count.
local function across(extent, side)
    if side >= extent - 1e-6 then
        return 1
    end
    return 1 + 2 * math.ceil((extent - side) / (2 * side) - 1e-6)
end

-- The plane that shows the picture once.
local function whole(spans)
    for index, span in ipairs(spans) do
        if span >= 1 then
            return index
        end
    end
    return #spans
end

function View.along(cameraFrame, position)
    return (position - cameraFrame.Position):Dot(cameraFrame.LookVector)
end

function View.farthest(fieldOfView, aspect)
    return MAX_PART / (heightAt(fieldOfView, 1) * math.max(aspect, 1))
end

function View.depth(wanted, fieldOfView, aspect)
    return math.clamp(wanted, View.NEAREST, View.farthest(fieldOfView, aspect))
end

function View.quad(cameraFrame, fieldOfView, aspect, depth)
    local height = heightAt(fieldOfView, depth)
    return cameraFrame * CFrame.new(0, 0, -depth), Vector3.new(height * aspect, height, View.THICKNESS)
end

-- How much smaller a layer's scene is drawn toward the eye (Matte/Twins.scene): not at
-- all while the picture's plane stands within the scene's reach (View.sceneReach;
-- SCENE_REACH when none is given), else so much that it stands there. A plane is as large
-- as the view at its distance and a part is 2048 studs at most: past a few hundred studs
-- a picture needs several planes side by side (measured: 5 by 5 at 900 studs with Texture
-- Scale 2). Never so much that the nearest shape comes nearer than a stud, where its mask
-- must still stand in front of it.
function View.shrinkFor(reach, nearest, sceneReach)
    sceneReach = sceneReach or SCENE_REACH
    local behind = View.behind(reach)
    if behind <= sceneReach then
        return 1
    end
    local least = 1
    if nearest > 1 then
        least = 1 / nearest
    end
    return math.clamp(sceneReach / behind, least, 1)
end

-- How far out a scene's picture may stand for this camera: where one plane still lays a
-- picture that repeats across the view, whatever its Texture Scale; SCENE_REACH at most.
function View.sceneReach(fieldOfView, aspect)
    local fits = MAX_PART * SCENE_SLACK / (SPAN_STEP * heightAt(fieldOfView, 1) * math.max(aspect, 1))
    return math.min(SCENE_REACH, fits)
end

function View.behind(reach)
    local wanted = math.max(reach, View.NEAREST)
    return wanted + math.max(wanted * FIELD_SHARE, FIELD_BEYOND)
end

function View.fit(fieldOfView, aspect, distance, scale, spans)
    local high = heightAt(fieldOfView, distance)
    local wide = high * aspect
    local cover = math.max(wide, high)
    local picture = math.max(scale, SMALLEST_SCALE) * high

    local index = #spans
    for candidate, span in ipairs(spans) do
        if span * picture >= cover then
            index = candidate
            break
        end
    end
    local side = spans[index] * picture

    -- Too large for a part: planes that hold fewer whole pictures, laid side by side.
    while side > MAX_PART and index > 1 and spans[index - 1] >= 1 do
        index -= 1
        side = spans[index] * picture
    end
    side = math.min(side, MAX_PART)
    -- A share of the picture cannot be laid side by side: the whole one, as large as a
    -- part may be.
    if side < cover and spans[index] < 1 then
        index = whole(spans)
        side = math.min(spans[index] * picture, MAX_PART)
    end

    local columns = across(wide, side)
    local rows = across(high, side)
    -- Smaller than the planes can tile: laid as small as they can.
    if columns > MOST_ACROSS or rows > MOST_ACROSS then
        side = cover / MOST_ACROSS
        columns = across(wide, side)
        rows = across(high, side)
    end
    return index, side, columns, rows
end

function View.tile(distance, side, column, columns, row, rows)
    return CFrame.new((column - (columns + 1) / 2) * side, ((rows + 1) / 2 - row) * side, -distance)
end

-- The polygon being cut, and the one it is cut into: a rectangle cut four times has eight
-- corners at most.
local cornersX = table.create(12, 0)
local cornersY = table.create(12, 0)
local cutX = table.create(12, 0)
local cutY = table.create(12, 0)

-- Keeps the part of the polygon where a * x + b * y + c is not negative; returns its
-- corner count.
local function cut(count, a, b, c)
    if count == 0 then
        return 0
    end
    local kept = 0
    local lastX = cornersX[count]
    local lastY = cornersY[count]
    local lastSide = a * lastX + b * lastY + c
    for index = 1, count do
        local x = cornersX[index]
        local y = cornersY[index]
        local side = a * x + b * y + c
        if (side >= 0) ~= (lastSide >= 0) then
            local share = lastSide / (lastSide - side)
            kept += 1
            cutX[kept] = lastX + (x - lastX) * share
            cutY[kept] = lastY + (y - lastY) * share
        end
        if side >= 0 then
            kept += 1
            cutX[kept] = x
            cutY[kept] = y
        end
        lastX = x
        lastY = y
        lastSide = side
    end
    cornersX, cutX = cutX, cornersX
    cornersY, cutY = cutY, cornersY
    return kept
end

-- How large a box face looks from the eye (its solid angle, nearly), or nil when the eye
-- is not over it. `along` is the eye's place on the face's axis, the others its place
-- across.
local function looks(along, half, acrossFirst, acrossSecond, area)
    local height = math.abs(along) - half
    if height <= 0 then
        return nil
    end
    local distance = math.sqrt(height * height + acrossFirst * acrossFirst + acrossSecond * acrossSecond)
    if height < distance * FLATTEST then
        return nil
    end
    return area * height / (distance * distance * distance)
end

-- The face of the box that looks largest from `offset` (the eye in the box's own space):
-- its axis (1..3) with the side's sign, or 0 with the eye inside the box. `kept` has an
-- edge.
local function largestFace(offset, size, kept)
    local best = 0
    local bestScore = 0
    local scoreX = looks(offset.X, size.X / 2, offset.Y, offset.Z, size.Y * size.Z)
    local scoreY = looks(offset.Y, size.Y / 2, offset.Z, offset.X, size.Z * size.X)
    local scoreZ = looks(offset.Z, size.Z / 2, offset.X, offset.Y, size.X * size.Y)
    if scoreX then
        best = offset.X > 0 and 1 or -1
        bestScore = best == kept and scoreX * KEEPS or scoreX
    end
    if scoreY then
        local face = offset.Y > 0 and 2 or -2
        local score = face == kept and scoreY * KEEPS or scoreY
        if score > bestScore then
            best = face
            bestScore = score
        end
    end
    if scoreZ then
        local face = offset.Z > 0 and 3 or -3
        local score = face == kept and scoreZ * KEEPS or scoreZ
        if score > bestScore then
            best = face
        end
    end
    return best
end

local function groupReset(group, origin, axisX, axisY, axisZ)
    group.origin = origin
    group.axisX = axisX
    group.axisY = axisY
    group.axisZ = axisZ
    group.lowX = math.huge
    group.lowY = math.huge
    group.lowZ = math.huge
    group.highX = -math.huge
    group.highY = -math.huge
    group.highZ = -math.huge
end

function View.groupStart(group, leadFrame)
    groupReset(group, leadFrame.Position, leadFrame.XVector, leadFrame.YVector, leadFrame.ZVector)
end

function View.groupWorld(group)
    groupReset(group, Vector3.zero, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis)
end

function View.groupAlong(group, from, to)
    local line = to - from
    local length = line.Magnitude
    if length < SHORTEST_LINE then
        View.groupWorld(group)
        return
    end
    local axisZ = line / length
    -- Squared up against whichever of the world's axes the line leans on least.
    local helper = math.abs(axisZ.Y) < UPRIGHT and Vector3.yAxis or Vector3.xAxis
    local axisX = helper:Cross(axisZ).Unit
    groupReset(group, from, axisX, axisZ:Cross(axisX), axisZ)
end

-- How far a box reaches to either side of its middle along a direction.
local function halfAlong(direction, frame, size)
    return (
        math.abs(direction:Dot(frame.XVector)) * size.X
        + math.abs(direction:Dot(frame.YVector)) * size.Y
        + math.abs(direction:Dot(frame.ZVector)) * size.Z
    ) / 2
end

function View.groupAdd(group, shapeFrame, shapeSize)
    local offset = shapeFrame.Position - group.origin
    local middle = offset:Dot(group.axisX)
    local half = halfAlong(group.axisX, shapeFrame, shapeSize)
    group.lowX = math.min(group.lowX, middle - half)
    group.highX = math.max(group.highX, middle + half)
    middle = offset:Dot(group.axisY)
    half = halfAlong(group.axisY, shapeFrame, shapeSize)
    group.lowY = math.min(group.lowY, middle - half)
    group.highY = math.max(group.highY, middle + half)
    middle = offset:Dot(group.axisZ)
    half = halfAlong(group.axisZ, shapeFrame, shapeSize)
    group.lowZ = math.min(group.lowZ, middle - half)
    group.highZ = math.max(group.highZ, middle + half)
end

function View.groupBox(group)
    local centre = group.origin
        + group.axisX * ((group.lowX + group.highX) / 2)
        + group.axisY * ((group.lowY + group.highY) / 2)
        + group.axisZ * ((group.lowZ + group.highZ) / 2)
    return CFrame.fromMatrix(centre, group.axisX, group.axisY, group.axisZ),
        Vector3.new(group.highX - group.lowX, group.highY - group.lowY, group.highZ - group.lowZ)
end

-- An edge brighter than this many pictures would leave the picture too few shades to draw
-- in.
local MOST_GLOW = 8
-- A tint of t dims a plane as a layer brightness of t ^ TINT_POWER would (measured in
-- Studio, 2026-10-13: within 3 in a hundred up to 8 times).
local TINT_POWER = 1.8

function View.glow(brightness, edge)
    local held = math.min(edge, MOST_GLOW)
    local most = math.max(held, 1)
    return brightness * most, (1 / most) ^ (1 / TINT_POWER), (held / most) ^ (1 / TINT_POWER)
end

function View.sharedDepth(mode, nearest, middle)
    if mode == View.MODES.OnTop then
        return ON_TOP
    elseif mode == View.MODES.Front then
        return nearest
    end
    return middle
end

-- share: the share of the screen's pixels the picture may hold (1 when not given).
function View.facing(out, cameraFrame, fieldOfView, aspect, screenHigh, depth, share)
    local quadFrame, quadSize = View.quad(cameraFrame, fieldOfView, aspect, View.depth(depth, fieldOfView, aspect))
    local scale = math.sqrt(share or 1)
    out.face = 0
    out.quadFrame = quadFrame
    out.quadSize = quadSize
    out.eyeFrame = cameraFrame
    out.eyeFov = fieldOfView
    out.canvasX = math.max(math.floor(screenHigh * aspect * scale), 1)
    out.canvasY = math.max(math.floor(screenHigh * scale), 1)
    return out
end

-- How far along the camera's line the eye, standing inside the box, leaves it.
local function leaves(offset, heading, size)
    local nearest = math.huge
    if math.abs(heading.X) > 1e-6 then
        nearest = math.min(nearest, (math.sign(heading.X) * size.X / 2 - offset.X) / heading.X)
    end
    if math.abs(heading.Y) > 1e-6 then
        nearest = math.min(nearest, (math.sign(heading.Y) * size.Y / 2 - offset.Y) / heading.Y)
    end
    if math.abs(heading.Z) > 1e-6 then
        nearest = math.min(nearest, (math.sign(heading.Z) * size.Z / 2 - offset.Z) / heading.Z)
    end
    return nearest
end

function View.sheet(out, cameraFrame, fieldOfView, aspect, screenHigh, shapeFrame, shapeSize, share)
    local eye = cameraFrame.Position
    local offset = shapeFrame:PointToObjectSpace(eye)
    local face = largestFace(offset, shapeSize, out.face)
    if face == 0 then
        local inside = math.abs(offset.X) <= shapeSize.X / 2
            and math.abs(offset.Y) <= shapeSize.Y / 2
            and math.abs(offset.Z) <= shapeSize.Z / 2
        local depth = View.along(cameraFrame, shapeFrame.Position)
        if inside then
            depth = leaves(offset, shapeFrame:VectorToObjectSpace(cameraFrame.LookVector), shapeSize)
        elseif depth < View.NEAREST then
            return nil
        end
        return View.facing(out, cameraFrame, fieldOfView, aspect, screenHigh, depth, share)
    end

    -- The face's frame: `toward` out of the box at the eye, `right` x `up` = `toward`;
    -- the face is 2 * halfWide by 2 * halfHigh, the box `deep` behind it, the eye at
    -- (eyeAcross, eyeUp) over it, `height` studs off.
    local axisX = shapeFrame.XVector
    local axisY = shapeFrame.YVector
    local axisZ = shapeFrame.ZVector
    local toward, right, up, halfWide, halfHigh, deep, eyeAcross, eyeUp, height
    if face == 1 or face == -1 then
        toward, right, up = axisX, axisY, axisZ
        halfWide, halfHigh, deep = shapeSize.Y / 2, shapeSize.Z / 2, shapeSize.X
        eyeAcross, eyeUp, height = offset.Y, offset.Z, math.abs(offset.X) - shapeSize.X / 2
    elseif face == 2 or face == -2 then
        toward, right, up = axisY, axisZ, axisX
        halfWide, halfHigh, deep = shapeSize.Z / 2, shapeSize.X / 2, shapeSize.Y
        eyeAcross, eyeUp, height = offset.Z, offset.X, math.abs(offset.Y) - shapeSize.Y / 2
    else
        toward, right, up = axisZ, axisX, axisY
        halfWide, halfHigh, deep = shapeSize.X / 2, shapeSize.Y / 2, shapeSize.Z
        eyeAcross, eyeUp, height = offset.X, offset.Y, math.abs(offset.Z) - shapeSize.Z / 2
    end
    -- The far side of an axis: the frame turned about `right` x `up`, still right-handed.
    if face < 0 then
        toward = -toward
        right, up = up, right
        halfWide, halfHigh = halfHigh, halfWide
        eyeAcross, eyeUp = eyeUp, eyeAcross
    end
    local faceCentre = shapeFrame.Position + toward * (deep / 2)

    -- The box's shadow on the face's plane: the face itself, and the far face drawn
    -- toward the eye's foot.
    local drawn = height / (height + deep)
    local left = math.min(-halfWide, eyeAcross + (-halfWide - eyeAcross) * drawn)
    local rightmost = math.max(halfWide, eyeAcross + (halfWide - eyeAcross) * drawn)
    local bottom = math.min(-halfHigh, eyeUp + (-halfHigh - eyeUp) * drawn)
    local top = math.max(halfHigh, eyeUp + (halfHigh - eyeUp) * drawn)
    local grow = (SHEET_MARGIN - 1) / 2
    local growAcross = (rightmost - left) * grow
    local growUp = (top - bottom) * grow
    cornersX[1], cornersY[1] = left - growAcross, bottom - growUp
    cornersX[2], cornersY[2] = rightmost + growAcross, bottom - growUp
    cornersX[3], cornersY[3] = rightmost + growAcross, top + growUp
    cornersX[4], cornersY[4] = left - growAcross, top + growUp

    -- Cut to the camera's view: each side of the view is a line on the plane.
    local look = cameraFrame.LookVector
    local tangentHigh = math.tan(math.rad(fieldOfView / 2)) * SHEET_MARGIN
    local tangentWide = tangentHigh * aspect
    local count = 4
    for side = 1, 4 do
        local inward
        if side == 1 then
            inward = look * tangentWide - cameraFrame.RightVector
        elseif side == 2 then
            inward = look * tangentWide + cameraFrame.RightVector
        elseif side == 3 then
            inward = look * tangentHigh - cameraFrame.UpVector
        else
            inward = look * tangentHigh + cameraFrame.UpVector
        end
        local a = inward:Dot(right)
        local b = inward:Dot(up)
        count = cut(count, a, b, -a * eyeAcross - b * eyeUp - height * inward:Dot(toward))
    end
    if count < 3 then
        return nil
    end
    left, rightmost, bottom, top = math.huge, -math.huge, math.huge, -math.huge
    for index = 1, count do
        left = math.min(left, cornersX[index])
        rightmost = math.max(rightmost, cornersX[index])
        bottom = math.min(bottom, cornersY[index])
        top = math.max(top, cornersY[index])
    end
    local wide = rightmost - left
    local high = top - bottom
    if wide < 1e-3 or high < 1e-3 then
        return nil
    end

    -- As many pixels a stud as the screen shows at the quad's nearest point, within what
    -- a picture may be and no more of them than its share of the screen.
    local aside = math.max(left - eyeAcross, eyeAcross - rightmost, 0)
    local above = math.max(bottom - eyeUp, eyeUp - top, 0)
    local nearest = math.sqrt(height * height + aside * aside + above * above)
    local most = screenHigh * screenHigh * aspect * (share or 1)
    local pixels = math.min(
        screenHigh / heightAt(fieldOfView, nearest),
        MOST_PIXELS / wide,
        MOST_PIXELS / high,
        math.sqrt(most / (wide * high))
    )
    -- The picture's size is one of a few steps, and the quad takes the picture's
    -- proportions: it grows about its middle to them, so the camera's picture still fills
    -- it exactly.
    local canvasX, canvasY = picture(out, wide * pixels, high * pixels, most)
    local density = math.min(canvasX / wide, canvasY / high)
    wide = canvasX / density
    high = canvasY / density

    -- The eye over the quad's middle, and the camera that stands for one hanging `hang`
    -- over it.
    local middleAcross = (left + rightmost) / 2
    local middleUp = (bottom + top) / 2
    local across = eyeAcross - middleAcross
    local upward = eyeUp - middleUp
    local reach = math.sqrt(height * height + across * across + upward * upward)
    local hang = math.clamp(
        reach,
        high / (2 * math.tan(math.rad(WIDEST_VIEW / 2))),
        high / (2 * math.tan(math.rad(NARROWEST_VIEW / 2)))
    )
    local skewRight = right - toward * (across / height)
    local skewUp = up - toward * (upward / height)
    local skewBack = toward * (hang / height)
    local longest = math.max(skewRight.Magnitude, skewUp.Magnitude, skewBack.Magnitude)

    out.face = face
    out.eyeFrame = CFrame.fromMatrix(eye, skewRight / longest, skewUp / longest, skewBack / longest)
    out.eyeFov = 2 * math.deg(math.atan(high / (2 * hang)))
    -- The SurfaceGui is on the quad's Back face: that face lies in the plane.
    out.quadFrame = CFrame.fromMatrix(
        faceCentre + right * middleAcross + up * middleUp - toward * (View.THICKNESS / 2),
        right,
        up,
        toward
    )
    out.quadSize = Vector3.new(wide, high, View.THICKNESS)
    out.canvasX = canvasX
    out.canvasY = canvasY
    return out
end

return View
