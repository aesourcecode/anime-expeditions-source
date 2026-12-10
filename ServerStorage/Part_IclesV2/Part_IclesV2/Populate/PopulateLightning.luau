--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateLightning: (Populate, helpers) -> sets
-- Populate.populateLightnings(items).
return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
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
    local EventsPopulate = helpers.EventsPopulate
    local evHelpers = helpers.evHelpers
    local refreshEvenDots = helpers.refreshEvenDots
    local applyCycleVisibility = helpers.applyCycleVisibility

    -- TargetMode picks the Point / Directional rows; a mixed selection shows every row.
    function Populate.populateLightnings(items)
        if not UI or not UI.Lightning or #items == 0 then
            return
        end
        local L = UI.Lightning

        for _, k in ipairs({
            "Brightness",
            "Transparency",
            "Thickness",
            "ThicknessProfile",
            "Timescale",
            "Speed",
            "Turbulence",
            "DiskSize",
            "DiskTransparency",
            "DiskBrightness"
        }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if L[k] and L[k].input then
                    L[k].input.Text = "~"
                end
            else
                populateGraphInput(L[k], gv)
            end
        end
        for _, k in ipairs({ "Color", "Gradient" }) do
            local cv, cm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if cm then
                if L[k] and L[k].input then
                    L[k].input.Text = "~"
                end
                if L[k] and L[k].swatch then
                    L[k].swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                end
            else
                populateColorInput(L[k], cv)
            end
        end

        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(L.Lifetime, lt, ltV)
        local ln, lnV = getCommonFromItems(items, function(it)
            return readProp(it, "Length")
        end)
        setInputRange(L.Length, ln, lnV)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(L.SpreadAngle, sa, saV, 2)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(L.Rate, rate, rateV)
        local gs, gsV = getCommonFromItems(items, function(it)
            return readProp(it, "GrowthSpeed")
        end)
        if typeof(gs) == "number" then
            gs = NumberRange.new(gs)
        end
        setInputRange(L.GrowthSpeed, gs, gsV)
        -- A plain number stored here reads as a range.
        for _, k in ipairs({
            "SegmentCount",
            "Amplitude",
            "AmplitudeDecay",
            "JitterRate",
            "ScrollSpeed",
            "Waves",
            "ForkChance",
            "ForkDepth",
            "ForkLengthScale",
            "Sag",
            "SagShape"
        }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if typeof(v) == "number" then
                v = NumberRange.new(v)
            end
            setInputRange(L[k], v, vV)
        end

        -- A mixed selection shows every row.
        local sm, smV = getCommonFromItems(items, function(it)
            return readProp(it, "ShapeMode")
        end)
        if L.ShapeMode and L.ShapeMode.dropdown then
            L.ShapeMode.dropdown.Text = smV and "~" or (sm or "Jitter")
        end
        local jitterOnly = not smV and (sm == nil or sm == "Jitter")
        for _, k in ipairs({ "ScrollSpeed", "Waves" }) do
            if L[k] and L[k].row then
                L[k].row.Visible = not jitterOnly
            end
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(L.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(L.Linger, pl, plV)

        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if L.Enabled and L.Enabled.toggle then
            if enV then
                setToggleMixed(L.Enabled.toggle)
            else
                setToggleState(L.Enabled.toggle, en or false)
            end
        end
        local pool, poolV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if L.Pool and L.Pool.toggle then
            if poolV then
                setToggleMixed(L.Pool.toggle)
            else
                setToggleState(L.Pool.toggle, pool ~= false)
            end
        end

        local mode = setAttrDropdown(L.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(L, items)
        local isAnim = mode == "Animate"
        if L.Enabled and L.Enabled.row then
            L.Enabled.row.Visible = not isAnim
        end
        if L.Rate and L.Rate.row then
            L.Rate.row.Visible = not isAnim
        end
        local loop, loopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if L.AnimateLoop and L.AnimateLoop.toggle then
            if loopV then
                setToggleMixed(L.AnimateLoop.toggle)
            else
                setToggleState(L.AnimateLoop.toggle, loop or false)
            end
            L.AnimateLoop.row.Visible = isAnim
        end

        setDropdown(L.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        setDropdown(L.Material, items, function(it)
            local rt = it:FindFirstChild("RenderTemplate")
            return rt and rt:IsA("BasePart") and rt.Material or nil
        end)

        local tm, tmV = getCommonFromItems(items, function(it)
            return readProp(it, "TargetMode")
        end)
        if L.TargetMode and L.TargetMode.dropdown then
            L.TargetMode.dropdown.Text = tmV and "~" or (tm or "Directional")
        end
        local isPoint = not tmV and tm == "Point"
        local isSeek = not tmV and tm == "Seek"
        local isDir = not tmV and (tm == nil or tm == "Directional")
        if L.Target and L.Target.row then
            L.Target.row.Visible = tmV or isPoint
        end
        for _, k in ipairs({ "SeekRadius", "SeekRetarget", "SeekBias", "RetargetSpeed" }) do
            if L[k] and L[k].row then
                L[k].row.Visible = tmV or isSeek
            end
        end
        for _, k in ipairs({ "Length", "SpreadAngle", "Direction" }) do
            if L[k] and L[k].row then
                L[k].row.Visible = tmV or isDir
            end
        end
        if L.GrowthSpeed and L.GrowthSpeed.row then
            L.GrowthSpeed.row.Visible = tmV or not isPoint
        end
        local sr, srV = getCommonFromItems(items, function(it)
            return readProp(it, "SeekRadius")
        end)
        if typeof(sr) == "number" then
            sr = NumberRange.new(sr)
        end
        setInputRange(L.SeekRadius, sr, srV)
        local rt2, rt2V = getCommonFromItems(items, function(it)
            return readProp(it, "SeekRetarget")
        end)
        if L.SeekRetarget and L.SeekRetarget.toggle then
            if rt2V then
                setToggleMixed(L.SeekRetarget.toggle)
            else
                setToggleState(L.SeekRetarget.toggle, rt2 == true)
            end
        end
        setInputValue(
            L.SeekBias,
            getCommonFromItems(items, function(it)
                return readProp(it, "SeekBias")
            end)
        )
        setInputValue(
            L.RetargetSpeed,
            getCommonFromItems(items, function(it)
                return readProp(it, "RetargetSpeed")
            end)
        )

        setDropdown(L.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        setDropdown(L.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        setDropdown(L.DirMode, items, function(it)
            return readProp(it, "DirMode")
        end)
        local rcy, rcyV = getCommonFromItems(items, function(it)
            return readProp(it, "RotationEvenCycle")
        end)
        setInputRange(L.RotationEvenCycle, rcy, rcyV)
        local pcy, pcyV = getCommonFromItems(items, function(it)
            return readProp(it, "PositionEvenCycle")
        end)
        setInputRange(L.PositionEvenCycle, pcy, pcyV)
        if L.Rot and L.Rot.refresh then
            L.Rot.refresh()
        end
        if L.Pos and L.Pos.refresh then
            L.Pos.refresh()
        end
        refreshEvenDots(L, "Rot", items)
        refreshEvenDots(L, "Pos", items)
        applyCycleVisibility(L, items, readProp)

        if L.PosOffset and L.PosOffset.refresh then
            L.PosOffset.refresh()
        end
        setDropdown(L.DisplacementMode, items, function(it)
            return readProp(it, "DisplacementMode")
        end)
        local av, avV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(L.Acceleration, av, avV, 3)
        local dg, dgV = getCommonFromItems(items, function(it)
            return readProp(it, "Drag")
        end)
        setInputValue(L.Drag, dg, dgV)
        local ltf, ltfV = getCommonFromItems(items, function(it)
            return readProp(it, "TurbulenceFrequency")
        end)
        setInputValue(L.TurbulenceFrequency, ltf, ltfV)

        -- Fields shown only when UseShape is on for every item.
        local us, usV = getCommonFromItems(items, function(it)
            return readProp(it, "UseShape")
        end)
        if L.UseShape and L.UseShape.toggle then
            if usV then
                setToggleMixed(L.UseShape.toggle)
            else
                setToggleState(L.UseShape.toggle, us == true)
            end
            if L.UseShape.fields then
                L.UseShape.fields.Visible = not usV and us == true
            end
        end
        setDropdown(L.Shape, items, function(it)
            return readProp(it, "Shape")
        end)
        setDropdown(L.ShapeInOut, items, function(it)
            return readProp(it, "ShapeInOut")
        end)
        local sd, sdV = getCommonFromItems(items, function(it)
            return readProp(it, "ShapeDirection")
        end)
        if L.ShapeDirection and L.ShapeDirection.dropdown then
            L.ShapeDirection.dropdown.Text = sdV and "~" or (sd or "Emitter")
        end
        local spv, spvV = getCommonFromItems(items, function(it)
            return readProp(it, "ShapePartial")
        end)
        setInputValue(L.ShapePartial, spv, spvV)
        local function shapePartOf(it)
            local sp = it:FindFirstChild("ShapePart")
            return sp and sp:IsA("ObjectValue") and sp.Value or nil
        end
        if L.ShapePart and L.ShapePart.label then
            L.ShapePart.label.Text = getInstancePath(shapePartOf(items[1]))
        end

        -- Fields shown only when DiskEnabled is on for every item.
        local de, deV = getCommonFromItems(items, function(it)
            return readProp(it, "DiskEnabled")
        end)
        if L.DiskEnabled and L.DiskEnabled.toggle then
            if deV then
                setToggleMixed(L.DiskEnabled.toggle)
            else
                setToggleState(L.DiskEnabled.toggle, de == true)
            end
            if L.DiskEnabled.fields then
                L.DiskEnabled.fields.Visible = not deV and de == true
            end
        end
        -- Manual-only rows; a mixed selection shows every row.
        local dm, dmV = getCommonFromItems(items, function(it)
            return readProp(it, "DiskMode")
        end)
        if L.DiskMode and L.DiskMode.dropdown then
            L.DiskMode.dropdown.Text = dmV and "~" or (dm or "Follow")
        end
        local manualDisk = dmV or dm == "Manual"
        for _, k in ipairs({ "DiskTransparency", "DiskBrightness" }) do
            if L[k] and L[k].row then
                L[k].row.Visible = manualDisk
            end
        end
        setInputValue(
            L.DiskTexture,
            getCommonFromItems(items, function(it)
                return readProp(it, "DiskTexture")
            end)
        )
        setInputValue(
            L.DiskOffset,
            getCommonFromItems(items, function(it)
                return readProp(it, "DiskOffset")
            end)
        )

        local function targetOf(it)
            local t = it:FindFirstChild("Target")
            return t and t:IsA("ObjectValue") and t.Value or nil
        end
        if L.Target and L.Target.label then
            L.Target.label.Text = getInstancePath(targetOf(items[1]))
        end
        if L.EmitParent and L.EmitParent.label then
            L.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        helpers.populateLinkRows(L, items, helpers.linkRowHelpers)
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(L, items)
        end
        EventsPopulate.populate(L, items, evHelpers)
    end
end
