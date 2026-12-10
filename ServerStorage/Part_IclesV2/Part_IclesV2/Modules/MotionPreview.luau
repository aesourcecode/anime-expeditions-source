--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- MotionPreview - draws the paths the selected emitters' particles take, as
-- LineHandleAdornments. Transformed items use PreSimulateForward, native PEs
-- Part/NativeMotion. Refreshes live, debounced.

local GraphMod = require(script.Parent.Part.Graph)
local RangeMod = require(script.Parent.Part.Range)
local AxisLinksMod = require(script.Parent.Part.AxisLinks)
local LinkCF = require(script.Parent.Part.LinkCF)
local VisualHost = require(script.Parent.Part.VisualHost)
local Constants = require(script.Parent.Part.PartConstants)
local Log = require(script.Parent.Part.Log)
local NativeMotion = require(script.Parent.Part.NativeMotion)
local DirectionVectors = Constants.DirectionVectors
local shapeFunctions = Constants.shapeFunctions

local SEGMENT_COUNT = 30
local MAX_ITEMS = 100
local DEBOUNCE = 0.08
-- Steps are capped whatever TotalKeyFrames is: the cost grows with selection x variants,
-- and only SEGMENT_COUNT points are drawn.
local PREVIEW_MAX_STEPS = 60

-- About 20 paths in all: 20 for one item, falling to 1 each past 20 items.
local function variantCount(selectionCount)
    local n = math.max(1, selectionCount or 1)
    return math.max(1, math.min(20, math.floor(20 / n)))
end

-- The largest value plus envelope at any keypoint.
local function maxSpeedOf(seq)
    if not seq or not seq.Keypoints then
        return 0
    end
    local m = 0
    for _, kp in ipairs(seq.Keypoints) do
        local v = math.abs(kp.Value) + (kp.Envelope or 0)
        if v > m then
            m = v
        end
    end
    return m
end

return function(ctx)
    local Particle = ctx.Part
    local TypeRegistry = ctx.TypeRegistry

    local M = {}
    local _enabled = false
    local _folder = nil
    local _pool = {}
    local _poolUsed = 0
    local _arrowPool = {}
    local _arrowPoolUsed = 0
    local _arrows = {} -- per-arrow data {tip, dir}; lines are at _arrowPool[i*2-1] and [i*2]
    local _arrowsUsed = 0
    local _cameraConn = nil -- RenderStepped connection that re-aims arrows at the camera
    local _conns = {}
    local _debounce = nil

    local ARROW_SPACING, ARROW_HEAD_LEN, ARROW_HEAD_WIDTH = 5, 0.35, 0.22
    local LINE_COLOR, ARROW_COLOR = Color3.fromRGB(240, 240, 240), Color3.fromRGB(220, 235, 255)

    -- A folder left by a plugin that ended without cleanup is removed by
    -- Modules/Leftovers, by this name.
    local function ensureFolder()
        if _folder then
            return _folder
        end
        _folder = Instance.new("Folder")
        _folder.Name = "MotionPreview"
        _folder.Archivable = false
        _folder.Parent = VisualHost.root()
        return _folder
    end

    local function newLine(thickness, color, transparency)
        local line = Instance.new("LineHandleAdornment")
        line.Adornee = workspace.Terrain
        line.Archivable = false
        line.AlwaysOnTop = false
        line.Thickness = thickness
        line.Color3 = color
        line.Transparency = transparency
        line.Parent = ensureFolder()
        return line
    end

    local function getLine(idx)
        local line = _pool[idx]
        if not line then
            line = newLine(3, LINE_COLOR, 0.5)
            _pool[idx] = line
        end
        return line
    end

    local function getArrowLine(idx)
        local line = _arrowPool[idx]
        if not line then
            line = newLine(2, ARROW_COLOR, 0.4)
            _arrowPool[idx] = line
        end
        return line
    end

    local function hideExtra()
        for i = _poolUsed + 1, #_pool do
            _pool[i].Visible = false
        end
        for i = _arrowPoolUsed + 1, #_arrowPool do
            _arrowPool[i].Visible = false
        end
    end

    local function setSegment(fromPos, toPos)
        local mag = (toPos - fromPos).Magnitude
        if mag < 0.001 then
            return
        end
        _poolUsed += 1
        local line = getLine(_poolUsed)
        line.CFrame = CFrame.lookAt(fromPos, toPos)
        line.Length = mag
        line.Visible = true
    end

    local function setArrow(fromPos, toPos)
        local delta = toPos - fromPos
        local mag = delta.Magnitude
        if mag < 0.001 then
            return
        end
        _arrowsUsed += 1
        _arrows[_arrowsUsed] = { fromPos + delta * 0.5, delta / mag }
    end

    local function updateArrows()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local camPos = cam.CFrame.Position
        for i = 1, _arrowsUsed do
            local a = _arrows[i]
            local tip, dir = a[1], a[2]
            local toCam = camPos - tip
            if toCam.Magnitude < 0.001 then
                continue
            end
            local right = dir:Cross(toCam)
            if right.Magnitude < 0.001 then
                right = dir:Cross(Vector3.yAxis)
            end
            if right.Magnitude < 0.001 then
                right = dir:Cross(Vector3.xAxis)
            end
            right = right.Unit
            local back = tip - dir * ARROW_HEAD_LEN
            local e1 = back + right * ARROW_HEAD_WIDTH
            local e2 = back - right * ARROW_HEAD_WIDTH
            local la = getArrowLine(i * 2 - 1)
            la.CFrame = CFrame.lookAt(tip, e1)
            la.Length = (e1 - tip).Magnitude
            la.Visible = true
            local lb = getArrowLine(i * 2)
            lb.CFrame = CFrame.lookAt(tip, e2)
            lb.Length = (e2 - tip).Magnitude
            lb.Visible = true
        end
        _arrowPoolUsed = _arrowsUsed * 2
    end

    local function clearConns()
        for _, c in ipairs(_conns) do
            pcall(c.Disconnect, c)
        end
        _conns = {}
    end

    local function addConn(conn)
        if conn then
            table.insert(_conns, conn)
        end
    end

    local function getItemOrigin(item)
        if item:IsA("Attachment") then
            return item.WorldCFrame
        end
        if item:IsA("BasePart") then
            return item.CFrame
        end
        if item:IsA("Model") then
            return item:GetPivot()
        end
        return CFrame.new()
    end

    -- Nearest BasePart ancestor: the frame Attachment visuals compose in (EmitAttachment
    -- walk-up).
    local function findBasePartAncestor(inst)
        local node = inst.Parent
        while node do
            if node:IsA("BasePart") then
                return node
            end
            node = node.Parent
        end
        return nil
    end

    -- Spread exactly as the live emit paths build it (same lookAt, no up hint).
    local function applySpread(baseDirection, spreadAngle)
        local randomX, randomY = 0, 0
        if spreadAngle.X > 0 or spreadAngle.Y > 0 then
            randomX = (math.random() * 2 - 1) * spreadAngle.X
            randomY = (math.random() * 2 - 1) * spreadAngle.Y
        end
        local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)
        local cf = CFrame.lookAt(Vector3.new(), baseDirection) * spreadRotation
        return cf.LookVector, spreadRotation
    end

    -- Kept alike by hand: buildPartSetup mirrors EmitPart (Emit.luau) and EmitModel, with
    -- their Animate twins; buildAttachmentSetup mirrors EmitAttachment. A change there
    -- (link spawn frame, shape offset, DirMode, RotXYZ / PosOffset order, spread) is made
    -- here too, or the preview drifts.
    local function buildPartSetup(item, data, link, previewCtx)
        local itemCF = getItemOrigin(item)
        local unrotatedCF = link and LinkCF.spawnFrame(data.LinkMode, link, item, itemCF, nil, nil, data.LinkAxes)
            or itemCF
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local rawWorldDirection = unrotatedCF[dirInfo.vector] * dirInfo.multiplier
        local initialCF = unrotatedCF
        local shapeDir = nil

        -- Shape offset (Parts only); ShapePart override samples in that part's frame.
        if item:IsA("BasePart") and data.UseShape and data.ParticleData.Shape then
            local shapeFunc = shapeFunctions[data.ParticleData.Shape]
            if shapeFunc then
                local shapeSrc = data.ShapePart or item
                local shapeCF = data.ShapePart and data.ShapePart.CFrame or unrotatedCF
                local sOffset, sRotation, sDirVec = shapeFunc(shapeSrc, data.ParticleData)
                local sio = data.ParticleData.ShapeInOut
                if sio == Enum.ParticleEmitterShapeInOut.Inward then
                    sDirVec = -sDirVec
                elseif sio == Enum.ParticleEmitterShapeInOut.InAndOut then
                    if math.random() < 0.5 then
                        sDirVec = -sDirVec
                    end
                end
                shapeDir = (shapeCF - shapeCF.Position):VectorToWorldSpace(sDirVec)
                if data.ParticleData.LookAtInitially then
                    local rx, ry, rz = initialCF:ToEulerAnglesXYZ()
                    initialCF = CFrame.new((shapeCF * CFrame.new(sOffset)).Position)
                        * sRotation
                        * CFrame.Angles(rx, ry, rz)
                else
                    initialCF = CFrame.new((shapeCF * CFrame.new(sOffset)).Position) * initialCF.Rotation
                end
            end
        end

        local dirMode = data.DirMode or "RigidLocal"
        local rotS =
            AxisLinksMod.sampleRangeAxes(data, data.AxisLinks, { "RotX", "RotY", "RotZ" }, RangeMod, previewCtx)
        local rotXYZ = Constants.composeRotation(data.RotOrder or "Global", rotS.RotX, rotS.RotY, rotS.RotZ)
        initialCF = initialCF * rotXYZ
        initialCF = Constants.applyPositionOffset(initialCF, data, link, item, RangeMod, AxisLinksMod, previewCtx)
        if dirMode == "Global" then
            initialCF = CFrame.new(initialCF.Position) * rotXYZ
        end

        local baseDirection
        if shapeDir then
            baseDirection = shapeDir
        elseif dirMode == "Local" then
            baseDirection = initialCF[dirInfo.vector] * dirInfo.multiplier
        elseif dirMode == "Global" then
            baseDirection = CFrame.new()[dirInfo.vector] * dirInfo.multiplier
        else
            baseDirection = rawWorldDirection
        end
        local direction, spreadRotation = applySpread(baseDirection, data.ParticleData.SpreadAngle)
        return initialCF, direction, spreadRotation, rotXYZ
    end

    -- Attachment: sim runs in the nearest BasePart ancestor's space (identity when none).
    local function buildAttachmentSetup(item, data, link, previewCtx)
        local sourceWorldCF = item.WorldCFrame
        local worldCF = link and LinkCF.spawnFrame(data.LinkMode, link, item, sourceWorldCF, nil, nil, data.LinkAxes)
            or sourceWorldCF
        local anchor = findBasePartAncestor(item)
        local anchorCF = anchor and anchor.CFrame or CFrame.new()
        local localCF = anchorCF:ToObjectSpace(worldCF)
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]

        local dirMode = data.DirMode or "RigidLocal"
        local rotS =
            AxisLinksMod.sampleRangeAxes(data, data.AxisLinks, { "RotX", "RotY", "RotZ" }, RangeMod, previewCtx)
        local rotXYZ = Constants.composeRotation(data.RotOrder or "Global", rotS.RotX, rotS.RotY, rotS.RotZ)
        local rotatedLocalCF = localCF * rotXYZ

        local baseDirection
        if dirMode == "Local" then
            baseDirection = rotatedLocalCF[dirInfo.vector] * dirInfo.multiplier
        elseif dirMode == "Global" then
            local worldAxis = CFrame.new()[dirInfo.vector] * dirInfo.multiplier
            baseDirection = anchor and anchorCF:VectorToObjectSpace(worldAxis) or worldAxis
        else
            baseDirection = localCF[dirInfo.vector] * dirInfo.multiplier
        end

        localCF = Constants.applyPositionOffset(
            rotatedLocalCF,
            data,
            link,
            item,
            RangeMod,
            AxisLinksMod,
            previewCtx,
            anchorCF
        )
        if dirMode == "Global" then
            localCF = CFrame.new(localCF.Position) * anchorCF.Rotation:Inverse() * rotXYZ
        end
        local direction, spreadRotation = applySpread(baseDirection, data.ParticleData.SpreadAngle)
        return localCF, direction, spreadRotation, rotXYZ, anchorCF
    end

    local function trackTransformed(item, data, link)
        local cfg = TypeRegistry.getConfig(item)
        if cfg then
            addConn(cfg.AttributeChanged:Connect(function()
                M.refreshDebounced()
            end))
        end
        if item:IsA("Attachment") then
            addConn(item:GetPropertyChangedSignal("WorldCFrame"):Connect(function()
                M.refreshDebounced()
            end))
        elseif item:IsA("BasePart") then
            addConn(item:GetPropertyChangedSignal("CFrame"):Connect(function()
                M.refreshDebounced()
            end))
        elseif item:IsA("Model") then
            addConn(item:GetPropertyChangedSignal("WorldPivot"):Connect(function()
                M.refreshDebounced()
            end))
        end
        if link then
            local sig = link:IsA("Attachment") and "WorldCFrame" or "CFrame"
            local ok, conn = pcall(function()
                return link:GetPropertyChangedSignal(sig):Connect(function()
                    M.refreshDebounced()
                end)
            end)
            if ok then
                addConn(conn)
            end
        end
    end

    local function trackPE(pe)
        local props = {
            "Speed",
            "Acceleration",
            "Drag",
            "SpreadAngle",
            "Lifetime",
            "Rotation",
            "EmissionDirection",
            "Shape",
            "ShapeInOut",
            "ShapePartial",
            "ShapeStyle"
        }
        for _, prop in ipairs(props) do
            local ok, conn = pcall(function()
                return pe:GetPropertyChangedSignal(prop):Connect(function()
                    M.refreshDebounced()
                end)
            end)
            if ok then
                addConn(conn)
            end
        end
        if pe.Parent and pe.Parent:IsA("BasePart") then
            addConn(pe.Parent:GetPropertyChangedSignal("CFrame"):Connect(function()
                M.refreshDebounced()
            end))
            addConn(pe.Parent:GetPropertyChangedSignal("Size"):Connect(function()
                M.refreshDebounced()
            end))
        end
    end

    local function drawForTransformed(item, variants)
        if not item:GetAttribute("IsEmitter") then
            return
        end
        local data = Particle:GetData(item)
        if not data then
            return
        end
        -- Skipped when nothing moves: max Speed under 1 stud/s, no acceleration and no
        -- PosOffset graph (PosOffset moves particles without Speed).
        local accelMag = data.ParticleData
                and data.ParticleData.Acceleration
                and data.ParticleData.Acceleration.Magnitude
            or 0
        local speedMax = data.Speed and maxSpeedOf(data.Speed) or 0
        local hasPosOffset = (data.PosOffsetX and maxSpeedOf(data.PosOffsetX) > 0)
            or (data.PosOffsetY and maxSpeedOf(data.PosOffsetY) > 0)
            or (data.PosOffsetZ and maxSpeedOf(data.PosOffsetZ) > 0)
        if speedMax < 1 and accelMag == 0 and not hasPosOffset then
            return
        end
        local link = data.Link
        trackTransformed(item, data, link)

        local isAttachment = item:IsA("Attachment")

        for variantIdx = 1, variants do
            local time = RangeMod.RandomValueFromRange(data.Lifetime)
            if not time or time <= 0 then
                continue
            end

            local previewCtx = { EmitIndex = variantIdx, EmitCount = variants }
            local initialCF, baseDirection, spreadRotation, rotXYZ, anchorCF
            if isAttachment then
                initialCF, baseDirection, spreadRotation, rotXYZ, anchorCF =
                    buildAttachmentSetup(item, data, link, previewCtx)
            else
                initialCF, baseDirection, spreadRotation, rotXYZ = buildPartSetup(item, data, link, previewCtx)
            end
            local seeds = {
                Speed = data.Speed and GraphMod.GenerateSeed(data.Speed) or {},
                RotSpeedX = data.RotSpeedX and GraphMod.GenerateSeed(data.RotSpeedX) or {},
                RotSpeedY = data.RotSpeedY and GraphMod.GenerateSeed(data.RotSpeedY) or {},
                RotSpeedZ = data.RotSpeedZ and GraphMod.GenerateSeed(data.RotSpeedZ) or {},
                PosOffsetX = data.PosOffsetX and GraphMod.GenerateSeed(data.PosOffsetX) or {},
                PosOffsetY = data.PosOffsetY and GraphMod.GenerateSeed(data.PosOffsetY) or {},
                PosOffsetZ = data.PosOffsetZ and GraphMod.GenerateSeed(data.PosOffsetZ) or {},
                AccelStrength = data.AccelStrength and GraphMod.GenerateSeed(data.AccelStrength) or {}
            }
            if AxisLinksMod and data.AxisLinks then
                AxisLinksMod.applyGraphAxisAliases(data, seeds, data.AxisLinks)
            end

            -- With a step cap, PreSimulate{,Attachment}Forward returns (localCFrames,
            -- effectiveTkf); the stride comes from that tkf. spawnEmitterRotation keeps
            -- RigidLocal displacement in the emitter frame.
            local spawnEmitterRotation = initialCF.Rotation * rotXYZ:Inverse()
            local localCFrames, effectiveTkf
            if isAttachment then
                localCFrames, effectiveTkf = Particle:PreSimulateAttachmentForward(
                    data,
                    seeds,
                    initialCF,
                    baseDirection,
                    spreadRotation,
                    time,
                    PREVIEW_MAX_STEPS,
                    spawnEmitterRotation
                )
            else
                localCFrames, effectiveTkf = Particle:PreSimulateForward(
                    data,
                    seeds,
                    initialCF,
                    baseDirection,
                    spreadRotation,
                    link,
                    time,
                    PREVIEW_MAX_STEPS,
                    spawnEmitterRotation,
                    nil,
                    data.LinkAxes and getItemOrigin(item) or nil
                )
            end
            if not localCFrames then
                continue
            end
            local tkf = effectiveTkf or (data.TotalKeyFrames or 100)
            local stride = math.max(1, math.floor(tkf / SEGMENT_COUNT))

            local parentCF = isAttachment and anchorCF
                or LinkCF.emitParentFrame(data.LinkMode, link, nil, data.LinkAxes, getItemOrigin(item))
            local start = localCFrames[0]
            local prev = start and (parentCF * start).Position or initialCF.Position
            local lastStepDrawn = 0
            local accumDist = 0
            local nextArrowAt = ARROW_SPACING
            for step = stride, tkf, stride do
                local lcf = localCFrames[step]
                if lcf then
                    local worldPos = (parentCF * lcf).Position
                    setSegment(prev, worldPos)
                    accumDist += (worldPos - prev).Magnitude
                    if accumDist >= nextArrowAt then
                        setArrow(prev, worldPos)
                        nextArrowAt += ARROW_SPACING
                    end
                    prev = worldPos
                    lastStepDrawn = step
                end
            end
            if lastStepDrawn < tkf and localCFrames[tkf] then
                local endPos = (parentCF * localCFrames[tkf]).Position
                setSegment(prev, endPos)
            end
        end
    end

    -- A native PE's spawn point and base direction. Box: +/- EmissionDirection (the face
    -- normal). Sphere / Cylinder / Disc: radial for Outward / Inward. InAndOut keeps
    -- EmissionDirection.
    local function sampleNativePEShape(pe, parent, parentCF, defaultBaseDir)
        if not parent:IsA("BasePart") then
            return parentCF.Position, defaultBaseDir
        end
        local shape = pe.Shape
        local style = pe.ShapeStyle
        local inOut = pe.ShapeInOut
        local size = parent.Size

        if shape == Enum.ParticleEmitterShape.Box then
            local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
            local x = (math.random() * 2 - 1) * hx
            local y = (math.random() * 2 - 1) * hy
            local z = (math.random() * 2 - 1) * hz
            if style == Enum.ParticleEmitterShapeStyle.Surface then
                local ed = pe.EmissionDirection
                if ed == Enum.NormalId.Top then
                    y = hy
                elseif ed == Enum.NormalId.Bottom then
                    y = -hy
                elseif ed == Enum.NormalId.Front then
                    z = -hz
                elseif ed == Enum.NormalId.Back then
                    z = hz
                elseif ed == Enum.NormalId.Right then
                    x = hx
                elseif ed == Enum.NormalId.Left then
                    x = -hx
                end
            end
            local origin = (parentCF * CFrame.new(x, y, z)).Position
            local baseDir = (inOut == Enum.ParticleEmitterShapeInOut.Inward) and -defaultBaseDir or defaultBaseDir
            return origin, baseDir
        end

        local shapeFunc = shapeFunctions[shape]
        if not shapeFunc then
            return parentCF.Position, defaultBaseDir
        end
        local localOffset
        -- Surface mode: shell-only sampling for Sphere / Cylinder / Disc.
        if style == Enum.ParticleEmitterShapeStyle.Surface then
            local angle = math.random() * 2 * math.pi
            if shape == Enum.ParticleEmitterShape.Sphere then
                local r = size.X / 2
                local theta = angle
                local phi = math.acos((math.random() * 2) - 1)
                localOffset = Vector3.new(
                    math.sin(phi) * math.cos(theta) * r,
                    math.sin(phi) * math.sin(theta) * r,
                    math.cos(phi) * r
                )
            elseif shape == Enum.ParticleEmitterShape.Cylinder then
                local r = size.X / 2
                local h = size.Y
                localOffset = Vector3.new(r * math.cos(angle), (math.random() * 2 - 1) * (h / 2), r * math.sin(angle))
            elseif shape == Enum.ParticleEmitterShape.Disc then
                local r = size.X / 2
                localOffset = Vector3.new(r * math.cos(angle), 0, r * math.sin(angle))
            else
                localOffset = shapeFunc(parent, pe)
            end
        else
            localOffset = shapeFunc(parent, pe)
        end
        local origin = (parentCF * CFrame.new(localOffset)).Position
        local baseDir = defaultBaseDir
        if inOut == Enum.ParticleEmitterShapeInOut.Outward then
            local radial = origin - parentCF.Position
            if radial.Magnitude > 0.0001 then
                baseDir = radial.Unit
            end
        elseif inOut == Enum.ParticleEmitterShapeInOut.Inward then
            local radial = parentCF.Position - origin
            if radial.Magnitude > 0.0001 then
                baseDir = radial.Unit
            end
        end
        return origin, baseDir
    end

    -- A native PE's path in closed form (Part/NativeMotion: Drag is a half-life, on
    -- Acceleration's share too). Not modelled: VelocityInheritance, wind, LockedToPart.
    local function drawForPE(pe, variants)
        local parent = pe.Parent
        local parentCF
        local parentIsPart = parent and parent:IsA("BasePart")
        if parentIsPart then
            parentCF = parent.CFrame
        elseif parent and parent:IsA("Attachment") then
            parentCF = parent.WorldCFrame
        else
            return
        end
        local accelMag = (pe.Acceleration and pe.Acceleration.Magnitude) or 0
        if (pe.Speed.Max or 0) < 1 and accelMag == 0 then
            return
        end
        trackPE(pe)

        local dirInfo = DirectionVectors[pe.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local defaultBaseDir = parentCF[dirInfo.vector] * dirInfo.multiplier
        local drag = pe.Drag or 0
        local accel = pe.Acceleration or Vector3.new()
        local spread = pe.SpreadAngle
        local lf = pe.Lifetime
        local sp = pe.Speed

        for _ = 1, variants do
            local time = lf.Min + (lf.Max - lf.Min) * math.random()
            if time <= 0 then
                continue
            end
            local speed = sp.Min + (sp.Max - sp.Min) * math.random()

            local origin, baseDir = sampleNativePEShape(pe, parent, parentCF, defaultBaseDir)

            local rx = (math.random() * 2 - 1) * spread.X
            local ry = (math.random() * 2 - 1) * spread.Y
            -- Explicit upHint avoids CFrame.lookAt's degenerate frame when baseDir is
            -- near-vertical.
            local upHint = (math.abs(baseDir.Y) > 0.999) and Vector3.xAxis or Vector3.yAxis
            -- Random spin around baseDir so the spread fans out, as a native PE's does.
            local azimuth = math.random() * math.pi * 2
            local frameCF = CFrame.lookAt(Vector3.new(), baseDir, upHint) * CFrame.Angles(0, 0, azimuth)
            local dir = (frameCF * CFrame.Angles(math.rad(rx), math.rad(ry), 0)).LookVector

            local stepDT = time / SEGMENT_COUNT
            local pos, prev = origin, origin
            local accumDist = 0
            local nextArrowAt = ARROW_SPACING
            local velocity = dir * speed
            for step = 1, SEGMENT_COUNT do
                local velocityShare, accelerationShare = NativeMotion.shares(drag, step * stepDT)
                pos = origin + velocity * velocityShare + accel * accelerationShare
                setSegment(prev, pos)
                accumDist += (pos - prev).Magnitude
                if accumDist >= nextArrowAt then
                    setArrow(prev, pos)
                    nextArrowAt += ARROW_SPACING
                end
                prev = pos
            end
        end
    end

    function M.refresh()
        -- A folder removed from outside (Studio replaced the camera) took its lines with
        -- it.
        if _folder and not _folder.Parent then
            _folder = nil
            _pool = {}
            _arrowPool = {}
        end
        _poolUsed = 0
        _arrowsUsed = 0
        clearConns()
        if not _enabled then
            _arrowPoolUsed = 0
            hideExtra()
            return
        end

        local eligibleTransformed = {}
        -- Types that do not move (Beam, PointLight, Trail, screen types) are skipped.
        for _, item in ipairs(ctx.currentTransformed or {}) do
            if
                not (
                    item:IsA("Beam")
                    or item:IsA("Light")
                    or item:IsA("Sound")
                    or item:IsA("Trail")
                    or item:IsA("Highlight")
                    or item:IsA("PostProcessEffect")
                    or item:IsA("Atmosphere")
                    or item:IsA("ImageLabel")
                    or item:GetAttribute("IsLightning")
                    or item:GetAttribute("IsCameraShake")
                    or item:GetAttribute("IsRocks")
                    or item:GetAttribute("IsRope")
                    or item:GetAttribute("IsDistortion")
                    or item:GetAttribute("IsContainer")
                    or item:GetAttribute("IsMatte")
                    or item:GetAttribute("IsForce")
                    or item:GetAttribute("IsReactor")
                )
            then
                table.insert(eligibleTransformed, item)
            end
        end
        local selectionCount = #eligibleTransformed + #(ctx.selectedPEs or {})
        local variants = variantCount(selectionCount)
        local count = 0
        for _, item in ipairs(eligibleTransformed) do
            if count >= MAX_ITEMS then
                break
            end
            count += 1
            local ok, err = pcall(drawForTransformed, item, variants)
            if not ok then
                Log.warn("[MotionPreview] " .. tostring(item:GetFullName()) .. ": " .. tostring(err))
            end
        end
        for _, pe in ipairs(ctx.selectedPEs or {}) do
            if count >= MAX_ITEMS then
                break
            end
            count += 1
            local ok, err = pcall(drawForPE, pe, variants)
            if not ok then
                Log.warn("[MotionPreview] PE " .. tostring(pe:GetFullName()) .. ": " .. tostring(err))
            end
        end
        updateArrows()
        hideExtra()
    end

    function M.refreshDebounced()
        if _debounce then
            task.cancel(_debounce)
            _debounce = nil
        end
        _debounce = task.delay(DEBOUNCE, function()
            _debounce = nil
            M.refresh()
        end)
    end

    function M.setEnabled(on)
        _enabled = on
        if on and not _cameraConn then
            _cameraConn = game:GetService("RunService").RenderStepped:Connect(updateArrows)
        elseif not on and _cameraConn then
            _cameraConn:Disconnect()
            _cameraConn = nil
        end
        M.refresh()
    end

    function M.isEnabled()
        return _enabled
    end

    function M.cleanup()
        _enabled = false
        clearConns()
        if _cameraConn then
            _cameraConn:Disconnect()
            _cameraConn = nil
        end
        if _debounce then
            task.cancel(_debounce)
            _debounce = nil
        end
        if _folder then
            pcall(_folder.Destroy, _folder)
            _folder = nil
        end
        _pool = {}
        _poolUsed = 0
        _arrowPool = {}
        _arrowPoolUsed = 0
        _arrows = {}
        _arrowsUsed = 0
    end

    return M
end
