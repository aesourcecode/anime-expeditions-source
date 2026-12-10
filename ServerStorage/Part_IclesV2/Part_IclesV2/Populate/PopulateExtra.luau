--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateExtra: (Populate, helpers) -> sets populateHighlights,
-- populateTrailEmitters, populateTrails, populateBeamNatives, populateAttachments,
-- populateModels and populatePEs.
return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
    local getPEGraph = helpers.getPEGraph
    local getCommonFromItems = helpers.getCommonFromItems
    local setInputValue = helpers.setInputValue
    local setInputRange = helpers.setInputRange
    local setInputVec = helpers.setInputVec
    local populateGraphInput = helpers.populateGraphInput
    local populateColorInput = helpers.populateColorInput
    local setToggleState = helpers.setToggleState
    local setToggleMixed = helpers.setToggleMixed
    local setDropdown = helpers.setDropdown
    local setAttrDropdown = helpers.setAttrDropdown
    local setEmitType = helpers.setEmitType
    local getInstancePath = helpers.getInstancePath
    local getEmitParent = helpers.getEmitParent
    local getLink = helpers.getLink
    local refreshLinkAxes = helpers.refreshLinkAxes
    local EventsPopulate = helpers.EventsPopulate
    local applyCycleVisibility = helpers.applyCycleVisibility
    local evHelpers = helpers.evHelpers
    local refreshEvenDots = helpers.refreshEvenDots
    local TypeRegistry = helpers.TypeRegistry

    -- Rows that depend on EmissionMode hide when the selection has one mode.
    function Populate.populateHighlights(items)
        if not UI or not UI.Highlight or #items == 0 then
            return
        end
        local HL = UI.Highlight
        for _, k in ipairs({ "FillTransparency", "OutlineTransparency", "Timescale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if HL[k] and HL[k].input then
                    HL[k].input.Text = "~"
                end
            else
                populateGraphInput(HL[k], gv)
            end
        end
        for _, k in ipairs({ "FillColor", "OutlineColor" }) do
            local cv, cm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if cm then
                if HL[k] and HL[k].input then
                    HL[k].input.Text = "~"
                end
                if HL[k] and HL[k].swatch then
                    HL[k].swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                end
            else
                populateColorInput(HL[k], cv)
            end
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(HL.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(HL.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if HL.Enabled and HL.Enabled.toggle then
            if enV then
                setToggleMixed(HL.Enabled.toggle)
            else
                setToggleState(HL.Enabled.toggle, en or false)
            end
        end
        local hlMode = setAttrDropdown(HL.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(HL, items)
        local hlIsAnim = hlMode == "Animate"
        if HL.Enabled and HL.Enabled.row then
            HL.Enabled.row.Visible = not hlIsAnim
        end
        if HL.Rate and HL.Rate.row then
            HL.Rate.row.Visible = not hlIsAnim
        end
        local hlLoop, hlLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if HL.AnimateLoop and HL.AnimateLoop.toggle then
            if hlLoopV then
                setToggleMixed(HL.AnimateLoop.toggle)
            else
                setToggleState(HL.AnimateLoop.toggle, hlLoop or false)
            end
            HL.AnimateLoop.row.Visible = hlIsAnim
        end
        local pool, poolV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if HL.Pool and HL.Pool.toggle then
            if poolV then
                setToggleMixed(HL.Pool.toggle)
            else
                setToggleState(HL.Pool.toggle, pool ~= false)
            end
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(HL.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(HL.Linger, pl, plV)
        local dm, dmV = getCommonFromItems(items, function(it)
            local e = readProp(it, "DepthMode")
            return e and e.Name or "AlwaysOnTop"
        end)
        if HL.DepthMode and HL.DepthMode.dropdown then
            HL.DepthMode.dropdown.Text = dmV and "~" or (dm or "AlwaysOnTop")
        end
        if HL.EmitParent and HL.EmitParent.label then
            HL.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        local function adornee(it)
            local a = it:FindFirstChild("Adornee")
            return a and a:IsA("ObjectValue") and a.Value or nil
        end
        if HL.Adornee and HL.Adornee.label then
            HL.Adornee.label.Text = getInstancePath(adornee(items[1]))
        end
        EventsPopulate.populate(HL, items, evHelpers)
    end

    function Populate.populateTrailEmitters(items)
        if not UI or not UI.TrailEmitter or #items == 0 then
            return
        end
        local TE = UI.TrailEmitter
        for _, k in ipairs({
            "Brightness",
            "LightEmission",
            "LightInfluence",
            "TextureLength",
            "MinLength",
            "MaxLength",
            "Timescale"
        }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if TE[k] and TE[k].input then
                    TE[k].input.Text = "~"
                end
            else
                populateGraphInput(TE[k], gv)
            end
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(TE.Lifetime, lt, ltV)
        local tl, tlV = getCommonFromItems(items, function(it)
            return readProp(it, "TrailLife")
        end)
        setInputRange(TE.TrailLife, tl, tlV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(TE.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if TE.Enabled and TE.Enabled.toggle then
            if enV then
                setToggleMixed(TE.Enabled.toggle)
            else
                setToggleState(TE.Enabled.toggle, en or false)
            end
        end
        local teMode = setAttrDropdown(TE.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(TE, items)
        local teIsAnim = teMode == "Animate"
        if TE.Enabled and TE.Enabled.row then
            TE.Enabled.row.Visible = not teIsAnim
        end
        if TE.Rate and TE.Rate.row then
            TE.Rate.row.Visible = not teIsAnim
        end
        local teLoop, teLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if TE.AnimateLoop and TE.AnimateLoop.toggle then
            if teLoopV then
                setToggleMixed(TE.AnimateLoop.toggle)
            else
                setToggleState(TE.AnimateLoop.toggle, teLoop or false)
            end
            TE.AnimateLoop.row.Visible = teIsAnim
        end
        local pool, poolV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if TE.Pool and TE.Pool.toggle then
            if poolV then
                setToggleMixed(TE.Pool.toggle)
            else
                setToggleState(TE.Pool.toggle, pool ~= false)
            end
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(TE.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(TE.Linger, pl, plV)
        -- Static properties are read from each item's RenderTemplate.
        local function _rtOf(it)
            return it and it:FindFirstChild("RenderTemplate")
        end
        local tex, texV = getCommonFromItems(items, function(it)
            local rt = _rtOf(it)
            return rt and rt.Texture or ""
        end)
        setInputValue(TE.Texture, tex, texV)
        local fc, fcV = getCommonFromItems(items, function(it)
            local rt = _rtOf(it)
            return rt and rt.FaceCamera or false
        end)
        if TE.FaceCamera and TE.FaceCamera.toggle then
            if fcV then
                setToggleMixed(TE.FaceCamera.toggle)
            else
                setToggleState(TE.FaceCamera.toggle, fc or false)
            end
        end
        local tm, tmV = getCommonFromItems(items, function(it)
            local rt = _rtOf(it)
            return rt and rt.TextureMode and rt.TextureMode.Name or "Stretch"
        end)
        if TE.TextureMode and TE.TextureMode.dropdown then
            TE.TextureMode.dropdown.Text = tmV and "~" or (tm or "Stretch")
        end
        if TE.EmitParent and TE.EmitParent.label then
            TE.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        -- An empty TEmitFlipbookMode attribute is the dropdown's "None".
        local fm, fmV = getCommonFromItems(items, function(it)
            local cfg = TypeRegistry.getConfig(it)
            if cfg and cfg:GetAttribute("TEmitFlipbookMode") == "" then
                return "None"
            end
            local mode = readProp(it, "TrailFlipbookMode")
            return mode and mode.Name or "OneShot"
        end)
        if TE.TrailFlipbookMode and TE.TrailFlipbookMode.dropdown then
            TE.TrailFlipbookMode.dropdown.Text = fmV and "~" or (fm or "OneShot")
        end
        -- None hides every flipbook row; OneShot hides Framerate (frames spread over
        -- Lifetime), as for Parts.
        local fbNone = (not fmV) and (fm == nil or fm == "" or fm == "None")
        local fbOneShot = (not fmV) and fm == "OneShot"
        local ff, ffV = getCommonFromItems(items, function(it)
            return readProp(it, "TrailFlipbookFramerate")
        end)
        setInputRange(TE.TrailFlipbookFramerate, ff, ffV)
        if TE.TrailFlipbookFramerate and TE.TrailFlipbookFramerate.row then
            TE.TrailFlipbookFramerate.row.Visible = not (fbNone or fbOneShot)
        end
        local fsr, fsrV = getCommonFromItems(items, function(it)
            return readProp(it, "TrailFlipbookStartRandom")
        end)
        if TE.TrailFlipbookStartRandom and TE.TrailFlipbookStartRandom.toggle then
            if fsrV then
                setToggleMixed(TE.TrailFlipbookStartRandom.toggle)
            else
                setToggleState(TE.TrailFlipbookStartRandom.toggle, fsr or false)
            end
        end
        if TE.TrailFlipbookStartRandom and TE.TrailFlipbookStartRandom.row then
            TE.TrailFlipbookStartRandom.row.Visible = not fbNone
        end
        local frv, frvV = getCommonFromItems(items, function(it)
            return readProp(it, "TrailFlipbookReverse")
        end)
        if TE.TrailFlipbookReverse and TE.TrailFlipbookReverse.toggle then
            if frvV then
                setToggleMixed(TE.TrailFlipbookReverse.toggle)
            else
                setToggleState(TE.TrailFlipbookReverse.toggle, frv or false)
            end
        end
        if TE.TrailFlipbookReverse and TE.TrailFlipbookReverse.row then
            TE.TrailFlipbookReverse.row.Visible = not fbNone
        end
        if Populate.populateTrailBlender then
            Populate.populateTrailBlender(items)
        end
        EventsPopulate.populate(TE, items, evHelpers)
    end

    function Populate.populateTrails(items)
        if not UI or not UI.Trail or #items == 0 then
            return
        end
        local TR = UI.Trail
        for _, k in ipairs({ "Transparency", "WidthScale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if TR[k] and TR[k].input then
                    TR[k].input.Text = "~"
                end
            else
                populateGraphInput(TR[k], gv)
            end
        end
        local trcv, trcm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if trcm then
            if TR.Color and TR.Color.input then
                TR.Color.input.Text = "~"
            end
            if TR.Color and TR.Color.swatch then
                TR.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(TR.Color, trcv)
        end
        if TR.Texture and TR.Texture.input then
            if #items > 1 then
                TR.Texture.input.Text = "~"
            else
                TR.Texture.input.Text = items[1].Texture or ""
            end
        end
        if TR.Duration and TR.Duration.input then
            local dur, durV = getCommonFromItems(items, function(it)
                return readProp(it, "Duration")
            end)
            TR.Duration.input.Text = durV and "~" or (dur ~= nil and tostring(dur) or "0")
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputValue(TR.Lifetime, lt, ltV)
        local br, brV = getCommonFromItems(items, function(it)
            return readProp(it, "Brightness")
        end)
        setInputValue(TR.Brightness, br, brV)
        local le, leV = getCommonFromItems(items, function(it)
            return readProp(it, "LightEmission")
        end)
        setInputValue(TR.LightEmission, le, leV)
        local li, liV = getCommonFromItems(items, function(it)
            return readProp(it, "LightInfluence")
        end)
        setInputValue(TR.LightInfluence, li, liV)
        local ml, mlV = getCommonFromItems(items, function(it)
            return readProp(it, "MinLength")
        end)
        setInputValue(TR.MinLength, ml, mlV)
        local mxl, mxlV = getCommonFromItems(items, function(it)
            return readProp(it, "MaxLength")
        end)
        setInputValue(TR.MaxLength, mxl, mxlV)
        local tl, tlV = getCommonFromItems(items, function(it)
            return readProp(it, "TextureLength")
        end)
        setInputValue(TR.TextureLength, tl, tlV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if TR.Enabled and TR.Enabled.toggle then
            if enV then
                setToggleMixed(TR.Enabled.toggle)
            else
                setToggleState(TR.Enabled.toggle, en or false)
            end
        end
        local fc, fcV = getCommonFromItems(items, function(it)
            return readProp(it, "FaceCamera")
        end)
        if TR.FaceCamera and TR.FaceCamera.toggle then
            if fcV then
                setToggleMixed(TR.FaceCamera.toggle)
            else
                setToggleState(TR.FaceCamera.toggle, fc or false)
            end
        end
        setDropdown(TR.TextureMode, items, function(it)
            return readProp(it, "TextureMode")
        end)
        -- directAccess: read from the Trail's own Attachment0 / 1.
        if TR.Attachment0 and TR.Attachment0.label then
            local a0, a0M = getCommonFromItems(items, function(it)
                return it and it.Attachment0 or nil
            end)
            TR.Attachment0.label.Text = a0M and "~" or getInstancePath(a0)
        end
        if TR.Attachment1 and TR.Attachment1.label then
            local a1, a1M = getCommonFromItems(items, function(it)
                return it and it.Attachment1 or nil
            end)
            TR.Attachment1.label.Text = a1M and "~" or getInstancePath(a1)
        end
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(TR, items)
        end
    end

    -- directAccess Beam: readProp reads the native properties.
    function Populate.populateBeamNatives(items)
        if not UI or not UI.BeamNative or #items == 0 then
            return
        end
        local BN = UI.BeamNative
        local trv, trm = getCommonFromItems(items, function(it)
            return readProp(it, "Transparency")
        end)
        if trm then
            if BN.Transparency and BN.Transparency.input then
                BN.Transparency.input.Text = "~"
            end
        else
            populateGraphInput(BN.Transparency, trv)
        end
        local cv, cm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if cm then
            if BN.Color and BN.Color.input then
                BN.Color.input.Text = "~"
            end
            if BN.Color and BN.Color.swatch then
                BN.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(BN.Color, cv)
        end
        if BN.Texture and BN.Texture.input then
            if #items > 1 then
                BN.Texture.input.Text = "~"
            else
                BN.Texture.input.Text = items[1].Texture or ""
            end
        end
        for _, k in ipairs({
            "Brightness",
            "Width0",
            "Width1",
            "CurveSize0",
            "CurveSize1",
            "LightEmission",
            "LightInfluence",
            "Segments",
            "TextureLength",
            "TextureSpeed",
            "ZOffset"
        }) do
            local v, vM = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            setInputValue(BN[k], v, vM)
        end
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if BN.Enabled and BN.Enabled.toggle then
            if enV then
                setToggleMixed(BN.Enabled.toggle)
            else
                setToggleState(BN.Enabled.toggle, en or false)
            end
        end
        local fc, fcV = getCommonFromItems(items, function(it)
            return readProp(it, "FaceCamera")
        end)
        if BN.FaceCamera and BN.FaceCamera.toggle then
            if fcV then
                setToggleMixed(BN.FaceCamera.toggle)
            else
                setToggleState(BN.FaceCamera.toggle, fc or false)
            end
        end
        setDropdown(BN.TextureMode, items, function(it)
            return readProp(it, "TextureMode")
        end)
        if BN.Attachment0 and BN.Attachment0.label then
            local a0, a0M = getCommonFromItems(items, function(it)
                return it and it.Attachment0 or nil
            end)
            BN.Attachment0.label.Text = a0M and "~" or getInstancePath(a0)
        end
        if BN.Attachment1 and BN.Attachment1.label then
            local a1, a1M = getCommonFromItems(items, function(it)
                return it and it.Attachment1 or nil
            end)
            BN.Attachment1.label.Text = a1M and "~" or getInstancePath(a1)
        end
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(BN, items)
        end
    end

    function Populate.populateAttachments(items)
        if not UI or not UI.Attachment or #items == 0 then
            return
        end
        local A = UI.Attachment
        for _, k in ipairs({ "Speed", "Timescale", "Turbulence" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if A[k] and A[k].input then
                    A[k].input.Text = "~"
                end
            else
                populateGraphInput(A[k], gv)
            end
        end
        local atf, atfV = getCommonFromItems(items, function(it)
            return readProp(it, "TurbulenceFrequency")
        end)
        setInputValue(A.TurbulenceFrequency, atf, atfV)
        do
            local ref = A.RotSpeed
            if ref and ref.input then
                local primary = ref.getPrimary and ref.getPrimary()
                if primary then
                    local av, am = getCommonFromItems(items, function(it)
                        return readProp(it, primary)
                    end)
                    if am then
                        ref.input.Text = "~"
                    else
                        populateGraphInput(ref, av)
                    end
                else
                    ref.input.Text = ""
                end
            end
        end
        do
            local ref = A.PosOffset
            if ref and ref.input then
                local primary = ref.getPrimary and ref.getPrimary()
                if primary then
                    local av, am = getCommonFromItems(items, function(it)
                        return readProp(it, primary)
                    end)
                    if am then
                        ref.input.Text = "~"
                    else
                        populateGraphInput(ref, av)
                    end
                else
                    ref.input.Text = ""
                end
            end
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(A.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(A.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if A.Enabled and A.Enabled.toggle then
            if enV then
                setToggleMixed(A.Enabled.toggle)
            else
                setToggleState(A.Enabled.toggle, en or false)
            end
        end
        local aeMode = setAttrDropdown(A.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(A, items)
        local aIsAnim = aeMode == "Animate"
        if A.Enabled and A.Enabled.toggle then
            A.Enabled.row.Visible = not aIsAnim
        end
        if A.Rate and A.Rate.input then
            A.Rate.row.Visible = not aIsAnim
        end
        local aaLoop, aaLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if A.AnimateLoop and A.AnimateLoop.toggle then
            if aaLoopV then
                setToggleMixed(A.AnimateLoop.toggle)
            else
                setToggleState(A.AnimateLoop.toggle, aaLoop or false)
            end
            A.AnimateLoop.row.Visible = (aeMode == "Animate")
        end
        setDropdown(A.RotMode, items, function(it)
            return readProp(it, "RotMode")
        end)
        setDropdown(A.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        setDropdown(A.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        setDropdown(A.DisplacementMode, items, function(it)
            return readProp(it, "DisplacementMode")
        end)
        setDropdown(A.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(A.SpreadAngle, sa, saV, 2)
        local acc, accV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(A.Acceleration, acc, accV, 3)
        local drag, dragV = getCommonFromItems(items, function(it)
            return readProp(it, "Drag")
        end)
        setInputValue(A.Drag, drag, dragV)
        setDropdown(A.DirMode, items, function(it)
            return readProp(it, "DirMode")
        end)
        setDropdown(A.Orientation, items, function(it)
            return readProp(it, "Orientation")
        end)
        local zo, zoV = getCommonFromItems(items, function(it)
            return readProp(it, "ZOffset")
        end)
        setInputValue(A.ZOffset, zo, zoV)
        local im, imV = getCommonFromItems(items, function(it)
            return readProp(it, "InvertMotion")
        end)
        if A.InvertMotion and A.InvertMotion.toggle then
            if imV then
                setToggleMixed(A.InvertMotion.toggle)
            else
                setToggleState(A.InvertMotion.toggle, im or false)
            end
        end
        local poolA, poolAV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if A.Pool and A.Pool.toggle then
            if poolAV then
                setToggleMixed(A.Pool.toggle)
            else
                setToggleState(A.Pool.toggle, poolA ~= false)
            end
        end
        local rx, rxV = getCommonFromItems(items, function(it)
            return readProp(it, "RotX")
        end)
        setInputRange(A.RotX, rx, rxV)
        local ry, ryV = getCommonFromItems(items, function(it)
            return readProp(it, "RotY")
        end)
        setInputRange(A.RotY, ry, ryV)
        local rz, rzV = getCommonFromItems(items, function(it)
            return readProp(it, "RotZ")
        end)
        setInputRange(A.RotZ, rz, rzV)
        local rec, recV = getCommonFromItems(items, function(it)
            return readProp(it, "RotationEvenCycle")
        end)
        setInputRange(A.RotationEvenCycle, rec, recV)
        local pec, pecV = getCommonFromItems(items, function(it)
            return readProp(it, "PositionEvenCycle")
        end)
        setInputRange(A.PositionEvenCycle, pec, pecV)
        applyCycleVisibility(A, items, readProp)
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(A.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(A.Linger, pl, plV)
        if A.EmitParent and A.EmitParent.label then
            local ep, epM = getCommonFromItems(items, function(it)
                return getEmitParent(it)
            end)
            A.EmitParent.label.Text = epM and "~" or getInstancePath(ep)
        end
        if A.Link and A.Link.label then
            local lk, lkM = getCommonFromItems(items, function(it)
                return getLink(it)
            end)
            A.Link.label.Text = lkM and "~" or getInstancePath(lk)
        end
        setAttrDropdown(A.LinkMode, items, "LinkMode", "Follow")
        refreshLinkAxes(A, items)
        -- An item without LinkSource reads its Link ObjectValue, as GetData does.
        if A.LinkSource and A.LinkSource.dropdown then
            local lsVal, lsMulti = getCommonFromItems(items, function(it)
                local s = it:GetAttribute("LinkSource")
                if s then
                    return s
                end
                local lk = it:FindFirstChild("Link")
                return (lk and lk:IsA("ObjectValue") and lk.Value) and "Object" or "None"
            end)
            A.LinkSource.dropdown.Text = lsMulti and "~" or (lsVal or "-")
        end
        -- Pos and Rot share one input switched by the axis pills.
        if A.Rot and A.Rot.refresh then
            A.Rot.refresh()
        end
        if A.Pos and A.Pos.refresh then
            A.Pos.refresh()
        end
        if A.RotSpeed and A.RotSpeed.refresh then
            A.RotSpeed.refresh()
        end
        if A.PosOffset and A.PosOffset.refresh then
            A.PosOffset.refresh()
        end
        if refreshEvenDots then
            refreshEvenDots(A, "Rot", items)
            refreshEvenDots(A, "Pos", items)
        end
        EventsPopulate.populate(A, items, evHelpers)
    end

    function Populate.populateModels(items)
        if not UI or not UI.Model or #items == 0 then
            return
        end
        local M, f = UI.Model, items[1]
        for _, k in ipairs({ "Speed", "Scale", "Timescale", "Turbulence" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if M[k] and M[k].input then
                    M[k].input.Text = "~"
                end
            else
                populateGraphInput(M[k], gv)
            end
        end
        local mtf, mtfV = getCommonFromItems(items, function(it)
            return readProp(it, "TurbulenceFrequency")
        end)
        setInputValue(M.TurbulenceFrequency, mtf, mtfV)
        local rsRef = M.RotSpeed
        if rsRef and rsRef.input then
            local p = rsRef.getPrimary and rsRef.getPrimary()
            if p then
                local rv, rm = getCommonFromItems(items, function(it)
                    return readProp(it, p)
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
        local poRef = M.PosOffset
        if poRef and poRef.input then
            local p = poRef.getPrimary and poRef.getPrimary()
            if p then
                local rv, rm = getCommonFromItems(items, function(it)
                    return readProp(it, p)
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
        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(M.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(M.Rate, rate, rateV)
        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if M.Enabled and M.Enabled.toggle then
            if enV then
                setToggleMixed(M.Enabled.toggle)
            else
                setToggleState(M.Enabled.toggle, en or false)
            end
        end
        local meMode = setAttrDropdown(M.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(M, items)
        local mIsAnim = meMode == "Animate"
        if M.Enabled and M.Enabled.toggle then
            M.Enabled.row.Visible = not mIsAnim
        end
        if M.Rate and M.Rate.input then
            M.Rate.row.Visible = not mIsAnim
        end
        local maLoop, maLoopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if M.AnimateLoop and M.AnimateLoop.toggle then
            if maLoopV then
                setToggleMixed(M.AnimateLoop.toggle)
            else
                setToggleState(M.AnimateLoop.toggle, maLoop or false)
            end
            M.AnimateLoop.row.Visible = (meMode == "Animate")
        end
        setDropdown(M.RotMode, items, function(it)
            return readProp(it, "RotMode")
        end)
        setDropdown(M.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        setDropdown(M.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        setDropdown(M.DisplacementMode, items, function(it)
            return readProp(it, "DisplacementMode")
        end)
        setDropdown(M.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(M.SpreadAngle, sa, saV, 2)
        local acc, accV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(M.Acceleration, acc, accV, 3)
        local drag, dragV = getCommonFromItems(items, function(it)
            return readProp(it, "Drag")
        end)
        setInputValue(M.Drag, drag, dragV)
        setDropdown(M.DirMode, items, function(it)
            return readProp(it, "DirMode")
        end)
        setDropdown(M.Orientation, items, function(it)
            return readProp(it, "Orientation")
        end)
        local zo, zoV = getCommonFromItems(items, function(it)
            return readProp(it, "ZOffset")
        end)
        setInputValue(M.ZOffset, zo, zoV)
        local im, imV = getCommonFromItems(items, function(it)
            return readProp(it, "InvertMotion")
        end)
        if M.InvertMotion and M.InvertMotion.toggle then
            if imV then
                setToggleMixed(M.InvertMotion.toggle)
            else
                setToggleState(M.InvertMotion.toggle, im or false)
            end
        end
        local poolM, poolMV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if M.Pool and M.Pool.toggle then
            if poolMV then
                setToggleMixed(M.Pool.toggle)
            else
                setToggleState(M.Pool.toggle, poolM ~= false)
            end
        end
        local stl, stlV = getCommonFromItems(items, function(it)
            return readProp(it, "ScaleTextureLength")
        end)
        if M.ScaleTextureLength and M.ScaleTextureLength.toggle then
            if stlV then
                setToggleMixed(M.ScaleTextureLength.toggle)
            else
                setToggleState(M.ScaleTextureLength.toggle, stl ~= false)
            end
        end
        local smot, smotV = getCommonFromItems(items, function(it)
            return readProp(it, "ScaleMotion")
        end)
        if M.ScaleMotion and M.ScaleMotion.toggle then
            if smotV then
                setToggleMixed(M.ScaleMotion.toggle)
            else
                setToggleState(M.ScaleMotion.toggle, smot ~= false)
            end
        end
        local srot, srotV = getCommonFromItems(items, function(it)
            return readProp(it, "ScaleRotation")
        end)
        if M.ScaleRotation and M.ScaleRotation.toggle then
            if srotV then
                setToggleMixed(M.ScaleRotation.toggle)
            else
                setToggleState(M.ScaleRotation.toggle, srot == true)
            end
        end
        local rx, rxV = getCommonFromItems(items, function(it)
            return readProp(it, "RotX")
        end)
        setInputRange(M.RotX, rx, rxV)
        local ry, ryV = getCommonFromItems(items, function(it)
            return readProp(it, "RotY")
        end)
        setInputRange(M.RotY, ry, ryV)
        local rz, rzV = getCommonFromItems(items, function(it)
            return readProp(it, "RotZ")
        end)
        setInputRange(M.RotZ, rz, rzV)
        local mrec, mrecV = getCommonFromItems(items, function(it)
            return readProp(it, "RotationEvenCycle")
        end)
        setInputRange(M.RotationEvenCycle, mrec, mrecV)
        local mpec, mpecV = getCommonFromItems(items, function(it)
            return readProp(it, "PositionEvenCycle")
        end)
        setInputRange(M.PositionEvenCycle, mpec, mpecV)
        applyCycleVisibility(M, items, readProp)
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(M.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(M.Linger, pl, plV)
        if M.EmitParent and M.EmitParent.label then
            local ep, epM = getCommonFromItems(items, function(it)
                return getEmitParent(it)
            end)
            M.EmitParent.label.Text = epM and "~" or getInstancePath(ep)
        end
        if M.Link and M.Link.label then
            local lk, lkM = getCommonFromItems(items, function(it)
                return getLink(it)
            end)
            M.Link.label.Text = lkM and "~" or getInstancePath(lk)
        end
        setAttrDropdown(M.LinkMode, items, "LinkMode", "Follow")
        refreshLinkAxes(M, items)
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(M, items)
        end
        -- An item without LinkSource reads its Link ObjectValue, as GetData does.
        if M.LinkSource and M.LinkSource.dropdown then
            local lsVal, lsMulti = getCommonFromItems(items, function(it)
                local s = it:GetAttribute("LinkSource")
                if s then
                    return s
                end
                local lk = it:FindFirstChild("Link")
                return (lk and lk:IsA("ObjectValue") and lk.Value) and "Object" or "None"
            end)
            M.LinkSource.dropdown.Text = lsMulti and "~" or (lsVal or "-")
        end
        -- Pos and Rot share one input switched by the axis pills.
        if M.Rot and M.Rot.refresh then
            M.Rot.refresh()
        end
        if M.Pos and M.Pos.refresh then
            M.Pos.refresh()
        end
        if M.RotSpeed and M.RotSpeed.refresh then
            M.RotSpeed.refresh()
        end
        if M.PosOffset and M.PosOffset.refresh then
            M.PosOffset.refresh()
        end
        if refreshEvenDots then
            refreshEvenDots(M, "Rot", items)
            refreshEvenDots(M, "Pos", items)
        end
        EventsPopulate.populate(M, items, evHelpers)
    end

    function Populate.populatePEs(items)
        if not UI or not UI.PE or #items == 0 then
            return
        end
        local P = UI.PE
        setEmitType(P, items)
        for _, k in ipairs({ "Size", "Transparency", "Squash" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return getPEGraph(it, k)
            end)
            if gm then
                if P[k] and P[k].input then
                    P[k].input.Text = "~"
                end
            else
                populateGraphInput(P[k], gv)
            end
        end
        local pecv, pecm = getCommonFromItems(items, function(it)
            return getPEGraph(it, "Color")
        end)
        if pecm then
            if P.Color and P.Color.input then
                P.Color.input.Text = "~"
            end
            if P.Color and P.Color.swatch then
                P.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(P.Color, pecv)
        end
        local tex, texV = getCommonFromItems(items, function(it)
            return it.Texture
        end)
        if P.Texture and P.Texture.input then
            if texV then
                P.Texture.input.Text = "~"
            else
                P.Texture.input.Text = tex or ""
            end
        end
        local en, enV = getCommonFromItems(items, function(it)
            return it.Enabled
        end)
        if P.Enabled and P.Enabled.toggle then
            if enV then
                setToggleMixed(P.Enabled.toggle)
            else
                setToggleState(P.Enabled.toggle, en or false)
            end
        end
        local lt, ltV = getCommonFromItems(items, function(it)
            return it.Lifetime
        end)
        setInputRange(P.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return it.Rate
        end)
        setInputValue(P.Rate, rate, rateV)
        local spd, spdV = getCommonFromItems(items, function(it)
            return it.Speed
        end)
        setInputRange(P.Speed, spd, spdV)
        local sa, saV = getCommonFromItems(items, function(it)
            return it.SpreadAngle
        end)
        setInputVec(P.SpreadAngle, sa, saV, 2)
        local dir, dirV = getCommonFromItems(items, function(it)
            return it.EmissionDirection
        end)
        if P.EmissionDirection and P.EmissionDirection.dropdown then
            P.EmissionDirection.dropdown.Text = dirV and "~" or (dir and dir.Name or "-")
        end
        local rot, rotV = getCommonFromItems(items, function(it)
            return it.Rotation
        end)
        setInputRange(P.Rotation, rot, rotV)
        local rs, rsV = getCommonFromItems(items, function(it)
            return it.RotSpeed
        end)
        setInputRange(P.RotSpeed, rs, rsV)
        local acc, accV = getCommonFromItems(items, function(it)
            return it.Acceleration
        end)
        setInputVec(P.Acceleration, acc, accV, 3)
        local drag, dragV = getCommonFromItems(items, function(it)
            return it.Drag
        end)
        setInputValue(P.Drag, drag, dragV)
        local ltp, ltpV = getCommonFromItems(items, function(it)
            return it.LockedToPart
        end)
        if P.LockedToPart and P.LockedToPart.toggle then
            if ltpV then
                setToggleMixed(P.LockedToPart.toggle)
            else
                setToggleState(P.LockedToPart.toggle, ltp or false)
            end
        end
        local br, brV = getCommonFromItems(items, function(it)
            return it.Brightness
        end)
        setInputValue(P.Brightness, br, brV)
        local le, leV = getCommonFromItems(items, function(it)
            return it.LightEmission
        end)
        setInputValue(P.LightEmission, le, leV)
        local li, liV = getCommonFromItems(items, function(it)
            return it.LightInfluence
        end)
        setInputValue(P.LightInfluence, li, liV)
        local zo, zoV = getCommonFromItems(items, function(it)
            return it.ZOffset
        end)
        setInputValue(P.ZOffset, zo, zoV)
        local ori, oriV = getCommonFromItems(items, function(it)
            return it.Orientation
        end)
        if P.Orientation and P.Orientation.dropdown then
            P.Orientation.dropdown.Text = oriV and "~" or (ori and ori.Name or "-")
        end
        -- Lock Roll means something only to an emitter facing its velocity
        -- (Part/RollLock).
        local anyPerpendicular = false
        for _, it in ipairs(items) do
            if it.Orientation == Enum.ParticleOrientation.VelocityPerpendicular then
                anyPerpendicular = true
                break
            end
        end
        if P.LockRoll and P.LockRoll.row then
            P.LockRoll.row.Visible = anyPerpendicular
        end
        local lock, lockV = getCommonFromItems(items, function(it)
            return it:GetAttribute("LockRoll") == true
        end)
        if P.LockRoll and P.LockRoll.toggle then
            if lockV then
                setToggleMixed(P.LockRoll.toggle)
            else
                setToggleState(P.LockRoll.toggle, lock or false)
            end
        end
        -- Follow Spin acts through Lock Roll: shown while a selected emitter has it on.
        local anyLocked = false
        for _, it in ipairs(items) do
            if
                it.Orientation == Enum.ParticleOrientation.VelocityPerpendicular
                and it:GetAttribute("LockRoll") == true
            then
                anyLocked = true
                break
            end
        end
        if P.FollowSpin and P.FollowSpin.row then
            P.FollowSpin.row.Visible = anyLocked
        end
        local spin, spinV = getCommonFromItems(items, function(it)
            return it:GetAttribute("FollowSpin") == true
        end)
        if P.FollowSpin and P.FollowSpin.toggle then
            if spinV then
                setToggleMixed(P.FollowSpin.toggle)
            else
                setToggleState(P.FollowSpin.toggle, spin or false)
            end
        end
        local shape, shapeV = getCommonFromItems(items, function(it)
            return it.Shape
        end)
        if P.Shape and P.Shape.dropdown then
            P.Shape.dropdown.Text = shapeV and "~" or (shape and shape.Name or "-")
        end
        local ss, ssV = getCommonFromItems(items, function(it)
            return it.ShapeStyle
        end)
        if P.ShapeStyle and P.ShapeStyle.dropdown then
            P.ShapeStyle.dropdown.Text = ssV and "~" or (ss and ss.Name or "-")
        end
        local sio, sioV = getCommonFromItems(items, function(it)
            return it.ShapeInOut
        end)
        if P.ShapeInOut and P.ShapeInOut.dropdown then
            P.ShapeInOut.dropdown.Text = sioV and "~" or (sio and sio.Name or "-")
        end
        local sp, spV = getCommonFromItems(items, function(it)
            return it.ShapePartial
        end)
        setInputValue(P.ShapePartial, sp, spV)
        -- Shape, Style, InOut and Hollow describe the volume of the part an emitter sits
        -- in; under an Attachment it emits from a point, so the rows show only when a
        -- selected emitter is in a part.
        local anyInPart = false
        for _, it in ipairs(items) do
            if not (it.Parent and it.Parent:IsA("Attachment")) then
                anyInPart = true
                break
            end
        end
        for _, shapeKey in ipairs({ "Shape", "ShapeStyle", "ShapeInOut", "ShapePartial" }) do
            if P[shapeKey] and P[shapeKey].row then
                P[shapeKey].row.Visible = anyInPart
            end
        end
        local fm, fmV = getCommonFromItems(items, function(it)
            return it.FlipbookMode
        end)
        if P.FlipbookMode and P.FlipbookMode.dropdown then
            P.FlipbookMode.dropdown.Text = fmV and "~" or (fm and fm.Name or "-")
        end
        -- From FlipbookLayout: Grid2x2 / 4x4 / 8x8 give their size, Custom its
        -- FlipbookSizeX / Y, None "0, 0".
        if P.FlipbookGrid and P.FlipbookGrid.input then
            local lay, layMulti = getCommonFromItems(items, function(it)
                return it.FlipbookLayout
            end)
            if layMulti then
                P.FlipbookGrid.input.Text = "~"
            elseif not lay or lay == Enum.ParticleFlipbookLayout.None then
                P.FlipbookGrid.input.Text = "0, 0"
            elseif lay == Enum.ParticleFlipbookLayout.Grid2x2 then
                P.FlipbookGrid.input.Text = "2, 2"
            elseif lay == Enum.ParticleFlipbookLayout.Grid4x4 then
                P.FlipbookGrid.input.Text = "4, 4"
            elseif lay == Enum.ParticleFlipbookLayout.Grid8x8 then
                P.FlipbookGrid.input.Text = "8, 8"
            elseif lay == Enum.ParticleFlipbookLayout.Custom then
                local sx, sxM = getCommonFromItems(items, function(it)
                    return it.FlipbookSizeX
                end)
                local sy, syM = getCommonFromItems(items, function(it)
                    return it.FlipbookSizeY
                end)
                if sxM or syM then
                    P.FlipbookGrid.input.Text = "~"
                else
                    P.FlipbookGrid.input.Text = math.floor(sx or 1) .. ", " .. math.floor(sy or 1)
                end
            end
        end
        local ff, ffV = getCommonFromItems(items, function(it)
            return it.FlipbookFramerate
        end)
        setInputRange(P.FlipbookFramerate, ff, ffV)
        local fsr, fsrV = getCommonFromItems(items, function(it)
            return it.FlipbookStartRandom
        end)
        if P.FlipbookStartRandom and P.FlipbookStartRandom.toggle then
            if fsrV then
                setToggleMixed(P.FlipbookStartRandom.toggle)
            else
                setToggleState(P.FlipbookStartRandom.toggle, fsr or false)
            end
        end
        local fbf, fbfV = getCommonFromItems(items, function(it)
            return it.FlipbookBlendFrames
        end)
        if P.FlipbookBlendFrames and P.FlipbookBlendFrames.toggle then
            if fbfV then
                setToggleMixed(P.FlipbookBlendFrames.toggle)
            else
                setToggleState(P.FlipbookBlendFrames.toggle, fbf or false)
            end
        end
        local wad, wadV = getCommonFromItems(items, function(it)
            return it.WindAffectsDrag
        end)
        if P.WindAffectsDrag and P.WindAffectsDrag.toggle then
            if wadV then
                setToggleMixed(P.WindAffectsDrag.toggle)
            else
                setToggleState(P.WindAffectsDrag.toggle, wad or false)
            end
        end
        local vi, viV = getCommonFromItems(items, function(it)
            return it.VelocityInheritance
        end)
        setInputValue(P.VelocityInheritance, vi, viV)
        local ts, tsV = getCommonFromItems(items, function(it)
            return it.TimeScale
        end)
        setInputValue(P.TimeScale, ts, tsV)
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(P, items)
        end
    end
end
