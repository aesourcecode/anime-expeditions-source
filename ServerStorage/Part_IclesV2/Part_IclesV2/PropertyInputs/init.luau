--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputs: wires every type's Properties rows. (ctx, connectors); the per-type
-- wiring is in the sub-modules, which take the helpers below through wiringDeps.
local HttpService = game:GetService("HttpService")
local UI_CONSTANTS = require(script.Parent.Modules.UIBuilder.Constants)
local PropertyCatalog = require(script.Parent.Modules.PropertyCatalog)
local THEME = UI_CONSTANTS.T
local AxisGraphPreview = require(script.AxisGraphPreview)
return function(ctx, C)
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util
    local sel = ctx.sel
    local UI = ctx.UI

    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local writeProp = function(item, propName, value)
        util.writeProp(TypeRegistry, item, propName, value)
    end
    local parseCSV = util.parseCSV
    local safeRange = util.safeRange
    local populateGraphInput = util.populateGraphInput
    local isShiftHeld = C.isShiftHeld

    -- An axis graph row: the graph of the selected axis pill (Part and Attachment).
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
        -- Selection changes and undo repaint the input through this.
        ref.refresh = refreshAxisInput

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
                if #selAxes == 0 then
                    return
                end
                local items = getItems()
                if #items == 0 then
                    return
                end
                local primary = ref.getPrimary and ref.getPrimary() or selAxes[1]
                local firstGraph = readProp(items[1], primary)
                if not firstGraph or typeof(firstGraph) ~= "NumberSequence" then
                    return
                end
                local snapshot = { table.unpack(items) }
                local selSnap = { table.unpack(selAxes) }
                local axisNames = {}
                for _, k in ipairs(selSnap) do
                    table.insert(axisNames, k:sub(#baseKey + 1))
                end
                -- Each axis keeps its own "_BezierHandles"; the editor opens on the first
                -- one's.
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
            local savedText = ref.input.Text
            local pfx = "AGS_Focus_" .. writeFor .. "_"
            local pfx2 = "AGS_" .. writeFor .. "_"
            Connections[pfx .. baseKey] = ref.input.Focused:Connect(function()
                savedText = ref.input.Text
                if ref.input.Text == "<NumberSequence>" or ref.input.Text == "~" then
                    ref.input.Text = ""
                end
            end)
            Connections[pfx2 .. baseKey] = ref.input.FocusLost:Connect(function()
                local txt = ref.input.Text
                if txt == "" or txt == "<NumberSequence>" or txt == "~" then
                    ref.input.Text = savedText
                    C.flashInvalid(ref.input)
                    return
                end
                local newSeq
                local parts = {}
                for v in txt:gmatch("[^,]+") do
                    local nn = tonumber(v:match("^%s*(.-)%s*$"))
                    if nn then
                        parts[#parts + 1] = nn
                    end
                end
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
                local selAxes = ref.getSelected()
                if #selAxes == 0 then
                    ref.input.Text = savedText
                    C.flashInvalid(ref.input)
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Inline " .. baseKey)
                for _, axisKey in ipairs(selAxes) do
                    for _, item in ipairs(getItems()) do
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
                ChangeHistoryService:SetWaypoint("Part-Icles: Inline " .. baseKey)
                populateGraphInput(ref, newSeq)
                if ctx._refreshSnapshots then
                    task.defer(ctx._refreshSnapshots)
                end
            end)
        end
    end

    -- An axis input (Rotation, Position). ref.refresh is shared by the fills and the axis
    -- pills, so a selection change or undo repaints the text too.
    local function wireAxisInput(typeRef, baseKey, parser, getItems, writeForFn, connPrefix)
        local ref = typeRef[baseKey]
        if not ref or not ref.input then
            return
        end
        local function refresh()
            local selAxes = ref.getSelected()
            if #selAxes == 0 then
                ref.input.Text = ""
                return
            end
            local items = getItems()
            if #items == 0 then
                ref.input.Text = ""
                return
            end
            local first = readProp(items[1], selAxes[1])
            local firstStr = tostring(first)
            for _, axisKey in ipairs(selAxes) do
                for _, item in ipairs(items) do
                    if tostring(readProp(item, axisKey)) ~= firstStr then
                        ref.input.Text = "~"
                        return
                    end
                end
            end
            if first == nil then
                ref.input.Text = ""
                return
            end
            if typeof(first) == "NumberRange" then
                ref.input.Text = string.format("%.4g, %.4g", first.Min, first.Max)
            elseif typeof(first) == "number" then
                ref.input.Text = string.format("%.4g", first)
            else
                ref.input.Text = tostring(first)
            end
        end
        ref.setOnSelectionChanged(refresh)
        ref.refresh = refresh
        -- A failed parse restores the text and flashes.
        local savedText = ref.input.Text
        Connections[connPrefix .. "F_" .. baseKey] = ref.input.Focused:Connect(function()
            savedText = ref.input.Text
        end)
        Connections[connPrefix .. baseKey] = ref.input.FocusLost:Connect(function()
            local selAxes = ref.getSelected()
            if #selAxes == 0 then
                return
            end
            local txt = ref.input.Text
            if txt == "" or txt == "~" then
                return
            end
            local val = parser(txt)
            if val == nil then
                ref.input.Text = savedText
                C.flashInvalid(ref.input)
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. baseKey)
            for _, axisKey in ipairs(selAxes) do
                writeForFn(axisKey, val)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. baseKey)
        end)
    end

    -- The EvenDistribution dots of an axis row (ref.evenButtons, from WidgetAxis): a
    -- click flips RotXEven, PosYEven ... on every selected item, one undo step each.
    local function wireAxisEvenToggles(typeRef, baseKey, getItems, connPrefix)
        local ref = typeRef and typeRef[baseKey]
        if not ref or not ref.evenButtons then
            return
        end
        for axis, dot in pairs(ref.evenButtons) do
            local attrName = dot:GetAttribute("_evenAttr")
            if not attrName then
                continue
            end
            Connections[connPrefix .. "Even_" .. baseKey .. "_" .. axis] = dot.Activated:Connect(function()
                local items = getItems()
                if #items == 0 then
                    return
                end
                local newOn = not (dot:GetAttribute("_even") == true)
                dot:SetAttribute("_even", newOn)
                dot.BackgroundColor3 = newOn and THEME.BrightGold or THEME.DarkGold
                dot.BackgroundTransparency = newOn and 0 or 0.4
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. attrName)
                for _, item in ipairs(items) do
                    writeProp(item, attrName, newOn)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. attrName)
            end)
        end
    end

    local wireConfigButtons = C.wireConfigButtons

    -- LinkMode and LinkSource are item attributes, not config properties.
    local function wireLinkMode(typeRef, getItems)
        local ref = typeRef and typeRef.LinkMode
        if ref and ref.setOnChanged then
            ref.setOnChanged(function()
                task.defer(function()
                    local text = ref.dropdown and ref.dropdown.Text
                    if not text then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set LinkMode")
                    for _, v in ipairs(getItems()) do
                        v:SetAttribute("LinkMode", text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set LinkMode")
                end)
            end)
        end
        local srcRef = typeRef and typeRef.LinkSource
        if srcRef and srcRef.setOnChanged then
            srcRef.setOnChanged(function()
                task.defer(function()
                    local text = srcRef.dropdown and srcRef.dropdown.Text
                    if not text then
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set LinkSource")
                    for _, v in ipairs(getItems()) do
                        v:SetAttribute("LinkSource", text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set LinkSource")
                end)
            end)
        end
    end

    -- The per-axis link pills (LinkPosX ... on the item; absent is on).
    local function wireLinkAxes(typeRef, getItems, connPrefix)
        local ref = typeRef and typeRef.LinkAxes
        if not ref or not ref.buttons then
            return
        end
        for attrName, btn in pairs(ref.buttons) do
            Connections[connPrefix .. "LinkAxis_" .. attrName] = btn.Activated:Connect(function()
                local items = getItems()
                if #items == 0 then
                    return
                end
                local newOn = not (btn:GetAttribute("_selected") == true)
                ref.setState(attrName, newOn)
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. attrName)
                for _, item in ipairs(items) do
                    item:SetAttribute(attrName, newOn)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. attrName)
            end)
        end
    end

    -- The items at the click, so the deferred write never reads a later selection.
    local function wireRotMode(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.RotMode
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set RotMode")
                for _, item in ipairs(items) do
                    writeProp(item, "RotMode", t)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set RotMode")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_RotMode_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    -- The order the per-frame rotations compose in: "Global" is Y*X*Z; the six "LocalABC"
    -- apply each axis in the frame the previous rotation left.
    local function wireRotOrder(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.RotOrder
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set RotOrder")
                for _, item in ipairs(items) do
                    writeProp(item, "RotOrder", t)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set RotOrder")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_RotOrder_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    local function wirePosMode(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.PosMode
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set PosMode")
                for _, item in ipairs(items) do
                    writeProp(item, "PosMode", t)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set PosMode")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_PosMode_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    -- DisplacementMode governs the PosOffset graphs over a lifetime.
    local function wireDisplacementMode(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.DisplacementMode
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set DisplacementMode")
                for _, item in ipairs(items) do
                    writeProp(item, "DisplacementMode", t)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set DisplacementMode")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_DisplacementMode_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    local function wireOrientation(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.Orientation
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Orientation")
                for _, item in ipairs(items) do
                    writeProp(item, "Orientation", t)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Orientation")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_Orientation_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    -- Also writes VelocityVectored, which the per-frame update (NeedsFullIteration)
    -- reads.
    local function wireDirMode(typeRef, getItems, connKey)
        local ref = typeRef and typeRef.DirMode
        if not ref then
            return
        end
        local function apply()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local t = ref.dropdown and ref.dropdown.Text
                if not t then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set DirMode")
                for _, item in ipairs(items) do
                    writeProp(item, "DirMode", t)
                    writeProp(item, "VelocityVectored", t == "Local")
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set DirMode")
            end)
        end
        if ref.setOnChanged then
            ref.setOnChanged(apply)
        elseif ref.dropdown then
            Connections["D_DirMode_" .. connKey] = ref.dropdown.Activated:Connect(apply)
        end
    end

    -- EmissionMode and AnimateLoop are item attributes, not config properties.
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
                        local oldMode = v:GetAttribute("EmissionMode")
                        if oldMode ~= text and ctx and ctx.Part then
                            pcall(function()
                                ctx.Part:Disable(v)
                            end)
                        end
                        v:SetAttribute("EmissionMode", text)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set EmissionMode")
                    local isAnim = (text == "Animate") -- Animate shows the Loop row and hides Enabled
                    if loopRef and loopRef.toggle then
                        loopRef.row.Visible = isAnim
                    end
                    if enabledRef and enabledRef.toggle then
                        enabledRef.row.Visible = not isAnim
                    end
                    -- Animate ignores EmitCount: the row hides when every selected item
                    -- is in Animate.
                    if UI and UI.EmitRow then
                        local hasAny, allAnimate = false, true
                        local typeBuckets = {
                            ctx.selectedParts,
                            ctx.selectedBeams,
                            ctx.selectedPointLights,
                            ctx.selectedHighlights,
                            ctx.selectedTrailEmitters,
                            ctx.selectedAttachments,
                            ctx.selectedModels,
                            ctx.selectedBlurs,
                            ctx.selectedBlooms,
                            ctx.selectedColorCorrections,
                            ctx.selectedAtmospheres,
                            ctx.selectedImageLabels
                        }
                        for _, bucket in ipairs(typeBuckets) do
                            for _, t in ipairs(bucket or {}) do
                                hasAny = true
                                if t:GetAttribute("EmissionMode") ~= "Animate" then
                                    allAnimate = false
                                    break
                                end
                            end
                            if not allAnimate then
                                break
                            end
                        end
                        UI.EmitRow.Visible = not (hasAny and allAnimate)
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
                        -- toolbar's Enable does.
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

    local function wireItemAttrToggle(typeRef, attrName, getItems, connKey) -- ref key == attribute name
        local ref = typeRef and typeRef[attrName]
        if not ref or not ref.toggle then
            return
        end
        Connections["T_" .. attrName .. "_" .. connKey] = ref.toggle.Activated:Connect(function()
            task.defer(function()
                local isOn = ref.toggle:GetAttribute("IsOn") or false
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. attrName)
                for _, v in ipairs(getItems()) do
                    v:SetAttribute(attrName, isOn)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. attrName)
            end)
        end)
    end

    local wiringDeps = {
        ctx = ctx,
        C = C,
        UI = UI,
        sel = sel,
        Connections = Connections,
        ChangeHistoryService = ChangeHistoryService,
        readProp = readProp,
        writeProp = writeProp,
        parseCSV = parseCSV,
        safeRange = safeRange,
        wireAxisGraphSelect = wireAxisGraphSelect,
        wireAxisInput = wireAxisInput,
        wireAxisEvenToggles = wireAxisEvenToggles,
        wireLinkMode = wireLinkMode,
        wireLinkAxes = wireLinkAxes,
        wireRotMode = wireRotMode,
        wireRotOrder = wireRotOrder,
        wirePosMode = wirePosMode,
        wireDisplacementMode = wireDisplacementMode,
        wireOrientation = wireOrientation,
        wireDirMode = wireDirMode,
        wireEmissionMode = wireEmissionMode,
        wireItemAttrToggle = wireItemAttrToggle,
        typeItemKeys = PropertyCatalog.TYPE_ITEM_KEYS,
        scatter = require(script.Parent.Modules.Scatter)
    }
    require(script.PropertyInputsTypeSections)(wiringDeps)
    require(script.PropertyInputsLightning)(wiringDeps)
    require(script.PropertyInputsCameraShake)(wiringDeps)
    require(script.PropertyInputsSound)(wiringDeps)
    require(script.PropertyInputsRocks)(wiringDeps)
    require(script.PropertyInputsRope)(wiringDeps)
    require(script.PropertyInputsDistortion)(wiringDeps)
    require(script.PropertyInputsContainer)(wiringDeps)
    require(script.PropertyInputsMatte)(wiringDeps)
    require(script.PropertyInputsForce)(wiringDeps)
    require(script.PropertyInputsReactor)(wiringDeps)
    require(script.PropertyInputsPE)(ctx, C)
    require(script.PropertyInputsScreen)(ctx, C)
    -- Last: the Type row of every section built above.
    require(script.PropertyInputsEmitType)(wiringDeps)
end
