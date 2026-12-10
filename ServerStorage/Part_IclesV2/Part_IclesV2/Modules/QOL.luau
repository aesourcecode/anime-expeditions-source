--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The tools' logic: snapshot, resize, retime, shift and graph handles. Items and snapshots come in
    as arguments; no UI or selection. Requires only TypeRegistry.
      snapshotItem / snapshotSelection / restoreSnapshots(snapshots, scoped)
      applyResize(snapshots, factor, scaleShape), applyRetime(snapshots, factor)
      shiftItems / shiftPEs / shiftValue(op, val, value, scaleEnv, clamp), opHandles, handleHost
]]

local TypeRegistry = require(script.Parent.Part.TypeRegistry)

local QOL = {}

-- In a scoped restore (Randomizer Cancel), NIL_SENTINEL marks a key that was touched and
-- absent before, so it is cleared; a key not in the snapshot is skipped. Cancel.luau
-- reads it.
QOL.NIL_SENTINEL = {}

function QOL.scaleSequence(seq, factor, scaleEnv)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return seq
    end
    local kps = seq.Keypoints
    local new = {}
    for _, kp in ipairs(kps) do
        local env = scaleEnv and (kp.Envelope * factor) or kp.Envelope
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, kp.Value * factor, math.abs(env)))
    end
    return NumberSequence.new(new)
end

function QOL.shiftSequence(seq, amount, shiftEnv)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return seq
    end
    local kps = seq.Keypoints
    local new = {}
    for _, kp in ipairs(kps) do
        local env = shiftEnv and (kp.Envelope + amount) or kp.Envelope
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, kp.Value + amount, math.max(0, env)))
    end
    return NumberSequence.new(new)
end

-- Bezier handles: a graph edited with handles keeps them beside it as <key>_BezierHandles
-- (JSON, per keypoint: t, v, e, hix, hiy, hox, hoy). A tool that scales or shifts a graph
-- does the same to its handles; the editor also fits stored handles to their graph when
-- it opens (GraphEditor/Util.fitHandles).

-- Where an item's graph handles live: its config, else the item itself (a native emitter,
-- Trail or native Beam). A decal layer's or Blender state's live on the layer or state
-- (PopulateDecals, ClipSlots). Connectors and the Clipboard ask it too.
function QOL.handleHost(item)
    return TypeRegistry.getConfig(item) or item
end
local handleHost = QOL.handleHost

-- Handles JSON with every value taken through op / val as _opSeq takes a graph's
-- keypoints (envToo: the envelopes as well). nil for no handles or unreadable ones:
-- nothing is written.
function QOL.opHandles(op, val, json, envToo)
    if type(json) ~= "string" or json == "" then
        return nil
    end
    local HttpService = game:GetService("HttpService")
    local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
    if not ok or type(data) ~= "table" then
        return nil
    end
    local factor, amount = 1, 0
    if op == "x" then
        factor = val
    elseif op == "/" then
        factor = 1 / val
    elseif op == "+" then
        amount = val
    elseif op == "-" then
        amount = -val
    else
        return nil
    end
    for _, kp in ipairs(data) do
        if type(kp) == "table" and type(kp.v) == "number" then
            kp.v = kp.v * factor + amount
            if type(kp.hiy) == "number" then
                kp.hiy *= factor
            end
            if type(kp.hoy) == "number" then
                kp.hoy *= factor
            end
            if envToo and type(kp.e) == "number" then
                if amount ~= 0 then
                    kp.e = math.max(0, kp.e + amount)
                else
                    kp.e = math.abs(kp.e * factor)
                end
            end
        end
    end
    return HttpService:JSONEncode(data)
end

-- Graph `key`'s handles as the snapshot holds them, taken through op / val: a tool's
-- preview starts from the snapshot, as its graph does.
local function writeSnapshotHandles(item, snap, key, op, val)
    local handles = snap._bezierHandles
    local changed = handles and QOL.opHandles(op, val, handles[key .. "_BezierHandles"], false)
    if changed then
        handleHost(item):SetAttribute(key .. "_BezierHandles", changed)
    end
end

-- Each listed graph from its snapshot value, scaled by factor ("x") or divided by it
-- ("/"), its handles alike. Resize and Retime write their graphs through it.
local function scaleGraphsFrom(item, snap, keys, op, factor)
    if op == "/" and factor == 0 then
        return
    end
    local scale = factor
    if op == "/" then
        scale = 1 / factor
    end
    for _, k in ipairs(keys or {}) do
        if snap[k] and typeof(snap[k]) == "NumberSequence" then
            TypeRegistry.write(item, k, QOL.scaleSequence(snap[k], scale, false))
            writeSnapshotHandles(item, snap, k, op, factor)
        end
    end
end

-- The handles the item holds now, taken through op / val: the Shifter works on live
-- values.
local function shiftLiveHandles(item, key, op, val, envToo)
    local host = handleHost(item)
    local changed = QOL.opHandles(op, val, host:GetAttribute(key .. "_BezierHandles"), envToo)
    if changed then
        host:SetAttribute(key .. "_BezierHandles", changed)
    end
end

function QOL.scaleRange(r, factor)
    if not r or typeof(r) ~= "NumberRange" then
        return r
    end
    local a, b = r.Min * factor, r.Max * factor
    return NumberRange.new(math.min(a, b), math.max(a, b))
end

-- Scales a Vector3 or a Vector2 (ImageLabel.Acceleration); anything else passes through.
function QOL.scaleVector(v, factor)
    if not v then
        return v
    end
    local t = typeof(v)
    if t == "Vector3" or t == "Vector2" then
        return v * factor
    end
    return v
end
-- Same as scaleVector.
function QOL.scaleVector3(v, factor)
    return QOL.scaleVector(v, factor)
end

-- Keypoint values at 0 or more, each envelope within its value.
function QOL.clampSeqNonNeg(seq)
    local kps = seq.Keypoints
    local new = {}
    for _, kp in ipairs(kps) do
        local v = math.max(0, kp.Value)
        local e = math.max(0, math.min(kp.Envelope, v))
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, v, e))
    end
    return NumberSequence.new(new)
end

-- A PE's native properties, or a part-icle's TypeRegistry properties and PartSize.
function QOL.snapshotItem(item)
    local snap = {}
    if item:IsA("ParticleEmitter") then
        -- Every PE property the Randomizer rolls (RandomizerRules.PE_PROP_TYPES), or
        -- Cancel cannot restore it.
        for _, k in ipairs({ "Size", "Transparency", "Squash" }) do
            local ok, v = pcall(function()
                return item[k]
            end)
            if ok then
                snap[k] = v
            end
        end
        snap.Lifetime = item.Lifetime
        snap.Rate = item.Rate
        snap.Speed = item.Speed
        snap.RotSpeed = item.RotSpeed
        snap.Rotation = item.Rotation
        snap.Drag = item.Drag
        snap.Acceleration = item.Acceleration
        snap.SpreadAngle = item.SpreadAngle
        snap.FlipbookFramerate = item.FlipbookFramerate
        snap.Brightness = item.Brightness
        snap.LightEmission = item.LightEmission
        snap.LightInfluence = item.LightInfluence
        snap.ZOffset = item.ZOffset
        snap.VelocityInheritance = item.VelocityInheritance
        snap.TimeScale = item.TimeScale
        local ok2, c = pcall(function()
            return item.Color
        end)
        if ok2 then
            snap._peColor = c
        end
        -- Part-Icles' own emit timing attributes on a native PE.
        snap._emitDelay = item:GetAttribute("EmitDelay")
        snap._emitDuration = item:GetAttribute("EmitDuration")
        snap._emitCount = item:GetAttribute("EmitCount")
        -- Handles of the four graphs the editor wires for a raw PE, stored on the PE
        -- itself.
        local handleSnaps = {}
        for _, k in ipairs({ "Size", "Transparency", "Squash", "Color" }) do
            handleSnaps[k .. "_BezierHandles"] = item:GetAttribute(k .. "_BezierHandles")
        end
        snap._bezierHandles = handleSnaps
        return snap
    end
    local typeDef = TypeRegistry.getTypeFor(item)
    if not typeDef then
        return snap
    end
    if item:IsA("BasePart") and not item:IsA("Terrain") then
        snap.PartSize = item.Size
        -- Child attachments' CFrames, which resize scales.
        local attachSnaps = {}
        for _, child in ipairs(item:GetChildren()) do
            if child:IsA("Attachment") then
                attachSnaps[child] = child.CFrame
            end
        end
        if next(attachSnaps) then
            snap._attachCFrames = attachSnaps
        end
    end
    -- A Beam's or Trail's attachments' CFrames, which resize scales.
    if item:IsA("Beam") or item:IsA("Trail") then
        local attachSnaps = {}
        local a0 = item.Attachment0
        if a0 then
            attachSnaps[a0] = a0.CFrame
        end
        local a1 = item.Attachment1
        if a1 then
            attachSnaps[a1] = a1.CFrame
        end
        if next(attachSnaps) then
            snap._attachCFrames = attachSnaps
        end
    end
    for propName in pairs(typeDef.properties) do
        if propName ~= "Enabled" then
            snap[propName] = TypeRegistry.read(item, propName)
        end
    end
    -- Handles go with their graphs: Randomizer Cancel restores them (its preview clears
    -- them) and the tools scale them. Kept under `_bezierHandles`, apart from property
    -- keys.
    local host = handleHost(item)
    local handleSnaps = {}
    for propName in pairs(typeDef.properties) do
        local handleAttr = propName .. "_BezierHandles"
        handleSnaps[handleAttr] = host:GetAttribute(handleAttr)
    end
    snap._bezierHandles = handleSnaps
    local config = TypeRegistry.getConfig(item)
    if config then
        -- An optional property (TypeData) that is absent reads as its default above,
        -- which the tools scale; restoreSnapshots takes the attribute away again instead
        -- of stamping it.
        for propName, propDef in pairs(typeDef.properties) do
            if propDef.optional and config:GetAttribute(propDef.attrName or propName) == nil then
                snap._absent = snap._absent or {}
                snap._absent[propName] = true
            end
        end
    end
    -- Item-level emit timing, for retime and Randomizer Cancel.
    snap._emitDuration = item:GetAttribute("EmitDuration")
    snap._emitDelay = item:GetAttribute("EmitDelay")
    snap._emitCount = item:GetAttribute("EmitCount")
    return snap
end

-- scoped: only what each snap holds is restored (Randomizer Cancel, so other edits stay);
-- otherwise everything.
function QOL.restoreSnapshots(snapshots, scoped)
    local function shouldRestoreVirtual(snap, key)
        if scoped then
            return snap[key] ~= nil
        end
        return true
    end
    -- Scoped: NIL_SENTINEL clears the attribute.
    local function virtualValue(snap, key)
        local v = snap[key]
        if v == QOL.NIL_SENTINEL then
            return nil
        end
        return v
    end
    for item, snap in pairs(snapshots) do
        if not item.Parent then
            continue
        end
        if item:IsA("ParticleEmitter") then
            for _, k in ipairs({ "Size", "Transparency", "Squash" }) do
                if snap[k] ~= nil then
                    pcall(function()
                        item[k] = snap[k]
                    end)
                end
            end
            -- ~= nil so a 0 restores. Every PE property the Randomizer rolls is restored
            -- here.
            if snap.Lifetime ~= nil then
                item.Lifetime = snap.Lifetime
            end
            if snap.Rate ~= nil then
                item.Rate = snap.Rate
            end
            if snap.Speed ~= nil then
                item.Speed = snap.Speed
            end
            if snap.RotSpeed ~= nil then
                item.RotSpeed = snap.RotSpeed
            end
            if snap.Rotation ~= nil then
                item.Rotation = snap.Rotation
            end
            if snap.Drag ~= nil then
                item.Drag = snap.Drag
            end
            if snap.Acceleration ~= nil then
                item.Acceleration = snap.Acceleration
            end
            if snap.SpreadAngle ~= nil then
                item.SpreadAngle = snap.SpreadAngle
            end
            if snap.FlipbookFramerate ~= nil then
                item.FlipbookFramerate = snap.FlipbookFramerate
            end
            if snap.Brightness ~= nil then
                item.Brightness = snap.Brightness
            end
            if snap.LightEmission ~= nil then
                item.LightEmission = snap.LightEmission
            end
            if snap.LightInfluence ~= nil then
                item.LightInfluence = snap.LightInfluence
            end
            if snap.ZOffset ~= nil then
                item.ZOffset = snap.ZOffset
            end
            if snap.VelocityInheritance ~= nil then
                item.VelocityInheritance = snap.VelocityInheritance
            end
            if snap.TimeScale ~= nil then
                item.TimeScale = snap.TimeScale
            end
            if snap._peColor ~= nil then
                pcall(function()
                    item.Color = snap._peColor
                end)
            end
            -- nil means the attribute was absent, and SetAttribute(name, nil) restores
            -- that. Scoped mode skips keys the snap does not carry.
            if shouldRestoreVirtual(snap, "_emitDuration") then
                item:SetAttribute("EmitDuration", virtualValue(snap, "_emitDuration"))
            end
            if shouldRestoreVirtual(snap, "_emitDelay") then
                item:SetAttribute("EmitDelay", virtualValue(snap, "_emitDelay"))
            end
            if shouldRestoreVirtual(snap, "_emitCount") then
                item:SetAttribute("EmitCount", virtualValue(snap, "_emitCount"))
            end
            -- A PE's handles live on the PE itself.
            if snap._bezierHandles then
                for handleAttr, value in pairs(snap._bezierHandles) do
                    item:SetAttribute(handleAttr, value)
                end
            end
        else
            if snap.PartSize and item:IsA("BasePart") then
                item.Size = snap.PartSize
            end
            if snap._attachCFrames then
                for attach, origCF in pairs(snap._attachCFrames) do
                    if attach.Parent then
                        attach.CFrame = origCF
                    end
                end
            end
            local typeDef = TypeRegistry.getTypeFor(item)
            if typeDef then
                local absent = snap._absent
                local config = absent and TypeRegistry.getConfig(item)
                for propName, propDef in pairs(typeDef.properties) do
                    if config and absent[propName] then
                        config:SetAttribute(propDef.attrName or propName, nil)
                    elseif snap[propName] ~= nil then
                        TypeRegistry.write(item, propName, snap[propName])
                    end
                end
            end
            -- Handles the Randomizer preview cleared; nil stays absent.
            if snap._bezierHandles then
                local host = handleHost(item)
                for handleAttr, value in pairs(snap._bezierHandles) do
                    host:SetAttribute(handleAttr, value)
                end
            end
            -- Same for transformed items, except directAccess types: their Duration is a
            -- real Trail property, written above.
            if not (typeDef and typeDef.directAccess) then
                if shouldRestoreVirtual(snap, "_emitDuration") then
                    item:SetAttribute("EmitDuration", virtualValue(snap, "_emitDuration"))
                end
                if shouldRestoreVirtual(snap, "_emitDelay") then
                    item:SetAttribute("EmitDelay", virtualValue(snap, "_emitDelay"))
                end
                if shouldRestoreVirtual(snap, "_emitCount") then
                    item:SetAttribute("EmitCount", virtualValue(snap, "_emitCount"))
                end
            end
        end
    end
end

-- Resize of one transformed item from its snapshot: its type's resize lists, its part's
-- size and the attachments it holds.
local function resizeTransformed(item, snap, factor, scaleShape)
    local typeDef = TypeRegistry.getTypeFor(item)
    if not (typeDef and typeDef.resize) then
        return
    end
    scaleGraphsFrom(item, snap, typeDef.resize.scaleGraphs, "x", factor)
    scaleGraphsFrom(item, snap, typeDef.resize.divideGraphs, "/", factor)
    for _, k in ipairs(typeDef.resize.scaleVectors or {}) do
        if snap[k] then
            TypeRegistry.write(item, k, QOL.scaleVector(snap[k], factor))
        end
    end
    -- UDim2 scales both Scale and Offset (as _opUDim2's x does), for ImageLabel Position
    -- / Size.
    for _, k in ipairs(typeDef.resize.scaleUDim2s or {}) do
        if snap[k] and typeof(snap[k]) == "UDim2" then
            local u = snap[k]
            TypeRegistry.write(
                item,
                k,
                UDim2.new(u.X.Scale * factor, u.X.Offset * factor, u.Y.Scale * factor, u.Y.Offset * factor)
            )
        end
    end
    for _, k in ipairs(typeDef.resize.scaleRanges or {}) do
        if snap[k] and typeof(snap[k]) == "NumberRange" then
            TypeRegistry.write(item, k, NumberRange.new(snap[k].Min * factor, snap[k].Max * factor))
        end
    end
    for _, k in ipairs(typeDef.resize.scaleNumbers or {}) do
        if snap[k] and typeof(snap[k]) == "number" then
            TypeRegistry.write(item, k, snap[k] * factor)
        end
    end
    if item:IsA("BasePart") then
        if scaleShape and snap.PartSize then
            item.Size = snap.PartSize * factor
        elseif snap.PartSize then
            item.Size = snap.PartSize
        end
    end
    -- Positions scale, rotations stay.
    if snap._attachCFrames then
        for attach, origCF in pairs(snap._attachCFrames) do
            if attach.Parent then
                attach.CFrame = CFrame.new(origCF.Position * factor) * (origCF - origCF.Position)
            end
        end
    end
end

function QOL.applyResize(snapshots, factor, scaleShape)
    for item, snap in pairs(snapshots) do
        if not item.Parent then
            continue
        end
        if item:IsA("ParticleEmitter") then
            if snap.Size and typeof(snap.Size) == "NumberSequence" then
                item.Size = QOL.clampSeqNonNeg(QOL.scaleSequence(snap.Size, factor, false))
                writeSnapshotHandles(item, snap, "Size", "x", factor)
            end
            if snap.Speed then
                item.Speed = QOL.scaleRange(snap.Speed, factor)
            end
            if snap.Acceleration then
                item.Acceleration = QOL.scaleVector3(snap.Acceleration, factor)
            end
        else
            resizeTransformed(item, snap, factor, scaleShape)
        end
    end
end

-- A Trail's Duration ("5,2") scaled with its Lifetime.
function QOL.syncTrailDuration(item, snap, factor)
    local raw = snap.Duration
    if raw == nil then
        return
    end
    local text = tostring(raw)
    local vals = {}
    for v in text:gmatch("[^,]+") do
        local n = tonumber(v:match("^%s*(.+)%s*$"))
        if n then
            table.insert(vals, n)
        end
    end
    if #vals == 1 then
        TypeRegistry.write(item, "Duration", tostring(vals[1] / factor))
    elseif #vals >= 2 then
        TypeRegistry.write(item, "Duration", string.format("%.4g, %.4g", vals[1] / factor, vals[2] / factor))
    end
end

-- factor 2 is twice as fast: half the durations, double the rates.
function QOL.applyRetime(snapshots, factor)
    for item, snap in pairs(snapshots) do
        if not item.Parent then
            continue
        end
        if item:IsA("ParticleEmitter") then
            if snap.Lifetime then
                item.Lifetime = QOL.scaleRange(snap.Lifetime, 1 / factor)
            end
            if snap.Rate then
                item.Rate = snap.Rate * factor
            end
            if snap.Speed then
                item.Speed = QOL.scaleRange(snap.Speed, factor)
            end
            -- Drag is a per-second decay rate, so it follows the time factor like the
            -- typeDef.retime lists.
            if snap.Drag then
                item.Drag = snap.Drag * factor
            end
            if snap.RotSpeed then
                item.RotSpeed = QOL.scaleRange(snap.RotSpeed, factor)
            end
            if snap.FlipbookFramerate then
                item.FlipbookFramerate = QOL.scaleRange(snap.FlipbookFramerate, factor)
            end
            if snap.Acceleration then
                item.Acceleration = QOL.scaleVector3(snap.Acceleration, factor * factor)
            end
            if snap._emitDuration and snap._emitDuration ~= 0 then
                item:SetAttribute("EmitDuration", snap._emitDuration / factor)
            end
            if snap._emitDelay and snap._emitDelay ~= 0 then
                item:SetAttribute("EmitDelay", snap._emitDelay / factor)
            end
        else
            local typeDef = TypeRegistry.getTypeFor(item)
            if typeDef and typeDef.retime then
                for _, k in ipairs(typeDef.retime.divideRanges or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, QOL.scaleRange(snap[k], 1 / factor))
                    end
                end
                for _, k in ipairs(typeDef.retime.multiplyRanges or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, QOL.scaleRange(snap[k], factor))
                    end
                end
                for _, k in ipairs(typeDef.retime.divideNumbers or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, snap[k] / factor)
                    end
                end
                for _, k in ipairs(typeDef.retime.multiplyNumbers or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, snap[k] * factor)
                    end
                end
                scaleGraphsFrom(item, snap, typeDef.retime.multiplyGraphs, "x", factor)
                -- RotSpeed only in RotMode "Speed"; OverLife is an angle, not a rate.
                local rotMode = TypeRegistry.read(item, "RotMode")
                if rotMode == "Speed" then
                    scaleGraphsFrom(item, snap, typeDef.retime.rotSpeedGraphs, "x", factor)
                end
                for _, k in ipairs(typeDef.retime.squareVectors or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, QOL.scaleVector3(snap[k], factor * factor))
                    end
                end
                -- Scalar accelerations (studs/s²) scale by factor² like squareVectors.
                for _, k in ipairs(typeDef.retime.squareNumbers or {}) do
                    if snap[k] then
                        TypeRegistry.write(item, k, snap[k] * factor * factor)
                    end
                end
                for _, k in ipairs(typeDef.retime.squareRanges or {}) do
                    local range = snap[k]
                    if typeof(range) == "NumberRange" then
                        TypeRegistry.write(
                            item,
                            k,
                            NumberRange.new(range.Min * factor * factor, range.Max * factor * factor)
                        )
                    end
                end
                if typeDef.directAccess then
                    QOL.syncTrailDuration(item, snap, factor)
                else
                    -- Not for Trails: syncTrailDuration handles theirs.
                    if snap._emitDuration and snap._emitDuration ~= 0 then
                        item:SetAttribute("EmitDuration", snap._emitDuration / factor)
                    end
                    if snap._emitDelay and snap._emitDelay ~= 0 then
                        item:SetAttribute("EmitDelay", snap._emitDelay / factor)
                    end
                end
            end
        end
    end
end

local function _opNum(op, val, v)
    if op == "x" then
        return v * val
    elseif op == "/" then
        return v / val
    elseif op == "+" then
        return v + val
    elseif op == "-" then
        return v - val
    end
    return v
end

local function _opRange(op, val, r)
    if op == "x" then
        return QOL.scaleRange(r, val)
    elseif op == "/" then
        return QOL.scaleRange(r, 1 / val)
    elseif op == "+" then
        return NumberRange.new(r.Min + val, r.Max + val)
    elseif op == "-" then
        local a, b = r.Min - val, r.Max - val
        return NumberRange.new(math.min(a, b), math.max(a, b))
    end
    return r
end

-- scaleEnv: the envelope follows the value: multiplied under x and /, shifted under + and
-- -.
local function _opSeq(op, val, s, scaleEnv)
    if op == "x" then
        return QOL.scaleSequence(s, val, scaleEnv)
    elseif op == "/" then
        return QOL.scaleSequence(s, 1 / val, scaleEnv)
    elseif op == "+" then
        return QOL.shiftSequence(s, val, scaleEnv)
    elseif op == "-" then
        return QOL.shiftSequence(s, -val, scaleEnv)
    end
    return s
end

local function _opVec3(op, val, a)
    if op == "x" then
        return a * val
    elseif op == "/" then
        return a / val
    elseif op == "+" then
        return a + Vector3.new(val, val, val)
    elseif op == "-" then
        return a - Vector3.new(val, val, val)
    end
    return a
end

local function _opVec2(op, val, a)
    if op == "x" then
        return a * val
    elseif op == "/" then
        return a / val
    elseif op == "+" then
        return a + Vector2.new(val, val)
    elseif op == "-" then
        return a - Vector2.new(val, val)
    end
    return a
end

-- + and - shift Offset only (a pixel amount means nothing to Scale); x and / scale both.
local function _opUDim2(op, val, u)
    if op == "x" then
        return UDim2.new(u.X.Scale * val, u.X.Offset * val, u.Y.Scale * val, u.Y.Offset * val)
    elseif op == "/" then
        return UDim2.new(u.X.Scale / val, u.X.Offset / val, u.Y.Scale / val, u.Y.Offset / val)
    elseif op == "+" then
        return UDim2.new(u.X.Scale, u.X.Offset + val, u.Y.Scale, u.Y.Offset + val)
    elseif op == "-" then
        return UDim2.new(u.X.Scale, u.X.Offset - val, u.Y.Scale, u.Y.Offset - val)
    end
    return u
end

-- Keypoint values between 0 and 1, each envelope within both bounds.
function QOL.clampSeqUnit(seq)
    local new = {}
    for _, kp in ipairs(seq.Keypoints) do
        local v = math.clamp(kp.Value, 0, 1)
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, v, math.max(0, math.min(kp.Envelope, v, 1 - v))))
    end
    return NumberSequence.new(new)
end

-- One value shifted as shiftItems shifts a property: a number, NumberRange or
-- NumberSequence (anything else gives nil). clamp "nonNeg" keeps it at 0 or more, "unit"
-- between 0 and 1. ClipSlots' Blender states and decal layers shift through it
-- (ClipShiftFix).
function QOL.shiftValue(op, val, value, scaleEnv, clamp)
    local kind = typeof(value)
    if kind == "number" then
        local result = _opNum(op, val, value)
        if clamp == "unit" then
            return math.clamp(result, 0, 1)
        end
        if clamp == "nonNeg" then
            return math.max(0, result)
        end
        return result
    elseif kind == "NumberRange" then
        local result = _opRange(op, val, value)
        if clamp == "unit" then
            return NumberRange.new(math.clamp(result.Min, 0, 1), math.clamp(result.Max, 0, 1))
        end
        if clamp == "nonNeg" then
            return NumberRange.new(math.max(0, result.Min), math.max(0, result.Max))
        end
        return result
    elseif kind == "NumberSequence" then
        local result = _opSeq(op, val, value, scaleEnv)
        if clamp == "unit" then
            return QOL.clampSeqUnit(result)
        end
        if clamp == "nonNeg" then
            return QOL.clampSeqNonNeg(result)
        end
        return result
    end
    return nil
end

-- A Trail's Duration range string, shifted value by value.
function QOL.shiftTrailDuration(item, op, val)
    local raw = TypeRegistry.read(item, "Duration")
    if raw == nil then
        return
    end
    local text = tostring(raw)
    local vals = {}
    for v in text:gmatch("[^,]+") do
        local n = tonumber(v:match("^%s*(.+)%s*$"))
        if n then
            table.insert(vals, n)
        end
    end
    if #vals == 1 then
        TypeRegistry.write(item, "Duration", tostring(math.max(0, _opNum(op, val, vals[1]))))
    elseif #vals >= 2 then
        local r1, r2 = math.max(0, _opNum(op, val, vals[1])), math.max(0, _opNum(op, val, vals[2]))
        TypeRegistry.write(item, "Duration", string.format("%.4g, %.4g", r1, r2))
    end
end

-- op: "x" | "/" | "+" | "-"
function QOL.shiftItems(items, propNames, op, val, scaleEnv)
    if op == "/" and val == 0 then
        return
    end

    for _, item in ipairs(items) do
        local typeDef = TypeRegistry.getTypeFor(item)
        if not typeDef then
            continue
        end
        for _, n in ipairs(propNames) do
            local propDef = typeDef.properties[n]
            if not propDef then
                -- Else an item-level attribute (EmitCount, EmitDelay, EmitDuration).
                local av = item:GetAttribute(n)
                if av ~= nil and typeof(av) == "number" then
                    item:SetAttribute(n, math.max(0, _opNum(op, val, av)))
                end
                continue
            end
            local v = TypeRegistry.read(item, n)
            if v == nil then
                continue
            end
            local nonNeg = TypeRegistry.isNonNegative(propDef)
            local kind = typeof(v)
            if kind == "NumberSequence" or kind == "NumberRange" or kind == "number" then
                TypeRegistry.write(item, n, QOL.shiftValue(op, val, v, scaleEnv, nonNeg and "nonNeg" or nil))
                if kind == "NumberSequence" then
                    shiftLiveHandles(item, n, op, val, scaleEnv)
                end
            elseif kind == "ColorSequence" then
                -- Colours are not shifted.
            elseif typeof(v) == "Vector3" then
                local result = _opVec3(op, val, v)
                if nonNeg then
                    result = Vector3.new(math.max(0, result.X), math.max(0, result.Y), math.max(0, result.Z))
                end
                TypeRegistry.write(item, n, result)
            elseif typeof(v) == "Vector2" then
                local result = _opVec2(op, val, v)
                if nonNeg then
                    result = Vector2.new(math.max(0, result.X), math.max(0, result.Y))
                end
                TypeRegistry.write(item, n, result)
            elseif typeof(v) == "UDim2" then
                TypeRegistry.write(item, n, _opUDim2(op, val, v))
            elseif typeof(v) == "string" and propDef.attribute then
                QOL.shiftTrailDuration(item, op, val)
            end
        end
    end
end

-- Native PE properties kept at 0 or more: the engine draws a negative as 0 but keeps it
-- stored, which breaks later shifts. RotSpeed is left out: a negative one spins the other
-- way.
local PE_NONNEG_PROPS = {
    Size = true,
    Rate = true,
    Lifetime = true,
    Drag = true,
    FlipbookFramerate = true,
    Brightness = true,
    TimeScale = true,
    LightEmission = true,
    LightInfluence = true,
    VelocityInheritance = true
}

-- scalarUnit native PE props - clamp scalar shifts at upper bound 1.0 too.
local PE_UNIT_PROPS = {
    LightEmission = true,
    LightInfluence = true,
    VelocityInheritance = true
}

function QOL.shiftPEs(items, propNames, op, val, scaleEnv)
    if op == "/" and val == 0 then
        return
    end

    for _, item in ipairs(items) do
        for _, n in ipairs(propNames) do
            local nonNeg = PE_NONNEG_PROPS[n] == true
            local unitCap = PE_UNIT_PROPS[n] == true
            local ok, g = pcall(function()
                return item[n]
            end)
            if not ok or g == nil then
                -- Else an item-level attribute (EmitCount, EmitDelay, EmitDuration).
                local av = item:GetAttribute(n)
                if av ~= nil and typeof(av) == "number" then
                    item:SetAttribute(n, math.max(0, _opNum(op, val, av)))
                end
                continue
            end
            if typeof(g) == "NumberSequence" then
                local result = _opSeq(op, val, g, scaleEnv)
                if nonNeg then
                    result = QOL.clampSeqNonNeg(result)
                end
                pcall(function()
                    item[n] = result
                end)
                shiftLiveHandles(item, n, op, val, scaleEnv)
            elseif typeof(g) == "NumberRange" then
                local result = _opRange(op, val, g)
                if nonNeg then
                    result = NumberRange.new(math.max(0, result.Min), math.max(0, result.Max))
                end
                pcall(function()
                    item[n] = result
                end)
            elseif typeof(g) == "number" then
                local result = _opNum(op, val, g)
                if nonNeg then
                    result = math.max(0, result)
                end
                if unitCap then
                    result = math.min(1, result)
                end
                pcall(function()
                    item[n] = result
                end)
            elseif typeof(g) == "Vector2" then
                -- SpreadAngle, the PE's one Vector2: both parts kept at 0 or more.
                local result = Vector2.new(_opNum(op, val, g.X), _opNum(op, val, g.Y))
                if nonNeg or n == "SpreadAngle" then
                    result = Vector2.new(math.max(0, result.X), math.max(0, result.Y))
                end
                pcall(function()
                    item[n] = result
                end)
            elseif typeof(g) == "Vector3" then
                pcall(function()
                    item[n] = _opVec3(op, val, g)
                end)
            end
        end
    end
end

-- GraphBlender colour snapshots (Beam blender states; HueShift shifts them)

function QOL.snapshotBlender(beam)
    local gb = beam:FindFirstChild("GraphBlender")
    if not gb then
        return nil
    end
    local snaps = {}
    for _, child in ipairs(gb:GetChildren()) do
        if child:IsA("Configuration") then
            local color = child:GetAttribute("Color")
            if color then
                table.insert(snaps, { config = child, origColor = color })
            end
        end
    end
    return #snaps > 0 and snaps or nil
end

-- What a tool (Resize, Retime, Hue) works on for a selection. `seeds` is a list of lists
-- of items; with `withDescendants`, each transformed seed adds the transformed items and
-- ParticleEmitters nested in it (asked of the engine). Every Beam and Trail part-icle
-- among them also gets its GraphBlender's colours snapshotted, which it draws instead of
-- its config's. Returns items, snapshots, blenderSnapshots.
function QOL.snapshotSelection(seeds, transformedSeeds, withDescendants)
    local items, seen = {}, {}
    for _, bucket in ipairs(seeds) do
        for _, item in ipairs(bucket) do
            if not seen[item] then
                table.insert(items, item)
                seen[item] = true
            end
        end
    end
    if withDescendants then
        for _, item in ipairs(transformedSeeds) do
            -- An instance matching both selectors comes back twice: `seen` keeps it once.
            for _, nested in ipairs(item:QueryDescendants("[$Transformed], ParticleEmitter")) do
                if (nested:GetAttribute("Transformed") or nested:IsA("ParticleEmitter")) and not seen[nested] then
                    table.insert(items, nested)
                    seen[nested] = true
                end
            end
        end
    end
    local snapshots, blenderSnapshots = {}, {}
    for _, item in ipairs(items) do
        snapshots[item] = QOL.snapshotItem(item)
        if (item:IsA("Beam") or item:IsA("Trail")) and item:FindFirstChild(TypeRegistry.CONFIG_NAME) then
            blenderSnapshots[item] = QOL.snapshotBlender(item)
        end
    end
    return items, snapshots, blenderSnapshots
end

function QOL.restoreBlenderSnapshots(blenderSnapshots)
    for _, snaps in pairs(blenderSnapshots) do
        for _, s in ipairs(snaps) do
            if s.config and s.config.Parent then
                pcall(function()
                    s.config:SetAttribute("Color", s.origColor)
                end)
            end
        end
    end
end

return QOL
