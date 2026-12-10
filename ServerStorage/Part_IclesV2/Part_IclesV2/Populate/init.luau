--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Populate: fills each type's Properties section from the selected items.
    (ctx) -> Populate, with populate<X>(items) per selection bucket (PropertyCatalog.SECTIONS).
    Part, Beam, PointLight and the screen types are here; the other types are in the sub-modules.
]]

local initPopulateExtra = require(script.PopulateExtra)
local initPopulateLightning = require(script.PopulateLightning)
local initPopulateCameraShake = require(script.PopulateCameraShake)
local initPopulateSound = require(script.PopulateSound)
local initPopulateRocks = require(script.PopulateRocks)
local initPopulateRope = require(script.PopulateRope)
local initPopulateDistortion = require(script.PopulateDistortion)
local initPopulateContainer = require(script.PopulateContainer)
local initPopulateMatte = require(script.PopulateMatte)
local initPopulateForce = require(script.PopulateForce)
local initPopulateReactor = require(script.PopulateReactor)
local ImageSheetSize = require(script.Parent.ImageSheetSize)
local EventsPopulate = require(script.EventsPopulate)
local setEmitType = require(script.PopulateEmitType)

return function(ctx)
    local UI = ctx.UI
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util

    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local getPEGraph = util.getPEGraph
    local Th = ctx.UIBuilder.Theme
    local _sTR = util.setToggleState
    local function setToggleState(t, s)
        _sTR(t, s, Th)
    end
    local _sTM = util.setToggleMixed
    local function setToggleMixed(t)
        _sTM(t, Th)
    end
    -- Toggle helpers that carry the Theme, the shape EventsPopulate needs: raw ctx.util
    -- lacks it.
    local evHelpers = { setToggleState = setToggleState, setToggleMixed = setToggleMixed }

    local refreshEvenDots = require(script.EvenDots)(Th, readProp)
    local refreshLinkAxes = require(script.LinkAxes)
    local populateLinkRows = require(script.LinkRows)
    local getInstancePath = util.getInstancePath
    local getCommonFromItems = util.getCommonFromItems
    local setInputValue = util.setInputValue
    local setInputRange = util.setInputRange
    local setInputVec = util.setInputVec
    local populateGraphInput = util.populateGraphInput
    local populateColorInput = util.populateColorInput

    local Populate = {}
    -- A "PreloadTexture" toggle row from the item attribute the selection shares.
    local function syncPreloadToggle(ref, items)
        if not ref or not ref.PreloadTexture or not ref.PreloadTexture.toggle then
            return
        end
        local pl, plV = getCommonFromItems(items, function(it)
            return it:GetAttribute("PreloadTexture") == true
        end)
        if plV then
            setToggleMixed(ref.PreloadTexture.toggle)
        else
            setToggleState(ref.PreloadTexture.toggle, pl or false)
        end
    end
    Populate._syncPreloadToggle = syncPreloadToggle

    local function setDropdown(ref, items, fn)
        if not ref or not ref.dropdown then
            return nil, false
        end
        local val, v = getCommonFromItems(items, fn)
        ref.dropdown.Text = v and "~" or (val and (typeof(val) == "EnumItem" and val.Name or tostring(val)) or "-")
        return val, v
    end
    local function setAttrDropdown(ref, items, attr, default)
        if not ref or not ref.dropdown then
            return nil, false
        end
        local val, v = getCommonFromItems(items, function(it)
            return it:GetAttribute(attr) or default
        end)
        ref.dropdown.Text = v and "~" or (val or "-")
        return val, v
    end

    local function getEmitParent(item)
        local ep = item:FindFirstChild("EmitParent")
        return ep and ep:IsA("ObjectValue") and ep.Value or nil
    end
    Populate.getEmitParent = getEmitParent
    local function getLink(item)
        local lk = item:FindFirstChild("Link")
        return lk and lk:IsA("ObjectValue") and lk.Value or nil
    end
    Populate.getLink = getLink
    -- What Populate/LinkRows needs; shared with the sub-modules through subHelpers.
    local linkRowHelpers = {
        getCommonFromItems = getCommonFromItems,
        getInstancePath = getInstancePath,
        getLink = getLink,
        setAttrDropdown = setAttrDropdown,
        refreshLinkAxes = refreshLinkAxes
    }
    local function getAccelTarget(item)
        local at = item:FindFirstChild("AccelTarget")
        return at and at:IsA("ObjectValue") and at.Value or nil
    end
    Populate.getAccelTarget = getAccelTarget
    local function getShapePart(item)
        local sp = item:FindFirstChild("ShapePart")
        return sp and sp:IsA("ObjectValue") and sp.Value or nil
    end
    Populate.getShapePart = getShapePart

    -- PopulateDecals and PopulateMeshFrames wrap this, so their sections refresh with
    -- every Part fill.
    function Populate.populateParts(items)
        if not UI or not UI.Part or #items == 0 then
            return
        end
        local P = UI.Part
        for _, k in ipairs({ "Speed", "Transparency", "Brightness", "AccelStrength", "Timescale", "Turbulence" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if P[k] and P[k].input then
                    P[k].input.Text = "~"
                end
            else
                populateGraphInput(P[k], gv)
            end
        end
        local rsRef = P.RotSpeed
        if rsRef and rsRef.input then
            local primary = rsRef.getPrimary and rsRef.getPrimary()
            if primary then
                local rv, rm = getCommonFromItems(items, function(it)
                    return readProp(it, primary)
                end)
                if rm then
                    rsRef.input.Text = "~"
                else
                    populateGraphInput(rsRef, rv)
                end
            else
                rsRef.input.Text = ""
            end
        end
        local poRef = P.PosOffset
        if poRef and poRef.input then
            local primary = poRef.getPrimary and poRef.getPrimary()
            if primary then
                local rv, rm = getCommonFromItems(items, function(it)
                    return readProp(it, primary)
                end)
                if rm then
                    poRef.input.Text = "~"
                else
                    populateGraphInput(poRef, rv)
                end
            else
                poRef.input.Text = ""
            end
        end
        local cv, cm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if cm then
            if P.Color and P.Color.input then
                P.Color.input.Text = "~"
            end
            if P.Color and P.Color.swatch then
                P.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(P.Color, cv)
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(P.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(P.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if P.Enabled and P.Enabled.toggle then
            if enV then
                setToggleMixed(P.Enabled.toggle)
            else
                setToggleState(P.Enabled.toggle, en or false)
            end
        end
        local eMode = setAttrDropdown(P.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(P, items)
        local isAnim = eMode == "Animate"
        if P.Enabled and P.Enabled.toggle then
            P.Enabled.row.Visible = not isAnim
        end
        if P.Rate and P.Rate.input then
            P.Rate.row.Visible = not isAnim
        end
        local aLoop, aLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if P.AnimateLoop and P.AnimateLoop.toggle then
            if aLoopV then
                setToggleMixed(P.AnimateLoop.toggle)
            else
                setToggleState(P.AnimateLoop.toggle, aLoop or false)
            end
            P.AnimateLoop.row.Visible = (eMode == "Animate")
        end
        setDropdown(P.RotMode, items, function(it)
            return readProp(it, "RotMode")
        end)
        setDropdown(P.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        setDropdown(P.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        setDropdown(P.DisplacementMode, items, function(it)
            return readProp(it, "DisplacementMode")
        end)
        setDropdown(P.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        setDropdown(P.Material, items, function(it)
            local rt = it:FindFirstChild("RenderTemplate")
            return rt and rt:IsA("BasePart") and rt.Material or nil
        end)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(P.SpreadAngle, sa, saV, 2)
        local acc, accV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(P.Acceleration, acc, accV, 3)
        local drag, dragV = getCommonFromItems(items, function(it)
            return readProp(it, "Drag")
        end)
        setInputValue(P.Drag, drag, dragV)
        local tf, tfV = getCommonFromItems(items, function(it)
            return readProp(it, "TurbulenceFrequency")
        end)
        setInputValue(P.TurbulenceFrequency, tf, tfV)
        local cs, csV = getCommonFromItems(items, function(it)
            return readProp(it, "CastShadow")
        end)
        if P.CastShadow and P.CastShadow.toggle then
            if csV then
                setToggleMixed(P.CastShadow.toggle)
            else
                setToggleState(P.CastShadow.toggle, cs or false)
            end
        end
        setDropdown(P.DirMode, items, function(it)
            return readProp(it, "DirMode")
        end)
        setDropdown(P.Orientation, items, function(it)
            return readProp(it, "Orientation")
        end)
        local zo, zoV = getCommonFromItems(items, function(it)
            return readProp(it, "ZOffset")
        end)
        setInputValue(P.ZOffset, zo, zoV)
        local im, imV = getCommonFromItems(items, function(it)
            return readProp(it, "InvertMotion")
        end)
        if P.InvertMotion and P.InvertMotion.toggle then
            if imV then
                setToggleMixed(P.InvertMotion.toggle)
            else
                setToggleState(P.InvertMotion.toggle, im or false)
            end
        end
        local poolP, poolPV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if P.Pool and P.Pool.toggle then
            if poolPV then
                setToggleMixed(P.Pool.toggle)
            else
                setToggleState(P.Pool.toggle, poolP ~= false)
            end
        end
        local fr, frV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookReverse")
        end)
        if P.FlipReverse and P.FlipReverse.toggle then
            if frV then
                setToggleMixed(P.FlipReverse.toggle)
            else
                setToggleState(P.FlipReverse.toggle, fr or false)
            end
        end
        -- The raw attribute: "" is None (picked by the user, and the runtime then skips
        -- the flipbook), nil is unset.
        local function readFlipText(it)
            local cfg = TypeRegistry.getConfig(it)
            if not cfg then
                return nil
            end
            local raw = cfg:GetAttribute("FlipbookMode")
            return raw
        end
        local rawFm, rawFmV = getCommonFromItems(items, readFlipText)
        local fm, fmV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookMode")
        end)
        local isOneShot = (not fmV) and fm == Enum.ParticleFlipbookMode.OneShot
        -- Filled, not just shown, so a Part with other flipbook values never shows stale
        -- ones.
        if P.FlipFramerate and P.FlipFramerate.input then
            P.FlipFramerate.row.Visible = not isOneShot
            -- readProp takes the TypeData name (FlipbookFramerate), not the UI key
            -- (FlipFramerate).
            local ff, ffV = getCommonFromItems(items, function(it)
                return readProp(it, "FlipbookFramerate")
            end)
            setInputRange(P.FlipFramerate, ff, ffV)
        end
        if P.FlipStartRandom and P.FlipStartRandom.toggle then
            local fsr, fsrV = getCommonFromItems(items, function(it)
                return readProp(it, "FlipbookStartRandom")
            end)
            if fsrV then
                setToggleMixed(P.FlipStartRandom.toggle)
            else
                P.FlipStartRandom.toggle:SetAttribute("IsOn", fsr == true)
            end
        end
        if P.FlipMode and P.FlipMode.dropdown then
            P.FlipMode.dropdown.Text = (fmV or rawFmV) and "~"
                or (rawFm == "" and "None")
                or (fm and fm.Name)
                or "OneShot"
        end
        local rx, rxV = getCommonFromItems(items, function(it)
            return readProp(it, "RotX")
        end)
        setInputRange(P.RotX, rx, rxV)
        local ry, ryV = getCommonFromItems(items, function(it)
            return readProp(it, "RotY")
        end)
        setInputRange(P.RotY, ry, ryV)
        local rz, rzV = getCommonFromItems(items, function(it)
            return readProp(it, "RotZ")
        end)
        setInputRange(P.RotZ, rz, rzV)
        local rec, recV = getCommonFromItems(items, function(it)
            return readProp(it, "RotationEvenCycle")
        end)
        setInputRange(P.RotationEvenCycle, rec, recV)
        local pec, pecV = getCommonFromItems(items, function(it)
            return readProp(it, "PositionEvenCycle")
        end)
        setInputRange(P.PositionEvenCycle, pec, pecV)
        util.applyCycleVisibility(P, items, readProp)
        if P.Texture and P.Texture.input then
            if #items > 1 then
                P.Texture.input.Text = "~"
            else
                P.Texture.input.Text = readProp(items[1], "Texture") or ""
            end
        end
        local le, leV = getCommonFromItems(items, function(it)
            return readProp(it, "LightEmission")
        end)
        setInputValue(P.LightEmission, le, leV)
        local li, liV = getCommonFromItems(items, function(it)
            return readProp(it, "LightInfluence")
        end)
        setInputValue(P.LightInfluence, li, liV)
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(P.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(P.Linger, pl, plV)
        if P.EmitParent and P.EmitParent.label then
            local ep, epM = getCommonFromItems(items, function(it)
                return getEmitParent(it)
            end)
            P.EmitParent.label.Text = epM and "~" or getInstancePath(ep)
        end
        populateLinkRows(P, items, linkRowHelpers)
        if P.AccelTarget and P.AccelTarget.label then
            local at, atM = getCommonFromItems(items, function(it)
                return getAccelTarget(it)
            end)
            P.AccelTarget.label.Text = atM and "~" or getInstancePath(at)
        end
        if P.ShapePart and P.ShapePart.label then
            local sp, spM = getCommonFromItems(items, function(it)
                return getShapePart(it)
            end)
            P.ShapePart.label.Text = spM and "~" or getInstancePath(sp)
        end
        if P.AccelerationTowardsInstance and P.AccelerationTowardsInstance.toggle then
            local atVal, atMulti = getCommonFromItems(items, function(it)
                return readProp(it, "AccelerationTowardsInstance")
            end)
            if atMulti then
                setToggleMixed(P.AccelerationTowardsInstance.toggle)
            else
                setToggleState(P.AccelerationTowardsInstance.toggle, atVal or false)
            end
            if P.AccelerationTowardsInstance.fields then
                P.AccelerationTowardsInstance.fields.Visible = (not atMulti) and (atVal == true)
            end
        end
        -- UseShape is a boolean attribute that gates the shape branch in Emit.
        if P.UseShape and P.UseShape.toggle then
            local usVal, usMulti = getCommonFromItems(items, function(it)
                return readProp(it, "UseShape")
            end)
            if usMulti then
                setToggleMixed(P.UseShape.toggle)
            else
                setToggleState(P.UseShape.toggle, usVal == true)
            end
            if P.UseShape.fields then
                P.UseShape.fields.Visible = (not usMulti) and (usVal == true)
            end
        end
        -- Shape and ShapeInOut are in the config, not on the item: setAttrDropdown would
        -- miss them.
        setDropdown(P.Shape, items, function(it)
            return readProp(it, "Shape")
        end)
        setDropdown(P.ShapeInOut, items, function(it)
            return readProp(it, "ShapeInOut")
        end)
        if P.ShapePartial and P.ShapePartial.input then
            local sp, spV = getCommonFromItems(items, function(it)
                return readProp(it, "ShapePartial")
            end)
            setInputValue(P.ShapePartial, sp, spV)
        end
        if P.LookAtInitially and P.LookAtInitially.toggle then
            local laVal, laMulti = getCommonFromItems(items, function(it)
                return readProp(it, "LookAtInitially")
            end)
            if laMulti then
                setToggleMixed(P.LookAtInitially.toggle)
            else
                setToggleState(P.LookAtInitially.toggle, laVal == true)
            end
        end
        syncPreloadToggle(P, items)
        -- Pos and Rot share one input switched by the axis pills, so a selection change
        -- or undo must refresh its text.
        if P.Rot and P.Rot.refresh then
            P.Rot.refresh()
        end
        if P.Pos and P.Pos.refresh then
            P.Pos.refresh()
        end
        if P.Size and P.Size.refresh then
            P.Size.refresh()
        end
        if P.RotSpeed and P.RotSpeed.refresh then
            P.RotSpeed.refresh()
        end
        if P.PosOffset and P.PosOffset.refresh then
            P.PosOffset.refresh()
        end
        refreshEvenDots(P, "Rot", items)
        refreshEvenDots(P, "Pos", items)
        -- The Reactor group: PopulateReactor, which shares the rows with the Reactors
        -- section.
        Populate.populateReacting(items)
        EventsPopulate.populate(P, items, evHelpers)
    end

    function Populate.populateBeams(items)
        if not UI or not UI.Beam or #items == 0 then
            return
        end
        local B = UI.Beam
        for _, k in ipairs({
            "Transparency",
            "Width0",
            "Width1",
            "TextureSpeed",
            "CurveSize0",
            "CurveSize1",
            "Brightness",
            "LightEmission",
            "LightInfluence",
            "Segments",
            "TextureLength",
            "Timescale"
        }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if B[k] and B[k].input then
                    B[k].input.Text = "~"
                end
            else
                populateGraphInput(B[k], gv)
            end
        end
        local bcv, bcm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if bcm then
            if B.Color and B.Color.input then
                B.Color.input.Text = "~"
            end
            if B.Color and B.Color.swatch then
                B.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(B.Color, bcv)
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(B.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(B.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if B.Enabled and B.Enabled.toggle then
            if enV then
                setToggleMixed(B.Enabled.toggle)
            else
                setToggleState(B.Enabled.toggle, en or false)
            end
        end
        local beMode = setAttrDropdown(B.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(B, items)
        local bIsAnim = beMode == "Animate"
        if B.Enabled and B.Enabled.toggle then
            B.Enabled.row.Visible = not bIsAnim
        end
        if B.Rate and B.Rate.input then
            B.Rate.row.Visible = not bIsAnim
        end
        local baLoop, baLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if B.AnimateLoop and B.AnimateLoop.toggle then
            if baLoopV then
                setToggleMixed(B.AnimateLoop.toggle)
            else
                setToggleState(B.AnimateLoop.toggle, baLoop or false)
            end
            B.AnimateLoop.row.Visible = (beMode == "Animate")
        end
        if B.Texture and B.Texture.input then
            -- Beam.Texture is a native property, read from the RenderTemplate that
            -- emitted clones copy; the source Beam when there is none.
            if #items > 1 then
                B.Texture.input.Text = "~"
            else
                local b = items[1]
                local rt = b and b:FindFirstChild("RenderTemplate")
                local val = (rt and rt:IsA("Beam") and rt.Texture) or (b and b.Texture) or ""
                B.Texture.input.Text = val
            end
        end
        local fc, fcV = getCommonFromItems(items, function(it)
            return readProp(it, "FaceCamera")
        end)
        if B.FaceCamera and B.FaceCamera.toggle then
            if fcV then
                setToggleMixed(B.FaceCamera.toggle)
            else
                setToggleState(B.FaceCamera.toggle, fc or false)
            end
        end
        local poolB, poolBV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if B.Pool and B.Pool.toggle then
            if poolBV then
                setToggleMixed(B.Pool.toggle)
            else
                setToggleState(B.Pool.toggle, poolB ~= false)
            end
        end
        local zo, zoV = getCommonFromItems(items, function(it)
            return readProp(it, "ZOffset")
        end)
        setInputValue(B.ZOffset, zo, zoV)
        local tm, tmV = getCommonFromItems(items, function(it)
            return readProp(it, "TextureMode")
        end)
        if B.TextureMode and B.TextureMode.dropdown then
            B.TextureMode.dropdown.Text = tmV and "~" or (tm and tm.Name or "Stretch")
        end
        local bfr, bfrV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookReverse")
        end)
        if B.FlipReverse and B.FlipReverse.toggle then
            if bfrV then
                setToggleMixed(B.FlipReverse.toggle)
            else
                setToggleState(B.FlipReverse.toggle, bfr or false)
            end
        end
        -- "" in BeamFlipbookMode is None.
        local function readBeamFlipText(it)
            local cfg = TypeRegistry.getConfig(it)
            if not cfg then
                return nil
            end
            return cfg:GetAttribute("BeamFlipbookMode")
        end
        local rawBfm, rawBfmV = getCommonFromItems(items, readBeamFlipText)
        local bfm, bfmV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookMode")
        end)
        local bIsOneShot = (not bfmV) and bfm == Enum.ParticleFlipbookMode.OneShot
        if B.FlipFramerate and B.FlipFramerate.input then
            B.FlipFramerate.row.Visible = not bIsOneShot
            -- readProp resolves the TypeData name (attribute BeamFlipbookFramerate).
            local bff, bffV = getCommonFromItems(items, function(it)
                return readProp(it, "FlipbookFramerate")
            end)
            setInputRange(B.FlipFramerate, bff, bffV)
        end
        if B.FlipStartRandom and B.FlipStartRandom.toggle then
            local bfsr, bfsrV = getCommonFromItems(items, function(it)
                return readProp(it, "FlipbookStartRandom")
            end)
            if bfsrV then
                setToggleMixed(B.FlipStartRandom.toggle)
            else
                B.FlipStartRandom.toggle:SetAttribute("IsOn", bfsr == true)
            end
        end
        if B.FlipMode and B.FlipMode.dropdown then
            B.FlipMode.dropdown.Text = (bfmV or rawBfmV) and "~"
                or (rawBfm == "" and "None")
                or (bfm and bfm.Name)
                or "OneShot"
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(B.Keyframes, kf, kfV)
        if B.EmitParent and B.EmitParent.label then
            B.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        -- Read from the RenderTemplate, which emitted clones copy; the source Beam when
        -- there is none.
        if B.Attachment0 and B.Attachment0.label then
            local b = items[1]
            local rt = b and b:FindFirstChild("RenderTemplate")
            B.Attachment0.label.Text =
                getInstancePath((rt and rt:IsA("Beam") and rt.Attachment0) or (b and b.Attachment0) or nil)
        end
        if B.Attachment1 and B.Attachment1.label then
            local b = items[1]
            local rt = b and b:FindFirstChild("RenderTemplate")
            B.Attachment1.label.Text =
                getInstancePath((rt and rt:IsA("Beam") and rt.Attachment1) or (b and b.Attachment1) or nil)
        end
        Populate.populateBlender(items)
        syncPreloadToggle(B, items)
        EventsPopulate.populate(B, items, evHelpers)
    end

    -- Populate.populateBlender is set by PopulateBlender after this module returns.

    function Populate.populatePointLights(items)
        if not UI or not UI.PointLight or #items == 0 then
            return
        end
        local PL = UI.PointLight
        setEmitType(PL, items)
        -- Angle and Face mean something only on cone lights.
        local anyCone = false
        for _, it in ipairs(items) do
            if it:IsA("SpotLight") or it:IsA("SurfaceLight") then
                anyCone = true
                break
            end
        end
        if PL.Angle and PL.Angle.row then
            PL.Angle.row.Visible = anyCone
        end
        if PL.Face and PL.Face.row then
            PL.Face.row.Visible = anyCone
        end
        local face, faceV = getCommonFromItems(items, function(it)
            local e = readProp(it, "Face")
            return e and e.Name or "Front"
        end)
        if PL.Face and PL.Face.dropdown then
            PL.Face.dropdown.Text = faceV and "~" or (face or "Front")
        end
        for _, k in ipairs({ "Range", "Brightness", "Angle", "Timescale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if PL[k] and PL[k].input then
                    PL[k].input.Text = "~"
                end
            else
                populateGraphInput(PL[k], gv)
            end
        end
        local plcv, plcm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if plcm then
            if PL.Color and PL.Color.input then
                PL.Color.input.Text = "~"
            end
            if PL.Color and PL.Color.swatch then
                PL.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(PL.Color, plcv)
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(PL.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(PL.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if PL.Enabled and PL.Enabled.toggle then
            if enV then
                setToggleMixed(PL.Enabled.toggle)
            else
                setToggleState(PL.Enabled.toggle, en or false)
            end
        end
        local sh, shV = getCommonFromItems(items, function(it)
            return readProp(it, "Shadows")
        end)
        if PL.Shadows and PL.Shadows.toggle then
            if shV then
                setToggleMixed(PL.Shadows.toggle)
            else
                setToggleState(PL.Shadows.toggle, sh or false)
            end
        end
        local poolPL, poolPLV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if PL.Pool and PL.Pool.toggle then
            if poolPLV then
                setToggleMixed(PL.Pool.toggle)
            else
                setToggleState(PL.Pool.toggle, poolPL ~= false)
            end
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(PL.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(PL.Linger, pl, plV)
        if PL.EmitParent and PL.EmitParent.label then
            PL.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        EventsPopulate.populate(PL, items, evHelpers)
    end

    -- Shared by the screen types (Blur, Bloom, CC, Atmosphere); graphKeys and colorKeys
    -- name their graph and colour properties.
    local function populateScreenCommon(ref, items, graphKeys, colorKeys)
        if not ref or #items == 0 then
            return
        end
        for _, k in ipairs(graphKeys) do
            local v, m = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if m then
                if ref[k] and ref[k].input then
                    ref[k].input.Text = "~"
                end
            else
                populateGraphInput(ref[k], v)
            end
        end
        for _, k in ipairs(colorKeys or {}) do
            local v, m = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if m then
                if ref[k] and ref[k].input then
                    ref[k].input.Text = "~"
                end
                if ref[k] and ref[k].swatch then
                    ref[k].swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                end
            else
                populateColorInput(ref[k], v)
            end
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(ref.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(ref.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if ref.Enabled and ref.Enabled.toggle then
            if enV then
                setToggleMixed(ref.Enabled.toggle)
            else
                setToggleState(ref.Enabled.toggle, en or false)
            end
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(ref.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(ref.Linger, pl, plV)
        local eMode = setAttrDropdown(ref.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(ref, items)
        local sIsAnim = (eMode == "Animate")
        -- Animate mode uses the Loop toggle instead.
        if ref.Enabled and ref.Enabled.toggle then
            ref.Enabled.row.Visible = not sIsAnim
        end
        local aLoop, aLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if ref.AnimateLoop and ref.AnimateLoop.toggle then
            if aLoopV then
                setToggleMixed(ref.AnimateLoop.toggle)
            else
                setToggleState(ref.AnimateLoop.toggle, aLoop or false)
            end
            ref.AnimateLoop.row.Visible = sIsAnim
        end
        if ref.EmitParent and ref.EmitParent.label then
            ref.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
    end

    function Populate.populateBlurs(items)
        populateScreenCommon(UI and UI.Blur, items, { "Size", "Timescale" }, nil)
        EventsPopulate.populate(UI and UI.Blur, items, evHelpers)
    end
    function Populate.populateBlooms(items)
        populateScreenCommon(UI and UI.Bloom, items, { "Intensity", "Size", "Threshold", "Timescale" }, nil)
        EventsPopulate.populate(UI and UI.Bloom, items, evHelpers)
    end
    function Populate.populateColorCorrections(items)
        populateScreenCommon(
            UI and UI.ColorCorrection,
            items,
            { "Brightness", "Contrast", "Saturation", "Timescale" },
            { "TintColor" }
        )
        EventsPopulate.populate(UI and UI.ColorCorrection, items, evHelpers)
    end
    function Populate.populateAtmospheres(items)
        populateScreenCommon(UI and UI.Atmosphere, items, { "Density", "Offset", "Glare", "Haze", "Timescale" }, {
            "Color",
            "Decay"
        })
        EventsPopulate.populate(UI and UI.Atmosphere, items, evHelpers)
    end

    -- ImageLabel has far more statics than the other screen types, so it is filled here
    -- in full.
    function Populate.populateImageLabels(items)
        local ref = UI and UI.ImageLabel
        if not ref or #items == 0 then
            return
        end
        -- SizeScale is an axis graph row, filled below.
        populateScreenCommon(ref, items, {
            "ImageTransparency",
            "BackgroundTransparency",
            "Speed",
            "RotSpeed",
            "Timescale"
        }, { "ImageColor3", "BackgroundColor3" })
        local ssRef = ref.SizeScale
        if ssRef and ssRef.input then
            local primary = ssRef.getPrimary and ssRef.getPrimary()
            if primary then
                local rv, rm = getCommonFromItems(items, function(it)
                    return readProp(it, primary)
                end)
                if rm then
                    ssRef.input.Text = "~"
                else
                    populateGraphInput(ssRef, rv)
                end
            else
                ssRef.input.Text = ""
            end
        end
        -- ScaleType and ResampleMode are in the config: setDropdown + readProp, not
        -- setAttrDropdown.
        local img, imgV = getCommonFromItems(items, function(it)
            return readProp(it, "Image")
        end)
        setInputValue(ref.Image, img or "", imgV)
        -- Stamps `_SheetSize` before any emit reads it.
        for _, it in ipairs(items) do
            local px = readProp(it, "Image")
            if px and px ~= "" then
                ImageSheetSize.fetchAndStamp(it, px)
            end
        end
        setDropdown(ref.ScaleType, items, function(it)
            return readProp(it, "ScaleType")
        end)
        setDropdown(ref.ResampleMode, items, function(it)
            return readProp(it, "ResampleMode")
        end)
        local pos, posV = getCommonFromItems(items, function(it)
            return readProp(it, "Position")
        end)
        if ref.Position and ref.Position.input then
            ref.Position.input.Text = posV and "~"
                or (
                    pos
                        and string.format("%.4g, %d, %.4g, %d", pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset)
                    or "0, 0, 0, 0"
                )
        end
        local siz, sizV = getCommonFromItems(items, function(it)
            return readProp(it, "Size")
        end)
        if ref.ImgSize and ref.ImgSize.input then
            ref.ImgSize.input.Text = sizV and "~"
                or (
                    siz
                        and string.format("%.4g, %d, %.4g, %d", siz.X.Scale, siz.X.Offset, siz.Y.Scale, siz.Y.Offset)
                    or "0, 0, 0, 0"
                )
        end
        local ap, apV = getCommonFromItems(items, function(it)
            return readProp(it, "AnchorPoint")
        end)
        setInputVec(ref.AnchorPoint, ap, apV, 2)
        local zi, ziV = getCommonFromItems(items, function(it)
            return readProp(it, "ZIndex")
        end)
        setInputValue(ref.ZIndex, zi, ziV)
        local ea, eaV = getCommonFromItems(items, function(it)
            return readProp(it, "EmissionAngle")
        end)
        setInputValue(ref.EmissionAngle, ea, eaV)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputValue(ref.SpreadAngle, sa, saV)
        local ac, acV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(ref.Acceleration, ac, acV, 2)
        local dr, drV = getCommonFromItems(items, function(it)
            return readProp(it, "Drag")
        end)
        setInputValue(ref.Drag, dr, drV)
        local im, imV = getCommonFromItems(items, function(it)
            return readProp(it, "InvertMotion")
        end)
        if ref.InvertMotion and ref.InvertMotion.toggle then
            if imV then
                setToggleMixed(ref.InvertMotion.toggle)
            else
                setToggleState(ref.InvertMotion.toggle, im or false)
            end
        end
        local rr, rrV = getCommonFromItems(items, function(it)
            return readProp(it, "RotRange")
        end)
        setInputRange(ref.RotRange, rr, rrV)
        setDropdown(ref.RotMode, items, function(it)
            return readProp(it, "RotMode")
        end)
        setDropdown(ref.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        -- Source is Decals or Spritesheet; Mode is the engine's ParticleFlipbookMode.
        local srcMode = setDropdown(ref.FlipbookSource, items, function(it)
            return readProp(it, "FlipbookSource")
        end)
        local imgFm, imgFmV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookMode")
        end)
        setDropdown(ref.FlipbookMode, items, function(it)
            return readProp(it, "FlipbookMode")
        end)
        local imgIsOneShot = (not imgFmV) and imgFm == Enum.ParticleFlipbookMode.OneShot
        local sr, srV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookStartRandom")
        end)
        if ref.FlipbookStartRandom and ref.FlipbookStartRandom.toggle then
            if srV then
                setToggleMixed(ref.FlipbookStartRandom.toggle)
            else
                setToggleState(ref.FlipbookStartRandom.toggle, sr or false)
            end
        end
        local gc, gcV = getCommonFromItems(items, function(it)
            return readProp(it, "GridCols")
        end)
        local gr, grV = getCommonFromItems(items, function(it)
            return readProp(it, "GridRows")
        end)
        if ref.Grid and ref.Grid.input then
            if gcV or grV then
                ref.Grid.input.Text = "~"
            else
                ref.Grid.input.Text = string.format("%d, %d", gc or 8, gr or 8)
            end -- 8 rows by default, as in TypeDataScreen
        end
        local ff, ffV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookFramerate")
        end)
        setInputRange(ref.FlipbookFramerate, ff, ffV)
        local fr, frV = getCommonFromItems(items, function(it)
            return readProp(it, "FlipbookReverse")
        end)
        if ref.FlipbookReverse and ref.FlipbookReverse.toggle then
            if frV then
                setToggleMixed(ref.FlipbookReverse.toggle)
            else
                setToggleState(ref.FlipbookReverse.toggle, fr or false)
            end
        end
        -- Grid is for a Spritesheet source only; Framerate hides for OneShot, which
        -- spreads the frames over Lifetime. A mixed selection shows the row.
        local isSpritesheet = (srcMode == "Spritesheet") or (srcMode == "-")
        if ref.Grid and ref.Grid.input then
            ref.Grid.row.Visible = isSpritesheet
        end
        if ref.FlipbookFramerate and ref.FlipbookFramerate.input then
            ref.FlipbookFramerate.row.Visible = not imgIsOneShot
        end
        syncPreloadToggle(ref, items)
        EventsPopulate.populate(ref, items, evHelpers)
    end

    -- The helpers every sub-module takes.
    local subHelpers = {
        UI = UI,
        readProp = readProp,
        getPEGraph = getPEGraph,
        getCommonFromItems = getCommonFromItems,
        setInputValue = setInputValue,
        setInputRange = setInputRange,
        setInputVec = setInputVec,
        populateGraphInput = populateGraphInput,
        populateColorInput = populateColorInput,
        setToggleState = setToggleState,
        setToggleMixed = setToggleMixed,
        setDropdown = setDropdown,
        setAttrDropdown = setAttrDropdown,
        setEmitType = setEmitType,
        getInstancePath = getInstancePath,
        getEmitParent = getEmitParent,
        getLink = getLink,
        EventsPopulate = EventsPopulate,
        evHelpers = evHelpers,
        refreshEvenDots = refreshEvenDots,
        applyCycleVisibility = util.applyCycleVisibility,
        refreshLinkAxes = refreshLinkAxes,
        TypeRegistry = TypeRegistry,
        populateLinkRows = populateLinkRows,
        linkRowHelpers = linkRowHelpers
    }
    initPopulateExtra(Populate, subHelpers)
    initPopulateLightning(Populate, subHelpers)
    initPopulateCameraShake(Populate, subHelpers)
    initPopulateSound(Populate, subHelpers)
    initPopulateRocks(Populate, subHelpers)
    initPopulateRope(Populate, subHelpers)
    initPopulateDistortion(Populate, subHelpers)
    initPopulateContainer(Populate, subHelpers)
    initPopulateMatte(Populate, subHelpers)
    initPopulateForce(Populate, subHelpers)
    initPopulateReactor(Populate, subHelpers)

    return Populate
end
