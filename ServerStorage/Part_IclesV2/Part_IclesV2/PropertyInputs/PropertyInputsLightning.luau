--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsLightning: wires the Lightning section. (deps) from PropertyInputs/init.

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
    local wireAxisInput = deps.wireAxisInput
    local wireAxisEvenToggles = deps.wireAxisEvenToggles
    local wireRotOrder = deps.wireRotOrder
    local wirePosMode = deps.wirePosMode
    local wireConfigButtons = C.wireConfigButtons

    local LN = UI.Lightning
    if not LN then
        return
    end
    local function sln()
        return ctx.selectedLightnings
    end

    wireEmissionMode(LN, function()
        return ctx.selectedLightnings
    end, "LN")
    deps.wireLinkMode(LN, sln)
    deps.wireLinkAxes(LN, sln, "Lightning_")
    wireItemAttrToggle(LN, "PreloadTexture", function()
        return ctx.selectedLightnings
    end, "LN")
    C.cInput(LN, "Rate", tonumber, "LN")
    C.cInput(LN, "Keyframes", tonumber, "LN", "TotalKeyFrames")
    C.cInput(LN, "Linger", tonumber, "LN", "PartLife")
    C.cInput(LN, "Lifetime", safeRange, "LN")
    C.cInput(LN, "Length", safeRange, "LN")
    C.cInput(LN, "GrowthSpeed", safeRange, "LN")
    C.cInput(LN, "SpreadAngle", function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return Vector2.new(v[1], v[2])
    end, "LN")
    -- Rolled per bolt: "min, max", or one number for a fixed value.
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
        C.cInput(LN, k, safeRange, "LN")
    end

    -- Populate applies the same row gating on a fill.
    if LN.ShapeMode and LN.ShapeMode.setOnChanged then
        LN.ShapeMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local text = LN.ShapeMode.dropdown.Text
                if text ~= "Jitter" and text ~= "Scroll" and text ~= "JitterScroll" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set ShapeMode")
                for _, item in ipairs(items) do
                    writeProp(item, "ShapeMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set ShapeMode")
                local scrolls = text ~= "Jitter"
                for _, k in ipairs({ "ScrollSpeed", "Waves" }) do
                    if LN[k] and LN[k].row then
                        LN[k].row.Visible = scrolls
                    end
                end
            end)
        end)
    end
    C.cToggle(LN, "Enabled", "LN")
    C.cToggle(LN, "Pool", "LN")
    C.cDropdown(LN, "Direction", Enum.NormalId, "LN", "EmissionDirection")

    -- UseShape scatters from the volume; in Directional mode the shape's outward normal
    -- aims the bolt.
    if LN.UseShape and LN.UseShape.toggle then
        deps.Connections["T_UseShape_LN"] = LN.UseShape.toggle.Activated:Connect(function()
            task.defer(function()
                local val = LN.UseShape.toggle:GetAttribute("IsOn")
                if LN.UseShape.fields then
                    LN.UseShape.fields.Visible = val
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle UseShape")
                deps.sel.writeForLightnings("UseShape", val)
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle UseShape")
            end)
        end)
    end
    if LN.DiskEnabled and LN.DiskEnabled.toggle then
        deps.Connections["T_DiskEnabled_LN"] = LN.DiskEnabled.toggle.Activated:Connect(function()
            task.defer(function()
                local val = LN.DiskEnabled.toggle:GetAttribute("IsOn")
                if LN.DiskEnabled.fields then
                    LN.DiskEnabled.fields.Visible = val
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle DiskEnabled")
                deps.sel.writeForLightnings("DiskEnabled", val)
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle DiskEnabled")
            end)
        end)
    end
    -- Manual shows the transparency and brightness graphs.
    if LN.DiskMode and LN.DiskMode.setOnChanged then
        LN.DiskMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local text = LN.DiskMode.dropdown.Text
                if text ~= "Follow" and text ~= "Manual" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set DiskMode")
                for _, item in ipairs(items) do
                    writeProp(item, "DiskMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set DiskMode")
                local manual = text == "Manual"
                for _, k in ipairs({ "DiskTransparency", "DiskBrightness" }) do
                    if LN[k] and LN[k].row then
                        LN[k].row.Visible = manual
                    end
                end
            end)
        end)
    end
    C.cInput(LN, "DiskTexture", function(t)
        if t == "none" then
            return ""
        end
        return t
    end, "LN")
    C.cInput(LN, "DiskOffset", tonumber, "LN")
    C.cDropdown(LN, "Shape", Enum.ParticleEmitterShape, "LN")
    C.cDropdown(LN, "ShapeInOut", Enum.ParticleEmitterShapeInOut, "LN")
    C.cInput(LN, "ShapePartial", tonumber, "LN")

    local rangeParser = function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
    end
    wireAxisInput(LN, "Rot", rangeParser, sln, deps.sel.writeForLightnings, "AI_LN_")
    wireAxisInput(LN, "Pos", rangeParser, sln, deps.sel.writeForLightnings, "AI_LN_POS_")
    wireAxisEvenToggles(LN, "Rot", sln, "LN")
    wireAxisEvenToggles(LN, "Pos", sln, "LN")
    C.cInput(LN, "RotationEvenCycle", safeRange, "LN")
    C.cInput(LN, "PositionEvenCycle", safeRange, "LN")
    wireRotOrder(LN, sln, "LN")
    wirePosMode(LN, sln, "LN")

    -- Origin motion (the Part's Movement keys).
    C.cInput(LN, "Drag", tonumber, "LN")
    C.cInput(LN, "TurbulenceFrequency", tonumber, "LN")
    C.cInput(LN, "Acceleration", function(t)
        local v = parseCSV(t, 3)
        if not v then
            return nil
        end
        return Vector3.new(v[1], v[2], v[3])
    end, "LN")
    deps.wireAxisGraphSelect(LN, "PosOffset", sln, "LN")
    deps.wireDisplacementMode(LN, sln, "LN")
    -- Not deps.wireDirMode, which also writes the Part engine's VelocityVectored.
    if LN.DirMode and LN.DirMode.setOnChanged then
        LN.DirMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local text = LN.DirMode.dropdown.Text
                if text ~= "RigidLocal" and text ~= "Local" and text ~= "Global" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set DirMode")
                for _, item in ipairs(items) do
                    writeProp(item, "DirMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set DirMode")
            end)
        end)
    end
    -- Emitter is the authored Direction; Radial is the shape's outward normal.
    if LN.ShapeDirection and LN.ShapeDirection.setOnChanged then
        LN.ShapeDirection.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local text = LN.ShapeDirection.dropdown.Text
                if text ~= "Emitter" and text ~= "Radial" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set ShapeDirection")
                for _, item in ipairs(items) do
                    writeProp(item, "ShapeDirection", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set ShapeDirection")
            end)
        end)
    end

    -- Target shows for Point; SeekRadius and Retarget for Seek; Length, Spread and
    -- Direction for Directional; GrowthSpeed for Directional and Seek. Populate applies
    -- the same on a fill.
    if LN.TargetMode and LN.TargetMode.setOnChanged then
        LN.TargetMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local text = LN.TargetMode.dropdown.Text
                if text ~= "Directional" and text ~= "Point" and text ~= "Seek" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set TargetMode")
                for _, item in ipairs(items) do
                    writeProp(item, "TargetMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set TargetMode")
                if LN.Target and LN.Target.row then
                    LN.Target.row.Visible = text == "Point"
                end
                for _, k in ipairs({ "SeekRadius", "SeekRetarget", "SeekBias", "RetargetSpeed" }) do
                    if LN[k] and LN[k].row then
                        LN[k].row.Visible = text == "Seek"
                    end
                end
                for _, k in ipairs({ "Length", "SpreadAngle", "Direction" }) do
                    if LN[k] and LN[k].row then
                        LN[k].row.Visible = text == "Directional"
                    end
                end
                if LN.GrowthSpeed and LN.GrowthSpeed.row then
                    LN.GrowthSpeed.row.Visible = text ~= "Point"
                end
            end)
        end)
    end
    C.cInput(LN, "SeekRadius", safeRange, "LN")
    C.cToggle(LN, "SeekRetarget", "LN")
    C.cInput(LN, "SeekBias", tonumber, "LN")
    C.cInput(LN, "RetargetSpeed", tonumber, "LN")

    -- On the LIVE RenderTemplate: the segments copy its material.
    if LN.Material and LN.Material.setOnChanged then
        LN.Material.setOnChanged(function()
            local items = { table.unpack(ctx.selectedLightnings) }
            task.defer(function()
                local matName = LN.Material.dropdown.Text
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
        "Speed",
        "Turbulence",
        "DiskSize",
        "DiskTransparency",
        "DiskBrightness"
    }) do
        C.cGraphDots(LN, k, sln, readProp, writeProp)
        C.cGraphInline(LN, k, sln, writeProp, "LN_")
    end
    for _, k in ipairs({ "Color", "Gradient" }) do
        C.cColorDots(LN, k, sln, readProp, writeProp)
        C.cColorInline(LN, k, sln, writeProp, "LN_")
        C.cColorSwatch(LN, k, sln, readProp, writeProp)
    end
    wireConfigButtons(LN, function()
        return ctx.selectedLightnings
    end)
end
