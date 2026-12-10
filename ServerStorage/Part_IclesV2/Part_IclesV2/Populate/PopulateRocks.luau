--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateRocks: (Populate, helpers) -> sets Populate.populateRocks(items).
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

    function Populate.populateRocks(items)
        if not UI or not UI.Rocks or #items == 0 then
            return
        end
        local R = UI.Rocks

        for _, k in ipairs({ "Speed", "Brightness", "Transparency", "Scale", "Timescale" }) do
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
        local sa, saV = getCommonFromItems(items, function(it)
            return readProp(it, "SpreadAngle")
        end)
        setInputVec(R.SpreadAngle, sa, saV, 2)
        for _, k in ipairs({ "ChunkCount", "ChunkScale", "Gravity", "Bounciness", "Friction", "TumbleSpeed" }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if typeof(v) == "number" then
                v = NumberRange.new(v)
            end
            setInputRange(R[k], v, vV)
        end
        if R.Pos and R.Pos.refresh then
            R.Pos.refresh()
        end
        if refreshEvenDots then
            refreshEvenDots(R, "Pos", items)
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
                setToggleState(R.Pool.toggle, pool ~= false)
            end
        end
        local so, soV = getCommonFromItems(items, function(it)
            return readProp(it, "SinkOut")
        end)
        if R.SinkOut and R.SinkOut.toggle then
            if soV then
                setToggleMixed(R.SinkOut.toggle)
            else
                setToggleState(R.SinkOut.toggle, so ~= false)
            end
        end
        local ifl, iflV = getCommonFromItems(items, function(it)
            return readProp(it, "InheritFloor")
        end)
        if R.InheritFloor and R.InheritFloor.toggle then
            if iflV then
                setToggleMixed(R.InheritFloor.toggle)
            else
                setToggleState(R.InheritFloor.toggle, ifl == true)
            end
        end
        local hpc, hpcV = getCommonFromItems(items, function(it)
            return readProp(it, "HitPerChunk")
        end)
        if R.HitPerChunk and R.HitPerChunk.toggle then
            if hpcV then
                setToggleMixed(R.HitPerChunk.toggle)
            else
                setToggleState(R.HitPerChunk.toggle, hpc == true)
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

        setDropdown(R.Direction, items, function(it)
            return readProp(it, "EmissionDirection")
        end)
        setDropdown(R.PosMode, items, function(it)
            return readProp(it, "PosMode")
        end)
        local bm, bmV = getCommonFromItems(items, function(it)
            return readProp(it, "BurstMode")
        end)
        if R.BurstMode and R.BurstMode.dropdown then
            R.BurstMode.dropdown.Text = bmV and "~" or (bm or "Directional")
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
