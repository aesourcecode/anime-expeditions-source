--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateRope: (Populate, helpers) -> sets Populate.populateRopes(items).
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

    function Populate.populateRopes(items)
        if not UI or not UI.Rope or #items == 0 then
            return
        end
        local R = UI.Rope

        for _, k in ipairs({
            "Brightness",
            "Transparency",
            "Thickness",
            "ThicknessProfile",
            "Timescale",
            "Turbulence",
            "Speed"
        }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if R[k] and R[k].input then
                    R[k].input.Text = "~"
                end
            else
                populateGraphInput(R[k], gv)
            end
        end
        local cv, cm = getCommonFromItems(items, function(it)
            return readProp(it, "Color")
        end)
        if cm then
            if R.Color and R.Color.input then
                R.Color.input.Text = "~"
            end
            if R.Color and R.Color.swatch then
                R.Color.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(R.Color, cv)
        end

        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(R.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(R.Rate, rate, rateV)
        for _, k in ipairs({
            "SegmentCount",
            "RopeLength",
            "WindAmplitude",
            "LaunchSpeed",
            "PositionEvenCycle",
            "RotationEvenCycle"
        }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if typeof(v) == "number" then
                v = NumberRange.new(v)
            end
            setInputRange(R[k], v, vV)
        end
        for _, k in ipairs({
            "Slack",
            "Stiffness",
            "Damping",
            "WindFrequency",
            "TurbulenceFrequency",
            "Drag",
            "GrowIn",
            "DeathWindow",
            "BendStiffness"
        }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            setInputValue(R[k], v, vV)
        end
        local gv, gvV = getCommonFromItems(items, function(it)
            return readProp(it, "Gravity")
        end)
        setInputVec(R.Gravity, gv, gvV, 3)
        local av, avV = getCommonFromItems(items, function(it)
            return readProp(it, "Acceleration")
        end)
        setInputVec(R.Acceleration, av, avV, 3)
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(R.SpreadAngle, sa, saV, 2)
        if R.Pos and R.Pos.refresh then
            R.Pos.refresh()
        end
        if R.Rot and R.Rot.refresh then
            R.Rot.refresh()
        end
        if refreshEvenDots then
            refreshEvenDots(R, "Pos", items)
            refreshEvenDots(R, "Rot", items)
        end
        setDropdown(R.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        setDropdown(R.RotOrder, items, function(it)
            return readProp(it, "RotOrder")
        end)
        if R.PosOffset and R.PosOffset.refresh then
            R.PosOffset.refresh()
        end
        setDropdown(R.DisplacementMode, items, function(it)
            return readProp(it, "DisplacementMode")
        end)
        setDropdown(R.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        setDropdown(R.MotionDirection, items, function(it)
            return readProp(it, "MotionDirection")
        end)
        local mt, mtV = getCommonFromItems(items, function(it)
            return readProp(it, "MotionTarget")
        end)
        if R.MotionTarget and R.MotionTarget.dropdown then
            R.MotionTarget.dropdown.Text = mtV and "~" or (mt or "Start")
        end
        local st, stV = getCommonFromItems(items, function(it)
            return readProp(it, "SpawnTarget")
        end)
        if R.SpawnTarget and R.SpawnTarget.dropdown then
            R.SpawnTarget.dropdown.Text = stV and "~" or (st or "Start")
        end
        local dm, dmV = getCommonFromItems(items, function(it)
            return readProp(it, "DeathMode")
        end)
        if R.DeathMode and R.DeathMode.dropdown then
            R.DeathMode.dropdown.Text = dmV and "~" or (dm or "None")
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(R.Keyframes, kf, kfV)
        local pl, plV = getCommonFromItems(items, function(it)
            return readProp(it, "PartLife")
        end)
        setInputValue(R.Linger, pl, plV)

        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if R.Enabled and R.Enabled.toggle then
            if enV then
                setToggleMixed(R.Enabled.toggle)
            else
                setToggleState(R.Enabled.toggle, en or false)
            end
        end
        local pool, poolV = getCommonFromItems(items, function(it)
            return readProp(it, "Pool")
        end)
        if R.Pool and R.Pool.toggle then
            if poolV then
                setToggleMixed(R.Pool.toggle)
            else
                setToggleState(R.Pool.toggle, pool == true)
            end
        end

        local mode = setAttrDropdown(R.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(R, items)
        local isAnim = mode == "Animate"
        if R.Enabled and R.Enabled.row then
            R.Enabled.row.Visible = not isAnim
        end
        if R.Rate and R.Rate.row then
            R.Rate.row.Visible = not isAnim
        end
        local loop, loopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if R.AnimateLoop and R.AnimateLoop.toggle then
            if loopV then
                setToggleMixed(R.AnimateLoop.toggle)
            else
                setToggleState(R.AnimateLoop.toggle, loop or false)
            end
            R.AnimateLoop.row.Visible = isAnim
        end

        local pm, pmV = getCommonFromItems(items, function(it)
            return readProp(it, "PinMode")
        end)
        if R.PinMode and R.PinMode.dropdown then
            R.PinMode.dropdown.Text = pmV and "~" or (pm or "BothEnds")
        end
        local pinText = pmV and "" or (pm or "BothEnds")
        if R.Target and R.Target.row then
            R.Target.row.Visible = pmV or pinText == "BothEnds" or pinText == "Launch"
        end
        if R.LaunchSpeed and R.LaunchSpeed.row then
            R.LaunchSpeed.row.Visible = pmV or pinText == "Launch"
        end
        for _, k in ipairs({ "Direction", "SpreadAngle" }) do
            if R[k] and R[k].row then
                R[k].row.Visible = pmV or pinText ~= "BothEnds"
            end
        end
        if R.Target and R.Target.label then
            local tv = items[1]:FindFirstChild("Target")
            R.Target.label.Text = getInstancePath(tv and tv:IsA("ObjectValue") and tv.Value or nil)
        end
        setDropdown(R.Material, items, function(it)
            local rt = it:FindFirstChild("RenderTemplate")
            return rt and rt:IsA("BasePart") and rt.Material or nil
        end)

        if R.EmitParent and R.EmitParent.label then
            R.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
        if Populate._syncPreloadToggle then
            Populate._syncPreloadToggle(R, items)
        end
        EventsPopulate.populate(R, items, evHelpers)
    end
end
