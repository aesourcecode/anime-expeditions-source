--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsScreen: wires the screen types' sections (Blur, Bloom, CC, Atmosphere,
-- ImageLabel). (ctx, connectors)
local HttpService = game:GetService("HttpService")
local ImageSheetSize = require(script.Parent.Parent.ImageSheetSize)
local AxisGraphPreview = require(script.Parent.AxisGraphPreview)

return function(ctx, C)
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util
    local UI = ctx.UI

    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local writeProp = function(item, propName, value)
        util.writeProp(TypeRegistry, item, propName, value)
    end
    local safeRange = util.safeRange
    local populateGraphInput = util.populateGraphInput
    local isShiftHeld = C.isShiftHeld

    -- An axis graph row; graphs are stored at baseKey .. axis (SizeScaleX ...).
    local function wireAxisGraphSelect(typeRef, baseKey, getItems, writeFor)
        local ref = typeRef[baseKey]
        if not ref then
            return
        end
        local function refreshAxisInput()
            if not ref.input then
                return
            end
            local selAxes = ref.getSelected()
            local items = getItems()
            if #selAxes == 0 or #items == 0 then
                ref.input.Text = ""
                return
            end
            local primary = ref.getPrimary and ref.getPrimary()
            if primary then
                local seq = readProp(items[1], primary)
                if seq and typeof(seq) == "NumberSequence" then
                    local firstStr = tostring(seq)
                    for _, axisKey in ipairs(selAxes) do
                        for _, item in ipairs(items) do
                            if tostring(readProp(item, axisKey)) ~= firstStr then
                                ref.input.Text = "~"
                                return
                            end
                        end
                    end
                    populateGraphInput(ref, seq)
                else
                    ref.input.Text = ""
                end
            else
                ref.input.Text = ""
            end
        end
        if ref.setOnSelectionChanged then
            ref.setOnSelectionChanged(refreshAxisInput)
        end
        if ref.dotsBtn then
            ref.dotsBtn.Activated:Connect(function()
                if isShiftHeld() and ctx._showDotsMenu then
                    local primary = ref.getPrimary and ref.getPrimary()
                    if primary then
                        ctx._showDotsMenu(ref.dotsBtn, typeRef, primary, getItems, readProp, writeProp)
                    end
                    return
                end
                if not ctx.graphEditor then
                    return
                end
                local selAxes = ref.getSelected()
                local items = getItems()
                if #selAxes == 0 or #items == 0 then
                    return
                end
                local primary = ref.getPrimary and ref.getPrimary() or selAxes[1]
                local firstGraph = readProp(items[1], primary)
                if not firstGraph or typeof(firstGraph) ~= "NumberSequence" then
                    return
                end
                local snapshot, selSnap = { table.unpack(items) }, { table.unpack(selAxes) }
                local axisNames = {}
                for _, k in ipairs(selSnap) do
                    table.insert(axisNames, k:sub(#baseKey + 1))
                end
                -- The editor opens on the first axis's handles; Apply writes new handles
                -- to every selected axis.
                local primaryCfg = TypeRegistry.getConfig(snapshot[1])
                local bezJSON = primaryCfg and primaryCfg:GetAttribute(primary .. "_BezierHandles") or nil
                ctx.graphEditor:Open(
                    firstGraph,
                    baseKey .. " (" .. table.concat(axisNames, "+") .. ")",
                    function(newSeq, bezData)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. baseKey)
                        local encoded = bezData and HttpService:JSONEncode(bezData) or nil
                        for _, axisKey in ipairs(selSnap) do
                            for _, item in ipairs(snapshot) do
                                writeProp(item, axisKey, newSeq)
                                local cfg = TypeRegistry.getConfig(item)
                                if cfg then
                                    cfg:SetAttribute(axisKey .. "_BezierHandles", encoded)
                                end
                            end
                        end
                        ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. baseKey)
                        refreshAxisInput()
                        if ctx._refreshSnapshots then
                            task.defer(ctx._refreshSnapshots)
                        end
                    end,
                    AxisGraphPreview(snapshot, selSnap, firstGraph, readProp, writeProp),
                    bezJSON
                )
            end)
        end
        if ref.input then
            -- As a mesh's graph input: "n" (a flat graph) or "lo, hi" (an envelope), the
            -- cGraphInline parser; invalid text flashes and restores.
            local savedText = ref.input.Text
            local pfxF = "AGS_Focus_" .. writeFor .. "_"
            local pfx = "AGS_" .. writeFor .. "_"
            Connections[pfxF .. baseKey] = ref.input.Focused:Connect(function()
                savedText = ref.input.Text
                if ref.input.Text == "<NumberSequence>" or ref.input.Text == "~" then
                    ref.input.Text = ""
                end
            end)
            Connections[pfx .. baseKey] = ref.input.FocusLost:Connect(function()
                local selAxes = ref.getSelected()
                local items = getItems()
                if #selAxes == 0 or #items == 0 then
                    ref.input.Text = savedText
                    return
                end
                local txt = ref.input.Text
                if txt == "" or txt == "<NumberSequence>" or txt == "~" then
                    ref.input.Text = savedText
                    C.flashInvalid(ref.input)
                    return
                end
                local parts = {}
                for v in txt:gmatch("[^,]+") do
                    local nn = tonumber(v:match("^%s*(.-)%s*$"))
                    if nn then
                        parts[#parts + 1] = nn
                    end
                end
                local newSeq
                if #parts == 2 then
                    local lo, hi = math.min(parts[1], parts[2]), math.max(parts[1], parts[2])
                    if lo == hi then
                        newSeq = NumberSequence.new(lo)
                    else
                        local mid = (lo + hi) / 2
                        local env = (hi - lo) / 2
                        newSeq = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, mid, env),
                            NumberSequenceKeypoint.new(1, mid, env)
                        })
                    end
                elseif #parts == 1 then
                    newSeq = NumberSequence.new(parts[1])
                else
                    ref.input.Text = savedText
                    C.flashInvalid(ref.input)
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. baseKey)
                for _, axisKey in ipairs(selAxes) do
                    for _, item in ipairs(items) do
                        writeProp(item, axisKey, newSeq)
                        -- The old handles no longer match the new keypoints.
                        local cfg = TypeRegistry.getConfig(item)
                        if cfg then
                            pcall(function()
                                cfg:SetAttribute(axisKey .. "_BezierHandles", nil)
                            end)
                        end
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. baseKey)
                refreshAxisInput()
            end)
        end
    end

    -- Kept alike by hand with wireEmissionMode in PropertyInputs/init.
    local function wireEmissionMode(typeRef, getItems, connKey)
        local modeRef = typeRef and typeRef.EmissionMode
        local loopRef = typeRef and typeRef.AnimateLoop
        local enabledRef = typeRef and typeRef.Enabled
        if modeRef and modeRef.setOnChanged then
            modeRef.setOnChanged(function()
                task.defer(function()
                    local text = modeRef.dropdown and modeRef.dropdown.Text
                    if not text then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set EmissionMode")
                    for _, v in ipairs(getItems()) do
                        v:SetAttribute("EmissionMode", text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set EmissionMode")
                    local isAnim = (text == "Animate")
                    if loopRef and loopRef.toggle then
                        loopRef.row.Visible = isAnim
                    end
                    if enabledRef and enabledRef.toggle then
                        enabledRef.row.Visible = not isAnim
                    end
                end)
            end)
        end
        if loopRef and loopRef.toggle then
            Connections["T_AnimLoop_" .. connKey] = loopRef.toggle.Activated:Connect(function()
                task.defer(function()
                    local isOn = loopRef.toggle:GetAttribute("IsOn")
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle AnimateLoop")
                    for _, v in ipairs(getItems()) do
                        v:SetAttribute("AnimateLoop", isOn or false)
                        -- Turning it on starts an idle item's Animate cycle, as the
                        -- toolbar does.
                        if isOn and ctx and ctx.Part and ctx.Part.ActiveAnimates and not ctx.Part.ActiveAnimates[v] then
                            pcall(function()
                                ctx.Part:EmitAnimate(v)
                            end)
                        end
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Toggle AnimateLoop")
                end)
            end)
        end
    end

    local BL = UI.Blur
    if BL then
        C.cInput(BL, "Rate", tonumber, "Blur")
        C.cInput(BL, "Keyframes", tonumber, "Blur", "TotalKeyFrames")
        C.cInput(BL, "Lifetime", safeRange, "Blur")
        C.cInput(BL, "Linger", tonumber, "Blur", "PartLife")
        C.cToggle(BL, "Enabled", "Blur")
        wireEmissionMode(BL, function()
            return ctx.selectedBlurs
        end, "Blur")
        local function sbl()
            return ctx.selectedBlurs
        end
        for _, k in ipairs({ "Size", "Timescale" }) do
            C.cGraphDots(BL, k, sbl, readProp, writeProp)
            C.cGraphInline(BL, k, sbl, writeProp, "Blur_")
        end
        C.wireConfigButtons(BL, sbl)
    end

    local BM = UI.Bloom
    if BM then
        C.cInput(BM, "Rate", tonumber, "Bloom")
        C.cInput(BM, "Keyframes", tonumber, "Bloom", "TotalKeyFrames")
        C.cInput(BM, "Lifetime", safeRange, "Bloom")
        C.cInput(BM, "Linger", tonumber, "Bloom", "PartLife")
        C.cToggle(BM, "Enabled", "Bloom")
        wireEmissionMode(BM, function()
            return ctx.selectedBlooms
        end, "Bloom")
        local function sbm()
            return ctx.selectedBlooms
        end
        for _, k in ipairs({ "Intensity", "Size", "Threshold", "Timescale" }) do
            C.cGraphDots(BM, k, sbm, readProp, writeProp)
            C.cGraphInline(BM, k, sbm, writeProp, "Bloom_")
        end
        C.wireConfigButtons(BM, sbm)
    end

    local CC = UI.ColorCorrection
    if CC then
        C.cInput(CC, "Rate", tonumber, "CC")
        C.cInput(CC, "Keyframes", tonumber, "CC", "TotalKeyFrames")
        C.cInput(CC, "Lifetime", safeRange, "CC")
        C.cInput(CC, "Linger", tonumber, "CC", "PartLife")
        C.cToggle(CC, "Enabled", "CC")
        wireEmissionMode(CC, function()
            return ctx.selectedColorCorrections
        end, "CC")
        local function scc()
            return ctx.selectedColorCorrections
        end
        for _, k in ipairs({ "Brightness", "Contrast", "Saturation", "Timescale" }) do
            C.cGraphDots(CC, k, scc, readProp, writeProp)
            C.cGraphInline(CC, k, scc, writeProp, "CC_")
        end
        C.cColorDots(CC, "TintColor", scc, readProp, writeProp)
        C.cColorInline(CC, "TintColor", scc, writeProp, "CC_")
        C.cColorSwatch(CC, "TintColor", scc, readProp, writeProp)
        C.wireConfigButtons(CC, scc)
    end

    local AM = UI.Atmosphere
    if AM then
        C.cInput(AM, "Rate", tonumber, "Atm")
        C.cInput(AM, "Keyframes", tonumber, "Atm", "TotalKeyFrames")
        C.cInput(AM, "Lifetime", safeRange, "Atm")
        C.cInput(AM, "Linger", tonumber, "Atm", "PartLife")
        C.cToggle(AM, "Enabled", "Atm")
        wireEmissionMode(AM, function()
            return ctx.selectedAtmospheres
        end, "Atm")
        local function sam()
            return ctx.selectedAtmospheres
        end
        for _, k in ipairs({ "Density", "Offset", "Glare", "Haze", "Timescale" }) do
            C.cGraphDots(AM, k, sam, readProp, writeProp)
            C.cGraphInline(AM, k, sam, writeProp, "Atm_")
        end
        for _, k in ipairs({ "Color", "Decay" }) do
            C.cColorDots(AM, k, sam, readProp, writeProp)
            C.cColorInline(AM, k, sam, writeProp, "Atm_")
            C.cColorSwatch(AM, k, sam, readProp, writeProp)
        end
        C.wireConfigButtons(AM, sam)
    end

    local parseCSV = util.parseCSV
    -- nil on text with no numbers, so cInput flashes and restores instead of writing
    -- zeros.
    local function parseUDim2(t)
        local v = parseCSV(t, 4)
        if not v then
            return nil
        end
        return UDim2.new(v[1] or 0, v[2] or 0, v[3] or 0, v[4] or 0)
    end
    local function parseVec2(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return Vector2.new(v[1] or 0, v[2] or 0)
    end
    local IL = UI.ImageLabel
    if IL then
        C.cInput(IL, "Rate", tonumber, "Img")
        C.cInput(IL, "Keyframes", tonumber, "Img", "TotalKeyFrames")
        C.cInput(IL, "Lifetime", safeRange, "Img")
        C.cInput(IL, "Linger", tonumber, "Img", "PartLife")
        C.cToggle(IL, "Enabled", "Img")
        wireEmissionMode(IL, function()
            return ctx.selectedImageLabels
        end, "Img")
        C.cInput(IL, "Image", tostring, "Img")
        -- A new Image stamps each selected item's `_SheetSize`: emits read the attribute,
        -- so a game script never needs the plugin's HTTP request.
        if IL.Image and IL.Image.input then
            -- The items at focus; ImageSheetSize caches by asset id.
            local imageSnap = nil
            Connections["F_Image_Focus"] = IL.Image.input.Focused:Connect(function()
                imageSnap = { table.unpack(ctx.selectedImageLabels) }
            end)
            Connections["F_Image_Sheet"] = IL.Image.input.FocusLost:Connect(function()
                local text = IL.Image.input.Text
                for _, it in ipairs(imageSnap or ctx.selectedImageLabels) do
                    ImageSheetSize.fetchAndStamp(it, text)
                end
                imageSnap = nil
            end)
        end
        -- An item attribute; EnabledLoop pins the texture.
        if IL.PreloadTexture and IL.PreloadTexture.toggle then
            Connections["T_PreloadTexture_Img"] = IL.PreloadTexture.toggle.Activated:Connect(function()
                task.defer(function()
                    local isOn = IL.PreloadTexture.toggle:GetAttribute("IsOn") or false
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle PreloadTexture")
                    for _, v in ipairs(ctx.selectedImageLabels) do
                        v:SetAttribute("PreloadTexture", isOn)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Toggle PreloadTexture")
                end)
            end)
        end
        C.cDropdown(IL, "ScaleType", Enum.ScaleType, "Img")
        C.cDropdown(IL, "ResampleMode", Enum.ResamplerMode, "Img")
        C.cInput(IL, "Position", parseUDim2, "Img")
        C.cInput(IL, "ImgSize", parseUDim2, "Img", "Size")
        C.cInput(IL, "AnchorPoint", parseVec2, "Img")
        C.cInput(IL, "ZIndex", tonumber, "Img")
        C.cInput(IL, "EmissionAngle", tonumber, "Img")
        C.cInput(IL, "SpreadAngle", tonumber, "Img")
        C.cInput(IL, "Acceleration", parseVec2, "Img")
        C.cInput(IL, "Drag", tonumber, "Img")
        C.cToggle(IL, "InvertMotion", "Img")
        C.cInput(IL, "RotRange", safeRange, "Img")
        -- Grid is for a Spritesheet source only.
        local function setFlipbookRowsVisible(isSpritesheet)
            if IL.Grid and IL.Grid.input then
                IL.Grid.row.Visible = isSpritesheet
            end
        end
        -- RotMode and FlipbookSource are string dropdowns, not Enums.
        local function wireStringDropdown(refKey, propName, setVisibleHook)
            local mr = IL[refKey]
            if not mr or not mr.setOnChanged then
                return
            end
            mr.setOnChanged(function()
                task.defer(function()
                    local text = mr.dropdown and mr.dropdown.Text
                    if not text then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. propName)
                    for _, v in ipairs(ctx.selectedImageLabels) do
                        writeProp(v, propName, text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. propName)
                    if setVisibleHook then
                        setVisibleHook(text == "Spritesheet")
                    end
                end)
            end)
        end
        wireStringDropdown("FlipbookSource", "FlipbookSource", setFlipbookRowsVisible)
        wireStringDropdown("RotMode", "RotMode", nil)
        C.cDropdown(IL, "FlipbookMode", Enum.ParticleFlipbookMode, "Img")
        C.cToggle(IL, "FlipbookStartRandom", "Img")
        -- One "cols, rows" input writes GridCols and GridRows.
        if IL.Grid and IL.Grid.input then
            local gridSnap = nil
            Connections["P_Grid_Focus"] = IL.Grid.input.Focused:Connect(function()
                gridSnap = { table.unpack(ctx.selectedImageLabels) }
            end)
            Connections["P_Grid_Img"] = IL.Grid.input.FocusLost:Connect(function()
                local txt = IL.Grid.input.Text
                if txt == "" or txt == "-" or txt == "~" then
                    gridSnap = nil
                    return
                end
                local v = util.parseCSV(txt, 2)
                if not v then
                    gridSnap = nil
                    return
                end
                local cols, rows = math.max(1, math.floor(v[1] or 1)), math.max(1, math.floor(v[2] or 1))
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Grid")
                for _, it in ipairs(gridSnap or ctx.selectedImageLabels) do
                    writeProp(it, "GridCols", cols)
                    writeProp(it, "GridRows", rows)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Grid")
                IL.Grid.input.Text = cols .. ", " .. rows
                gridSnap = nil
            end)
        end
        C.cInput(IL, "FlipbookFramerate", safeRange, "Img")
        C.cToggle(IL, "FlipbookReverse", "Img")
        -- SizeScale is an axis graph row (SizeScaleX / Y).
        local function sil()
            return ctx.selectedImageLabels
        end
        for _, k in ipairs({ "ImageTransparency", "BackgroundTransparency", "Speed", "RotSpeed", "Timescale" }) do
            C.cGraphDots(IL, k, sil, readProp, writeProp)
            C.cGraphInline(IL, k, sil, writeProp, "Img_")
        end
        wireAxisGraphSelect(IL, "SizeScale", sil, "Img")
        for _, k in ipairs({ "ImageColor3", "BackgroundColor3" }) do
            C.cColorDots(IL, k, sil, readProp, writeProp)
            C.cColorInline(IL, k, sil, writeProp, "Img_")
            C.cColorSwatch(IL, k, sil, readProp, writeProp)
        end
        C.wireConfigButtons(IL, sil)
    end
end
