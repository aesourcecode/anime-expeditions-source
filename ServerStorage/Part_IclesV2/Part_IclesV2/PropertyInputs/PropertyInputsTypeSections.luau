--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsTypeSections: wires the Part, Beam, PointLight, Highlight, TrailEmitter,
-- Trail, BeamNative, Attachment and Model sections. (deps) from PropertyInputs/init.

-- Writes to the LIVE RenderTemplate skip TypeRegistry.write, so they bump its _PoolGen
-- here, or pooled visuals would keep the old Material, Texture or Attachment.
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
    local sel = deps.sel
    local Connections = deps.Connections
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local parseCSV = deps.parseCSV
    local safeRange = deps.safeRange
    local wireAxisGraphSelect = deps.wireAxisGraphSelect
    local wireAxisInput = deps.wireAxisInput
    local wireAxisEvenToggles = deps.wireAxisEvenToggles
    local wireLinkMode = deps.wireLinkMode
    local wireLinkAxes = deps.wireLinkAxes
    local wireRotMode = deps.wireRotMode
    local wireRotOrder = deps.wireRotOrder
    local wirePosMode = deps.wirePosMode
    local wireDisplacementMode = deps.wireDisplacementMode
    local wireOrientation = deps.wireOrientation
    local wireDirMode = deps.wireDirMode
    local wireEmissionMode = deps.wireEmissionMode
    local wireItemAttrToggle = deps.wireItemAttrToggle
    local wireConfigButtons = C.wireConfigButtons

    local P = UI.Part
    if P then
        C.cInput(P, "Rate", tonumber, "Part")
        C.cInput(P, "Drag", tonumber, "Part")
        C.cInput(P, "ShapePartial", tonumber, "Part")
        C.cInput(P, "Keyframes", tonumber, "Part", "TotalKeyFrames")
        C.cInput(P, "Linger", tonumber, "Part", "PartLife")
        C.cInput(P, "Lifetime", safeRange, "Part")
        C.cInput(P, "RotX", safeRange, "Part")
        C.cInput(P, "RotY", safeRange, "Part")
        C.cInput(P, "RotZ", safeRange, "Part")
        C.cInput(P, "RotationEvenCycle", safeRange, "Part")
        C.cInput(P, "PositionEvenCycle", safeRange, "Part")
        C.cInput(P, "SpreadAngle", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return Vector2.new(v[1], v[2])
        end, "Part")
        C.cInput(P, "Acceleration", function(t)
            local v = parseCSV(t, 3)
            if not v then
                return nil
            end
            return Vector3.new(v[1], v[2], v[3])
        end, "Part")
        C.cToggle(P, "InvertMotion", "Part")
        C.cToggle(P, "Enabled", "Part")
        C.cToggle(P, "Pool", "Part")
        wireDirMode(P, function()
            return ctx.selectedParts
        end, "Part")
        wireOrientation(P, function()
            return ctx.selectedParts
        end, "Part")
        C.cInput(P, "ZOffset", tonumber, "Part")
        C.cToggle(P, "FlipStartRandom", "Part", "FlipbookStartRandom")
        C.cToggle(P, "FlipReverse", "Part", "FlipbookReverse")
        wireEmissionMode(P, function()
            return ctx.selectedParts
        end, "Part")
        wireItemAttrToggle(P, "PreloadTexture", function()
            return ctx.selectedParts
        end, "Part")
        wireLinkMode(P, function()
            return ctx.selectedParts
        end)
        wireLinkAxes(P, function()
            return ctx.selectedParts
        end, "Part_")
        wireConfigButtons(P, function()
            return ctx.selectedParts
        end)

        -- UseShape is its own boolean attribute; ShapeInOut is a separate dropdown.
        if P.UseShape and P.UseShape.toggle then
            Connections["T_UseShape_Part"] = P.UseShape.toggle.Activated:Connect(function()
                task.defer(function()
                    local val = P.UseShape.toggle:GetAttribute("IsOn")
                    if P.UseShape.fields then
                        P.UseShape.fields.Visible = val
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle UseShape")
                    sel.writeForParts("UseShape", val)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Toggle UseShape")
                end)
            end)
        end

        C.cToggleGroup(P, "AccelerationTowardsInstance", "Part", "Accel toward")

        C.cDropdown(P, "Direction", Enum.NormalId, "Part", "EmissionDirection")
        C.cDropdown(P, "Shape", Enum.ParticleEmitterShape, "Part")
        C.cDropdown(P, "ShapeInOut", Enum.ParticleEmitterShapeInOut, "Part")
        C.cToggle(P, "LookAtInitially", "Part")
        C.cDropdown(P, "FlipMode", Enum.ParticleFlipbookMode, "Part", "FlipbookMode")
        C.cDropdown(P, "MeshFrameMode", Enum.ParticleFlipbookMode, "Part")
        C.cInput(P, "MeshFrameFramerate", safeRange, "Part")
        C.cToggle(P, "MeshFrameStartRandom", "Part")
        C.cToggle(P, "MeshFrameReverse", "Part")

        if P.Material and P.Material.setOnChanged then
            P.Material.setOnChanged(function()
                local items = { table.unpack(ctx.selectedParts) }
                task.defer(function()
                    local matName = P.Material.dropdown.Text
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
        wireRotMode(P, function()
            return ctx.selectedParts
        end, "Part")
        wireRotOrder(P, function()
            return ctx.selectedParts
        end, "Part")

        C.cInput(P, "FlipFramerate", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, "Part", "FlipbookFramerate")

        local function sp()
            return ctx.selectedParts
        end
        for _, k in ipairs({ "Brightness", "Transparency", "Speed", "AccelStrength", "Timescale", "Turbulence" }) do
            C.cGraphDots(P, k, sp, readProp, writeProp)
            C.cGraphInline(P, k, sp, writeProp, "P_")
        end
        C.cInput(P, "TurbulenceFrequency", tonumber, "Part")
        C.cColorDots(P, "Color", sp, readProp, writeProp)
        C.cColorInline(P, "Color", sp, writeProp, "P_")
        C.cColorSwatch(P, "Color", sp, readProp, writeProp)

        wireAxisGraphSelect(P, "Size", sp, "Part")
        wireAxisGraphSelect(P, "RotSpeed", sp, "Part")
        wireAxisGraphSelect(P, "PosOffset", sp, "Part")
        wireAxisInput(P, "Rot", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sp, sel.writeForParts, "AI_")
        wireAxisInput(P, "Pos", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sp, sel.writeForParts, "AI_POS_")
        wireAxisEvenToggles(P, "Rot", sp, "Part")
        wireAxisEvenToggles(P, "Pos", sp, "Part")
        wirePosMode(P, function()
            return ctx.selectedParts
        end, "Part")
        wireDisplacementMode(P, function()
            return ctx.selectedParts
        end, "Part")
    end

    local B = UI.Beam
    if B then
        C.cInput(B, "Rate", tonumber, "Beam")
        C.cInput(B, "Keyframes", tonumber, "Beam", "TotalKeyFrames")
        C.cInput(B, "Lifetime", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, "Beam", "Lifetime")
        C.cToggle(B, "Enabled", "Beam")
        C.cToggle(B, "Pool", "Beam")
        C.cToggle(B, "FlipStartRandom", "Beam", "FlipbookStartRandom")
        C.cToggle(B, "FlipReverse", "Beam", "FlipbookReverse")
        C.cToggle(B, "FaceCamera", "Beam")
        C.cInput(B, "ZOffset", tonumber, "Beam")
        C.cDropdown(B, "TextureMode", Enum.TextureMode, "Beam")
        wireEmissionMode(B, function()
            return ctx.selectedBeams
        end, "Beam")
        wireItemAttrToggle(B, "PreloadTexture", function()
            return ctx.selectedBeams
        end, "Beam")
        C.cDropdown(B, "FlipMode", Enum.ParticleFlipbookMode, "Beam", "FlipbookMode")
        C.cInput(B, "FlipFramerate", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, "Beam", "FlipbookFramerate")

        local function sb()
            return ctx.selectedBeams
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
            "Timescale"
        }) do
            C.cGraphDots(B, k, sb, readProp, writeProp)
            C.cGraphInline(B, k, sb, writeProp, "B_")
        end

        if B.Texture and B.Texture.input then
            local beamTexSaved = B.Texture.input.Text
            local beamTexSnap = nil
            Connections["Beam_TexF"] = B.Texture.input.Focused:Connect(function()
                beamTexSaved = B.Texture.input.Text
                -- The Beams at focus, so a selection change before FocusLost cannot
                -- redirect the write.
                beamTexSnap = { table.unpack(ctx.selectedBeams) }
            end)
            Connections["Beam_Tex"] = B.Texture.input.FocusLost:Connect(function()
                local txt = B.Texture.input.Text
                if txt == "~" then
                    beamTexSnap = nil
                    return
                end
                local texVal = ""
                if txt ~= "" and txt ~= "-" then
                    local id = txt:match("%d+")
                    if not id then
                        B.Texture.input.Text = beamTexSaved
                        C.flashInvalid(B.Texture.input)
                        beamTexSnap = nil
                        return
                    end
                    texVal = "rbxassetid://" .. id
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit Beam Texture")
                for _, beam in ipairs(beamTexSnap or ctx.selectedBeams) do
                    pcall(function()
                        beam.Texture = texVal
                    end)
                    local rt = beam:FindFirstChild("RenderTemplate")
                    if rt and rt:IsA("Beam") then
                        pcall(function()
                            rt.Texture = texVal
                        end)
                        bumpRTPoolGen(beam)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit Beam Texture")
                beamTexSnap = nil
            end)
        end
        wireConfigButtons(B, function()
            return ctx.selectedBeams
        end)
    end

    local PL = UI.PointLight
    if PL then
        C.cInput(PL, "Rate", tonumber, "PL")
        C.cInput(PL, "Keyframes", tonumber, "PL", "TotalKeyFrames")
        C.cInput(PL, "Linger", tonumber, "PL", "PartLife")
        C.cInput(PL, "Lifetime", safeRange, "PL")
        C.cToggle(PL, "Enabled", "PL")
        C.cToggle(PL, "Shadows", "PL")
        C.cToggle(PL, "Pool", "PL")
        C.cDropdown(PL, "Face", Enum.NormalId, "PL")

        local function spl()
            return ctx.selectedPointLights
        end
        for _, k in ipairs({ "Range", "Brightness", "Angle", "Timescale" }) do
            C.cGraphDots(PL, k, spl, readProp, writeProp)
            C.cGraphInline(PL, k, spl, writeProp, "PL_")
        end
        C.cColorDots(PL, "Color", spl, readProp, writeProp)
        C.cColorInline(PL, "Color", spl, writeProp, "PL_")
        C.cColorSwatch(PL, "Color", spl, readProp, writeProp)
        wireConfigButtons(PL, function()
            return ctx.selectedPointLights
        end)
    end

    local HL = UI.Highlight
    if HL then
        wireEmissionMode(HL, function()
            return ctx.selectedHighlights
        end, "Highlight")
        wireItemAttrToggle(HL, "AnimateLoop", function()
            return ctx.selectedHighlights
        end, "Highlight")
        C.cInput(HL, "Rate", tonumber, "HL")
        C.cInput(HL, "Keyframes", tonumber, "HL", "TotalKeyFrames")
        C.cInput(HL, "Linger", tonumber, "HL", "PartLife")
        C.cInput(HL, "Lifetime", safeRange, "HL")
        C.cToggle(HL, "Enabled", "HL")
        C.cToggle(HL, "Pool", "HL")
        C.cDropdown(HL, "DepthMode", Enum.HighlightDepthMode, "HL")

        local function shl()
            return ctx.selectedHighlights
        end
        for _, k in ipairs({ "FillTransparency", "OutlineTransparency", "Timescale" }) do
            C.cGraphDots(HL, k, shl, readProp, writeProp)
            C.cGraphInline(HL, k, shl, writeProp, "HL_")
        end
        for _, k in ipairs({ "FillColor", "OutlineColor" }) do
            C.cColorDots(HL, k, shl, readProp, writeProp)
            C.cColorInline(HL, k, shl, writeProp, "HL_")
            C.cColorSwatch(HL, k, shl, readProp, writeProp)
        end
        wireConfigButtons(HL, function()
            return ctx.selectedHighlights
        end)
    end

    local TE = UI.TrailEmitter
    if TE then
        wireEmissionMode(TE, function()
            return ctx.selectedTrailEmitters
        end, "TrailEmitter")
        wireItemAttrToggle(TE, "AnimateLoop", function()
            return ctx.selectedTrailEmitters
        end, "TrailEmitter")
        C.cInput(TE, "Rate", tonumber, "TE")
        C.cInput(TE, "Keyframes", tonumber, "TE", "TotalKeyFrames")
        C.cInput(TE, "Linger", tonumber, "TE", "PartLife")
        C.cInput(TE, "Lifetime", safeRange, "TE")
        C.cInput(TE, "TrailLife", safeRange, "TE")
        C.cToggle(TE, "Enabled", "TE")
        C.cToggle(TE, "Pool", "TE")
        C.cToggle(TE, "TrailFlipbookStartRandom", "TE")
        C.cToggle(TE, "TrailFlipbookReverse", "TE")
        C.cDropdown(TE, "TrailFlipbookMode", Enum.ParticleFlipbookMode, "TE")
        C.cInput(TE, "TrailFlipbookFramerate", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, "TE")

        local function ste()
            return ctx.selectedTrailEmitters
        end
        for _, k in ipairs({
            "Brightness",
            "LightEmission",
            "LightInfluence",
            "TextureLength",
            "MinLength",
            "MaxLength",
            "Timescale"
        }) do
            C.cGraphDots(TE, k, ste, readProp, writeProp)
            C.cGraphInline(TE, k, ste, writeProp, "TE_")
        end

        -- Static properties are on the LIVE RenderTemplate, with no config copy; the
        -- panel reads them there.
        local function _eachTERT(callback)
            for _, te in ipairs(ctx.selectedTrailEmitters) do
                local rt = te:FindFirstChild("RenderTemplate")
                if rt and rt:IsA("Trail") then
                    callback(rt)
                end
            end
        end
        if TE.Texture and TE.Texture.input then
            Connections["TE_TexF"] = TE.Texture.input.Focused:Connect(function() end)
            Connections["TE_Tex"] = TE.Texture.input.FocusLost:Connect(function()
                local txt = TE.Texture.input.Text
                if txt == "~" then
                    return
                end
                local texVal = ""
                if txt ~= "" and txt ~= "-" then
                    local id = txt:match("%d+")
                    if not id then
                        C.flashInvalid(TE.Texture.input)
                        return
                    end
                    texVal = "rbxassetid://" .. id
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit TE Texture")
                _eachTERT(function(rt)
                    pcall(function()
                        rt.Texture = texVal
                    end)
                end)
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit TE Texture")
            end)
        end
        if TE.TextureMode and TE.TextureMode.setOnChanged then
            TE.TextureMode.setOnChanged(function()
                task.defer(function()
                    local text = TE.TextureMode.dropdown and TE.TextureMode.dropdown.Text
                    if not text or text == "" or text == "~" then
                        return
                    end
                    local mode = Enum.TextureMode[text]
                    if not mode then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit TE TextureMode")
                    _eachTERT(function(rt)
                        pcall(function()
                            rt.TextureMode = mode
                        end)
                    end)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Edit TE TextureMode")
                end)
            end)
        end
        if TE.FaceCamera and TE.FaceCamera.toggle then
            Connections["TE_FC"] = TE.FaceCamera.toggle.Activated:Connect(function()
                task.defer(function()
                    local val = TE.FaceCamera.toggle:GetAttribute("IsOn")
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle TE FaceCamera")
                    _eachTERT(function(rt)
                        pcall(function()
                            rt.FaceCamera = val
                        end)
                    end)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Toggle TE FaceCamera")
                end)
            end)
        end
        wireConfigButtons(TE, function()
            return ctx.selectedTrailEmitters
        end)
    end

    local TR = UI.Trail
    if TR then
        if TR.Duration and TR.Duration.input then -- text: "5,2" is a range
            local trailDurSnap = nil
            Connections["Trail_DurF"] = TR.Duration.input.Focused:Connect(function()
                trailDurSnap = { table.unpack(ctx.selectedTrails) }
            end)
            Connections["Trail_Dur"] = TR.Duration.input.FocusLost:Connect(function()
                local t = TR.Duration.input.Text
                if t == "-" or t == "" then
                    trailDurSnap = nil
                    return
                end
                local trimmed = t:match("^%s*(.-)%s*$")
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit Duration")
                for _, trail in ipairs(trailDurSnap or ctx.selectedTrails) do
                    writeProp(trail, "Duration", trimmed)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit Duration")
                if UI.DurationBox then
                    UI.DurationBox.Text = trimmed
                end
                trailDurSnap = nil
            end)
        end
        C.cInput(TR, "Lifetime", tonumber, "Trail")
        C.cInput(TR, "Brightness", tonumber, "Trail")
        C.cInput(TR, "LightEmission", tonumber, "Trail")
        C.cInput(TR, "LightInfluence", tonumber, "Trail")
        C.cInput(TR, "MinLength", tonumber, "Trail")
        C.cInput(TR, "MaxLength", tonumber, "Trail")
        C.cInput(TR, "TextureLength", tonumber, "Trail")
        C.cToggle(TR, "Enabled", "Trail")
        C.cToggle(TR, "FaceCamera", "Trail")
        C.cDropdown(TR, "TextureMode", Enum.TextureMode, "Trail")
        wireItemAttrToggle(TR, "PreloadTexture", function()
            return ctx.selectedTrails
        end, "Trail")

        local function str()
            return ctx.selectedTrails
        end
        for _, k in ipairs({ "Transparency", "WidthScale" }) do
            C.cGraphDots(TR, k, str, readProp, writeProp)
            C.cGraphInline(TR, k, str, writeProp, "TR_")
        end
        C.cColorDots(TR, "Color", str, readProp, writeProp)
        C.cColorInline(TR, "Color", str, writeProp, "TR_")
        C.cColorSwatch(TR, "Color", str, readProp, writeProp)

        if TR.Texture and TR.Texture.input then
            local trailTexSaved = TR.Texture.input.Text
            local trailTexSnap = nil
            Connections["Trail_TexF"] = TR.Texture.input.Focused:Connect(function()
                trailTexSaved = TR.Texture.input.Text
                trailTexSnap = { table.unpack(ctx.selectedTrails) }
            end)
            Connections["Trail_Tex"] = TR.Texture.input.FocusLost:Connect(function()
                local txt = TR.Texture.input.Text
                if txt == "~" then
                    trailTexSnap = nil
                    return
                end
                local texVal = ""
                if txt ~= "" and txt ~= "-" then
                    local id = txt:match("%d+")
                    if not id then
                        TR.Texture.input.Text = trailTexSaved
                        C.flashInvalid(TR.Texture.input)
                        trailTexSnap = nil
                        return
                    end
                    texVal = "rbxassetid://" .. id
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit Trail Texture")
                for _, trail in ipairs(trailTexSnap or ctx.selectedTrails) do
                    pcall(function()
                        trail.Texture = texVal
                    end)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit Trail Texture")
                trailTexSnap = nil
            end)
        end
        wireConfigButtons(TR, function()
            return ctx.selectedTrails
        end)
    end

    -- BeamNative: a plain Beam (directAccess)
    local BN = UI.BeamNative
    if BN then
        C.cInput(BN, "Brightness", tonumber, "BN")
        C.cInput(BN, "Width0", tonumber, "BN")
        C.cInput(BN, "Width1", tonumber, "BN")
        C.cInput(BN, "CurveSize0", tonumber, "BN")
        C.cInput(BN, "CurveSize1", tonumber, "BN")
        C.cInput(BN, "LightEmission", tonumber, "BN")
        C.cInput(BN, "LightInfluence", tonumber, "BN")
        C.cInput(BN, "Segments", tonumber, "BN")
        C.cInput(BN, "TextureLength", tonumber, "BN")
        C.cInput(BN, "TextureSpeed", tonumber, "BN")
        C.cInput(BN, "ZOffset", tonumber, "BN")
        C.cToggle(BN, "Enabled", "BN")
        C.cToggle(BN, "FaceCamera", "BN")
        C.cDropdown(BN, "TextureMode", Enum.TextureMode, "BN")
        wireItemAttrToggle(BN, "PreloadTexture", function()
            return ctx.selectedBeamNatives
        end, "BN")

        local function sbn()
            return ctx.selectedBeamNatives
        end
        C.cGraphDots(BN, "Transparency", sbn, readProp, writeProp)
        C.cGraphInline(BN, "Transparency", sbn, writeProp, "BN_")
        C.cColorDots(BN, "Color", sbn, readProp, writeProp)
        C.cColorInline(BN, "Color", sbn, writeProp, "BN_")
        C.cColorSwatch(BN, "Color", sbn, readProp, writeProp)

        if BN.Texture and BN.Texture.input then
            local bnTexSaved = BN.Texture.input.Text
            local bnTexSnap = nil
            Connections["BN_TexF"] = BN.Texture.input.Focused:Connect(function()
                bnTexSaved = BN.Texture.input.Text
                bnTexSnap = { table.unpack(ctx.selectedBeamNatives) }
            end)
            Connections["BN_Tex"] = BN.Texture.input.FocusLost:Connect(function()
                local txt = BN.Texture.input.Text
                if txt == "~" then
                    bnTexSnap = nil
                    return
                end
                local texVal = ""
                if txt ~= "" and txt ~= "-" then
                    local id = txt:match("%d+")
                    if not id then
                        BN.Texture.input.Text = bnTexSaved
                        C.flashInvalid(BN.Texture.input)
                        bnTexSnap = nil
                        return
                    end
                    texVal = "rbxassetid://" .. id
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit BeamNative Texture")
                for _, beam in ipairs(bnTexSnap or ctx.selectedBeamNatives) do
                    pcall(function()
                        beam.Texture = texVal
                    end)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit BeamNative Texture")
                bnTexSnap = nil
            end)
        end
        wireConfigButtons(BN, function()
            return ctx.selectedBeamNatives
        end)
    end

    local AT = UI.Attachment
    if AT then
        C.cInput(AT, "Rate", tonumber, "Attach")
        C.cInput(AT, "Drag", tonumber, "Attach")
        C.cInput(AT, "Keyframes", tonumber, "Attach", "TotalKeyFrames")
        C.cInput(AT, "Linger", tonumber, "Attach", "PartLife")
        C.cInput(AT, "Lifetime", safeRange, "Attach")
        C.cInput(AT, "RotationEvenCycle", safeRange, "Attach")
        C.cInput(AT, "PositionEvenCycle", safeRange, "Attach")
        C.cInput(AT, "SpreadAngle", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return Vector2.new(v[1], v[2])
        end, "Attach")
        C.cInput(AT, "Acceleration", function(t)
            local v = parseCSV(t, 3)
            if not v then
                return nil
            end
            return Vector3.new(v[1], v[2], v[3])
        end, "Attach")
        C.cToggle(AT, "InvertMotion", "Attach")
        C.cToggle(AT, "Enabled", "Attach")
        C.cToggle(AT, "Pool", "Attach")
        wireDirMode(AT, function()
            return ctx.selectedAttachments
        end, "Attach")
        wireOrientation(AT, function()
            return ctx.selectedAttachments
        end, "Attach")
        C.cInput(AT, "ZOffset", tonumber, "Attach")
        C.cDropdown(AT, "Direction", Enum.NormalId, "Attach", "EmissionDirection")
        wireEmissionMode(AT, function()
            return ctx.selectedAttachments
        end, "Attach")

        wireRotMode(AT, function()
            return ctx.selectedAttachments
        end, "Attach")
        wireRotOrder(AT, function()
            return ctx.selectedAttachments
        end, "Attach")

        local function sa()
            return ctx.selectedAttachments
        end
        for _, k in ipairs({ "Speed", "Timescale", "Turbulence" }) do
            C.cGraphDots(AT, k, sa, readProp, writeProp)
            C.cGraphInline(AT, k, sa, writeProp, "AT_")
        end
        C.cInput(AT, "TurbulenceFrequency", tonumber, "Attach")

        wireAxisGraphSelect(AT, "RotSpeed", sa, "Attach")
        wireAxisGraphSelect(AT, "PosOffset", sa, "Attach")
        wireAxisInput(AT, "Rot", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sa, sel.writeForAttachments, "AI_A_")
        wireAxisInput(AT, "Pos", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sa, sel.writeForAttachments, "AI_A_POS_")
        wireAxisEvenToggles(AT, "Rot", sa, "Attach")
        wireAxisEvenToggles(AT, "Pos", sa, "Attach")
        wirePosMode(AT, function()
            return ctx.selectedAttachments
        end, "Attach")
        wireDisplacementMode(AT, function()
            return ctx.selectedAttachments
        end, "Attach")
        wireLinkMode(AT, function()
            return ctx.selectedAttachments
        end)
        wireLinkAxes(AT, function()
            return ctx.selectedAttachments
        end, "Attach_")
        wireConfigButtons(AT, function()
            return ctx.selectedAttachments
        end)
    end

    local MO = UI.Model
    if MO then
        C.cInput(MO, "Rate", tonumber, "Model")
        C.cInput(MO, "Drag", tonumber, "Model")
        C.cInput(MO, "Keyframes", tonumber, "Model", "TotalKeyFrames")
        C.cInput(MO, "Linger", tonumber, "Model", "PartLife")
        C.cInput(MO, "Lifetime", safeRange, "Model")
        C.cInput(MO, "RotationEvenCycle", safeRange, "Model")
        C.cInput(MO, "PositionEvenCycle", safeRange, "Model")
        C.cInput(MO, "SpreadAngle", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return Vector2.new(v[1], v[2])
        end, "Model")
        C.cInput(MO, "Acceleration", function(t)
            local v = parseCSV(t, 3)
            if not v then
                return nil
            end
            return Vector3.new(v[1], v[2], v[3])
        end, "Model")
        C.cToggle(MO, "InvertMotion", "Model")
        C.cToggle(MO, "Enabled", "Model")
        C.cToggle(MO, "Pool", "Model")
        C.cToggle(MO, "ScaleTextureLength", "Model")
        C.cToggle(MO, "ScaleMotion", "Model")
        C.cToggle(MO, "ScaleRotation", "Model")
        wireDirMode(MO, function()
            return ctx.selectedModels
        end, "Model")
        wireOrientation(MO, function()
            return ctx.selectedModels
        end, "Model")
        C.cInput(MO, "ZOffset", tonumber, "Model")
        C.cDropdown(MO, "Direction", Enum.NormalId, "Model", "EmissionDirection")
        wireEmissionMode(MO, function()
            return ctx.selectedModels
        end, "Model")
        wireItemAttrToggle(MO, "PreloadTexture", function()
            return ctx.selectedModels
        end, "Model")
        wireLinkMode(MO, function()
            return ctx.selectedModels
        end)
        wireLinkAxes(MO, function()
            return ctx.selectedModels
        end, "Model_")
        wireConfigButtons(MO, function()
            return ctx.selectedModels
        end)
        wireRotMode(MO, function()
            return ctx.selectedModels
        end, "Model")
        wireRotOrder(MO, function()
            return ctx.selectedModels
        end, "Model")
        local function sm()
            return ctx.selectedModels
        end
        for _, k in ipairs({ "Speed", "Scale", "Timescale", "Turbulence" }) do
            C.cGraphDots(MO, k, sm, readProp, writeProp)
            C.cGraphInline(MO, k, sm, writeProp, "MO_")
        end
        C.cInput(MO, "TurbulenceFrequency", tonumber, "Model")
        wireAxisGraphSelect(MO, "RotSpeed", sm, "Model")
        wireAxisGraphSelect(MO, "PosOffset", sm, "Model")
        wireAxisInput(MO, "Rot", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sm, sel.writeForModels, "AI_M_")
        wireAxisInput(MO, "Pos", function(t)
            local v = parseCSV(t, 2)
            if not v then
                return nil
            end
            return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
        end, sm, sel.writeForModels, "AI_M_POS_")
        wireAxisEvenToggles(MO, "Rot", sm, "Model")
        wireAxisEvenToggles(MO, "Pos", sm, "Model")
        wirePosMode(MO, function()
            return ctx.selectedModels
        end, "Model")
        wireDisplacementMode(MO, function()
            return ctx.selectedModels
        end, "Model")
    end
end
