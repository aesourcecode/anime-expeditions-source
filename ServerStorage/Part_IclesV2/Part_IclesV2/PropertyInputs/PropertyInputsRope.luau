--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsRope: wires the Rope section. (deps) from PropertyInputs/init.

-- Writes to the LIVE RenderTemplate skip TypeRegistry.write, so they bump its _PoolGen
-- here.
local function bumpRTPoolGen(item)
    if not item then
        return
    end
    local rt = item:FindFirstChild("RenderTemplate")
    if not rt then
        return
    end
    local cur = rt:GetAttribute("_PoolGen") or 0
    pcall(function()
        rt:SetAttribute("_PoolGen", cur + 1)
    end)
end

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local parseCSV = deps.parseCSV
    local safeRange = deps.safeRange
    local wireEmissionMode = deps.wireEmissionMode
    local wireItemAttrToggle = deps.wireItemAttrToggle
    local wireConfigButtons = C.wireConfigButtons

    local RP = UI.Rope
    if not RP then
        return
    end
    local function srp()
        return ctx.selectedRopes
    end

    wireEmissionMode(RP, function()
        return ctx.selectedRopes
    end, "RP")
    wireItemAttrToggle(RP, "PreloadTexture", function()
        return ctx.selectedRopes
    end, "RP")
    C.cInput(RP, "Rate", tonumber, "RP")
    C.cInput(RP, "Keyframes", tonumber, "RP", "TotalKeyFrames")
    C.cInput(RP, "Linger", tonumber, "RP", "PartLife")
    C.cInput(RP, "Lifetime", safeRange, "RP")
    for _, k in ipairs({ "SegmentCount", "RopeLength", "WindAmplitude", "LaunchSpeed" }) do
        C.cInput(RP, k, safeRange, "RP")
    end
    C.cInput(RP, "Slack", tonumber, "RP")
    C.cInput(RP, "Stiffness", tonumber, "RP")
    C.cInput(RP, "Damping", tonumber, "RP")
    C.cInput(RP, "WindFrequency", tonumber, "RP")
    C.cInput(RP, "TurbulenceFrequency", tonumber, "RP")
    C.cInput(RP, "Drag", tonumber, "RP")
    local vec3Parser = function(t)
        local v = parseCSV(t, 3)
        if not v then
            return nil
        end
        return Vector3.new(v[1], v[2], v[3])
    end
    C.cInput(RP, "Gravity", vec3Parser, "RP")
    C.cInput(RP, "Acceleration", vec3Parser, "RP")
    C.cInput(RP, "SpreadAngle", function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return Vector2.new(v[1], v[2])
    end, "RP")
    C.cInput(RP, "GrowIn", tonumber, "RP")
    C.cInput(RP, "DeathWindow", tonumber, "RP")
    C.cInput(RP, "BendStiffness", tonumber, "RP")
    C.cToggle(RP, "Enabled", "RP")
    C.cToggle(RP, "Pool", "RP")
    C.cDropdown(RP, "Direction", Enum.NormalId, "RP", "EmissionDirection")
    C.cDropdown(RP, "MotionDirection", Enum.NormalId, "RP")

    local rangeParser = function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
    end
    deps.wireAxisInput(RP, "Pos", rangeParser, srp, deps.sel.writeForRopes, "AI_RP_POS_")
    deps.wireAxisInput(RP, "Rot", rangeParser, srp, deps.sel.writeForRopes, "AI_RP_ROT_")
    deps.wireAxisEvenToggles(RP, "Pos", srp, "RP")
    deps.wireAxisEvenToggles(RP, "Rot", srp, "RP")
    C.cInput(RP, "PositionEvenCycle", safeRange, "RP")
    C.cInput(RP, "RotationEvenCycle", safeRange, "RP")
    deps.wireRotOrder(RP, srp, "RP")
    deps.wirePosMode(RP, srp, "RP")

    for _, def in ipairs({
        { key = "SpawnTarget", valid = { Start = true, End = true } },
        { key = "DeathMode", valid = { None = true, Retract = true, Release = true } }
    }) do
        local ref = RP[def.key]
        if ref and ref.setOnChanged then
            ref.setOnChanged(function()
                local items = { table.unpack(ctx.selectedRopes) }
                task.defer(function()
                    local text = ref.dropdown.Text
                    if not def.valid[text] then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. def.key)
                    for _, item in ipairs(items) do
                        writeProp(item, def.key, text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. def.key)
                end)
            end)
        end
    end

    -- Anchor motion, as for Lightning; DisplacementMode's Local and RigidLocal are the
    -- same on a rope.
    deps.wireAxisGraphSelect(RP, "PosOffset", srp, "RP")
    deps.wireDisplacementMode(RP, srp, "RP")

    -- Populate applies the same gating on a fill.
    local function gatePinRows(text)
        -- End Anchor is also the launch destination; Direction and Spread aim StartOnly
        -- and Launch.
        if RP.Target and RP.Target.row then
            RP.Target.row.Visible = text == "BothEnds" or text == "Launch"
        end
        if RP.LaunchSpeed and RP.LaunchSpeed.row then
            RP.LaunchSpeed.row.Visible = text == "Launch"
        end
        for _, k in ipairs({ "Direction", "SpreadAngle" }) do
            if RP[k] and RP[k].row then
                RP[k].row.Visible = text ~= "BothEnds"
            end
        end
    end
    if RP.PinMode and RP.PinMode.setOnChanged then
        RP.PinMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedRopes) }
            task.defer(function()
                local text = RP.PinMode.dropdown.Text
                if text ~= "BothEnds" and text ~= "StartOnly" and text ~= "Launch" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set PinMode")
                for _, item in ipairs(items) do
                    writeProp(item, "PinMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set PinMode")
                gatePinRows(text)
            end)
        end)
    end

    if RP.MotionTarget and RP.MotionTarget.setOnChanged then
        RP.MotionTarget.setOnChanged(function()
            local items = { table.unpack(ctx.selectedRopes) }
            task.defer(function()
                local text = RP.MotionTarget.dropdown.Text
                if text ~= "Start" and text ~= "End" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set MotionTarget")
                for _, item in ipairs(items) do
                    writeProp(item, "MotionTarget", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set MotionTarget")
            end)
        end)
    end

    -- On the LIVE RenderTemplate: the segments copy its material.
    if RP.Material and RP.Material.setOnChanged then
        RP.Material.setOnChanged(function()
            local items = { table.unpack(ctx.selectedRopes) }
            task.defer(function()
                local matName = RP.Material.dropdown.Text
                local ok, mat = pcall(function()
                    return Enum.Material[matName]
                end)
                if ok and mat then
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Material")
                    for _, item in ipairs(items) do
                        local rt = item:FindFirstChild("RenderTemplate")
                        if rt and rt:IsA("BasePart") then
                            rt.Material = mat
                            bumpRTPoolGen(item)
                        end
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set Material")
                end
            end)
        end)
    end

    for _, k in ipairs({
        "Brightness",
        "Transparency",
        "Thickness",
        "ThicknessProfile",
        "Timescale",
        "Turbulence",
        "Speed"
    }) do
        C.cGraphDots(RP, k, srp, readProp, writeProp)
        C.cGraphInline(RP, k, srp, writeProp, "RP_")
    end
    C.cColorDots(RP, "Color", srp, readProp, writeProp)
    C.cColorInline(RP, "Color", srp, writeProp, "RP_")
    C.cColorSwatch(RP, "Color", srp, readProp, writeProp)
    wireConfigButtons(RP, function()
        return ctx.selectedRopes
    end)
end
