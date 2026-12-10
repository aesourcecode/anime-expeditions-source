--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Connectors: wires a Properties row's widget to the selected items' attributes.
    (ctx) -> Connectors
      cInput / cToggle / cDropdown(typeRef, uiKey, ..., writer): text box, toggle, dropdown
      cGraphDots / cGraphInline: a graph row's editor button and its typed sequence
      cColorDots / cColorInline / cColorSwatch: gradient and colour rows
      cConfigButton(ref, getItems, label): a row's gear, opening its ConfigPanel picker
      cToggleGroup(typeRef, key, writerType, label): a toggle that shows its child rows
      wireConfigButtons(typeRef, getItems): every gear in a section
      flashInvalid, isShiftHeld: from Utility
    An edit writes the items selected when it started, not those selected when it ends.
]]

local Log = require(script.Parent.Modules.Part.Log)

return function(ctx)
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UserInputService = ctx.UserInputService
    local util = ctx.util
    local TypeRegistry = ctx.TypeRegistry

    local HttpService = ctx.HttpService
    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local writeProp = function(item, propName, value)
        util.writeProp(TypeRegistry, item, propName, value)
    end
    local populateGraphInput = util.populateGraphInput
    local populateColorInput = util.populateColorInput
    local parseRGB = util.parseRGB
    local color3ToRGB = util.color3ToRGB

    local sel = ctx.sel -- the Selection module (writeFor<X>)

    -- QOL.handleHost unless the row names its own host (a decal layer's are on its
    -- decal); nil for an item without that place.
    local function handleHostFor(hostOf, item)
        if hostOf then
            return hostOf(item)
        end
        return ctx.QOL.handleHost(item)
    end

    -- The row's editorTitle (a decal layer's rows name their layer), else the property's
    -- key.
    local function titleOf(typeRef, key)
        return typeRef[key].editorTitle or key
    end

    local Connectors = {}

    local flashInvalid = util.flashInvalid
    local isShiftHeld = util.isShiftHeld
    Connectors.flashInvalid = flashInvalid
    Connectors.isShiftHeld = isShiftHeld

    -- Writer short name -> the ctx bucket it writes to. The bucket's suffix also names
    -- the Selection writer: "selectedParts" is written through sel.writeForParts.
    local WRITER_CTX_KEY = {
        Part = "selectedParts",
        Beam = "selectedBeams",
        BN = "selectedBeamNatives",
        Trail = "selectedTrails",
        PL = "selectedPointLights",
        HL = "selectedHighlights",
        TE = "selectedTrailEmitters",
        Attach = "selectedAttachments",
        Model = "selectedModels",
        Blur = "selectedBlurs",
        Bloom = "selectedBlooms",
        CC = "selectedColorCorrections",
        Atm = "selectedAtmospheres",
        Img = "selectedImageLabels",
        LN = "selectedLightnings",
        CS = "selectedCameraShakes",
        Snd = "selectedSounds",
        RK = "selectedRocks",
        RP = "selectedRopes",
        DS = "selectedDistortions",
        CT = "selectedContainers",
        MT = "selectedMattes",
        FC = "selectedForces",
        RC = "selectedReactors"
    }
    local writers = {}
    for writer, bucket in pairs(WRITER_CTX_KEY) do
        writers[writer] = sel["writeFor" .. string.sub(bucket, #"selected" + 1)]
    end
    local function writeFor(writer, prop, v)
        local fn = writers[writer]
        if fn then
            fn(prop, v)
        end
    end

    -- Copied now, so a deferred write never reads a later selection.
    local function captureItems(writer)
        return { table.unpack(ctx[WRITER_CTX_KEY[writer]] or {}) }
    end

    function Connectors.cInput(typeRef, uiKey, parser, writer, propOverride)
        local prop = propOverride or uiKey
        if not typeRef or not typeRef[uiKey] or not typeRef[uiKey].input then
            return
        end
        local input = typeRef[uiKey].input
        -- Kept on focus: a failed parse restores the text, and the write goes to the
        -- items selected then.
        local savedText = input.Text
        local capturedItems = {}
        Connections["PF_" .. uiKey .. "_" .. writer] = input.Focused:Connect(function()
            savedText = input.Text
            capturedItems = captureItems(writer)
        end)
        Connections["P_" .. uiKey .. "_" .. writer] = input.FocusLost:Connect(function()
            local t = input.Text
            if t == "-" or t == "~" or t == "" then
                return
            end
            local v = parser(t)
            if v == nil then
                input.Text = savedText
                flashInvalid(input)
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. uiKey)
            for _, item in ipairs(capturedItems) do
                writeProp(item, prop, v)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. uiKey)
            if ctx._refreshSnapshots then
                task.defer(ctx._refreshSnapshots)
            end
        end)
    end

    function Connectors.cToggle(typeRef, uiKey, writer, propOverride)
        local prop = propOverride or uiKey
        if not typeRef or not typeRef[uiKey] or not typeRef[uiKey].toggle then
            return
        end
        Connections["T_" .. uiKey .. "_" .. writer] = typeRef[uiKey].toggle.Activated:Connect(function()
            local items = captureItems(writer)
            task.defer(function()
                local val = typeRef[uiKey].toggle:GetAttribute("IsOn")
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. uiKey)
                for _, item in ipairs(items) do
                    writeProp(item, prop, val)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. uiKey)
                if ctx._refreshSnapshots then
                    ctx._refreshSnapshots()
                end
            end)
        end)
    end

    function Connectors.cDropdown(typeRef, uiKey, enumType, writer, propOverride)
        local prop = propOverride or uiKey
        if not typeRef or not typeRef[uiKey] then
            return
        end
        local ref = typeRef[uiKey]
        if not ref.dropdown and not ref.setOnChanged then
            return
        end
        if ref.setOnChanged then
            ref.setOnChanged(function()
                local items = captureItems(writer)
                task.defer(function()
                    local text = ref.dropdown and ref.dropdown.Text
                    if not text then
                        return
                    end
                    -- "None" writes "", which safeEnum reads as nil: the runtime skips
                    -- the feature (a beam flipbook turns off and keeps its textures).
                    if text == "None" then
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. uiKey)
                        for _, item in ipairs(items) do
                            writeProp(item, prop, "")
                        end
                        ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. uiKey)
                        if ctx._refreshSnapshots then
                            ctx._refreshSnapshots()
                        end
                        return
                    end
                    local v = enumType[text]
                    if v then
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. uiKey)
                        for _, item in ipairs(items) do
                            writeProp(item, prop, v)
                        end
                        ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. uiKey)
                        if ctx._refreshSnapshots then
                            ctx._refreshSnapshots()
                        end
                    end
                end)
            end)
        end
    end

    -- hostOf(item) -> the instance the row's handles live on (optional; QOL.handleHost).
    function Connectors.cGraphDots(typeRef, key, getItems, getFn, setFn, hostOf)
        if not typeRef or not typeRef[key] or not typeRef[key].dotsBtn then
            return
        end
        local dotsBtn = typeRef[key].dotsBtn
        local function openDotsMenu()
            if ctx._showDotsMenu then
                ctx._showDotsMenu(dotsBtn, typeRef, key, getItems, getFn, setFn)
            end
        end
        dotsBtn.Activated:Connect(function()
            if isShiftHeld() then
                openDotsMenu()
                return
            end
            if not ctx.graphEditor then
                return
            end
            local items = getItems()
            if #items == 0 then
                return
            end
            local current = getFn(items[1], key)
            if not current or typeof(current) ~= "NumberSequence" then
                return
            end
            local snapshot = { table.unpack(items) }
            -- Each item's own sequence and handles, so a Cancel restores each, not item
            -- 1's on all.
            local originalSeqs = {}
            local originalBez = {}
            for _, item in ipairs(snapshot) do
                originalSeqs[item] = getFn(item, key)
                local host = handleHostFor(hostOf, item)
                originalBez[item] = host and host:GetAttribute(key .. "_BezierHandles")
            end
            local bezJSON = originalBez[items[1]]
            ctx.graphEditor:Open(current, titleOf(typeRef, key), function(newSeq, bezData)
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. key)
                local encoded = bezData and HttpService:JSONEncode(bezData) or nil
                for _, item in ipairs(snapshot) do
                    setFn(item, key, newSeq)
                    local host = handleHostFor(hostOf, item)
                    if host then
                        host:SetAttribute(key .. "_BezierHandles", encoded)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. key)
                populateGraphInput(typeRef[key], newSeq)
                if ctx._refreshSnapshots then
                    task.defer(ctx._refreshSnapshots)
                end
            end, function(previewSeq)
                -- Close passes back the very sequence given to Open: that means Cancel,
                -- so each item gets its own original. Any other sequence is a live edit
                -- for the whole selection.
                if previewSeq == current then
                    for _, item in ipairs(snapshot) do
                        local orig = originalSeqs[item]
                        if orig ~= nil then
                            setFn(item, key, orig)
                        end
                        local host = handleHostFor(hostOf, item)
                        if host then
                            host:SetAttribute(key .. "_BezierHandles", originalBez[item])
                        end
                    end
                else
                    for _, item in ipairs(snapshot) do
                        setFn(item, key, previewSeq)
                    end
                end
            end, bezJSON)
        end)
    end

    function Connectors.cGraphInline(typeRef, key, getItems, setFn, prefix, hostOf)
        if not typeRef or not typeRef[key] or not typeRef[key].input then
            return
        end
        prefix = prefix or ""
        local input = typeRef[key].input
        local savedText = input.Text
        -- The items at focus, so a selection change before FocusLost cannot redirect the
        -- write.
        local focusSnap = nil
        Connections["GI_Focus_" .. prefix .. key] = input.Focused:Connect(function()
            savedText = input.Text
            focusSnap = getItems()
            if input.Text == "<NumberSequence>" or input.Text == "~" then
                input.Text = ""
            end
        end)
        Connections["GI_" .. prefix .. key] = input.FocusLost:Connect(function()
            local txt = input.Text
            if txt == "" or txt == "<NumberSequence>" or txt == "~" then
                input.Text = savedText
                flashInvalid(input)
                focusSnap = nil
                return
            end
            local newSeq
            local parts = {}
            for v in txt:gmatch("[^,]+") do
                local n = tonumber(v:match("^%s*(.-)%s*$"))
                if n then
                    parts[#parts + 1] = n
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
                input.Text = savedText
                flashInvalid(input)
                focusSnap = nil
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Inline " .. key)
            local items = focusSnap or getItems()
            for _, item in ipairs(items) do
                setFn(item, key, newSeq)
                -- The old handles no longer match the typed keypoints; the editor builds
                -- new ones.
                local host = handleHostFor(hostOf, item)
                if host then
                    pcall(function()
                        host:SetAttribute(key .. "_BezierHandles", nil)
                    end)
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Inline " .. key)
            populateGraphInput(typeRef[key], newSeq)
            if ctx._refreshSnapshots then
                task.defer(ctx._refreshSnapshots)
            end
            focusSnap = nil
        end)
    end

    function Connectors.cColorDots(typeRef, key, getItems, getFn, setFn)
        if not typeRef or not typeRef[key] or not typeRef[key].dotsBtn then
            return
        end
        local dotsBtn = typeRef[key].dotsBtn
        local function openDotsMenu()
            if ctx._showDotsMenu then
                ctx._showDotsMenu(dotsBtn, typeRef, key, getItems, getFn, setFn)
            end
        end
        dotsBtn.Activated:Connect(function()
            if isShiftHeld() then
                openDotsMenu()
                return
            end
            if not ctx.colorGradientEditor then
                return
            end
            local items = getItems()
            if #items == 0 then
                return
            end
            local current = getFn(items[1], key)
            if not current or typeof(current) ~= "ColorSequence" then
                return
            end
            local snapshot = { table.unpack(items) }
            -- Each item's own sequence, so a Cancel restores each, not item 1's on all.
            local originalSeqs = {}
            for _, item in ipairs(snapshot) do
                originalSeqs[item] = getFn(item, key)
            end
            local pos = nil
            local btn = typeRef[key].dotsBtn
            local UI = ctx.UI
            if btn and UI and UI.ScreenGui then
                local absPos = btn.AbsolutePosition
                local uiScale = UI.ScreenGui:FindFirstChildOfClass("UIScale")
                local scale = uiScale and uiScale.Scale or 1
                -- 280 is the editor's width and 170 its height, kept on screen; in
                -- pre-UIScale space.
                local CGE_W = 280
                local x = (absPos.X - CGE_W - 8) / scale
                local y = absPos.Y / scale
                local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                x = math.max(4, x)
                y = math.clamp(y, 4, vp.Y / scale - 170)
                pos = UDim2.new(0, x, 0, y)
            end
            -- The callbacks read typeRef[key] when they run: PopulateDecals builds a
            -- layer's rows again under an open editor and hands them the same refs table.
            ctx.colorGradientEditor:Open(current, titleOf(typeRef, key), function(newCS)
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Color Edit " .. key)
                for _, item in ipairs(snapshot) do
                    setFn(item, key, newCS)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Color Edit " .. key)
                populateColorInput(typeRef[key], newCS)
                if ctx._refreshSnapshots then
                    task.defer(ctx._refreshSnapshots)
                end
            end, function(previewCS)
                -- The same Cancel test as cGraphDots.
                if previewCS == current then
                    for _, item in ipairs(snapshot) do
                        local orig = originalSeqs[item]
                        if orig ~= nil then
                            setFn(item, key, orig)
                        end
                    end
                    populateColorInput(typeRef[key], originalSeqs[items[1]] or previewCS)
                else
                    for _, item in ipairs(snapshot) do
                        setFn(item, key, previewCS)
                    end
                    populateColorInput(typeRef[key], previewCS)
                end
            end, pos, { items = snapshot, live = #snapshot, anchor = btn })
        end)
    end

    function Connectors.cColorInline(typeRef, key, getItems, setFn, prefix)
        if not typeRef or not typeRef[key] or not typeRef[key].input then
            return
        end
        prefix = prefix or ""
        local input = typeRef[key].input
        local savedText = input.Text
        local focusSnap = nil
        Connections["CI_Focus_" .. prefix .. key] = input.Focused:Connect(function()
            savedText = input.Text
            focusSnap = getItems()
            if input.Text == "<ColorSequence>" or input.Text == "~" then
                input.Text = ""
            end
        end)
        Connections["CI_" .. prefix .. key] = input.FocusLost:Connect(function()
            local txt = input.Text
            if txt == "" or txt == "<ColorSequence>" or txt == "~" then
                input.Text = savedText
                flashInvalid(input)
                focusSnap = nil
                return
            end
            local color = parseRGB(txt)
            if not color then
                input.Text = savedText
                flashInvalid(input)
                focusSnap = nil
                return
            end
            local newCS = ColorSequence.new(color)
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Inline Color " .. key)
            for _, item in ipairs(focusSnap or getItems()) do
                setFn(item, key, newCS)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Inline Color " .. key)
            populateColorInput(typeRef[key], newCS)
            if ctx._refreshSnapshots then
                task.defer(ctx._refreshSnapshots)
            end
            focusSnap = nil
        end)
    end

    function Connectors.cColorSwatch(typeRef, key, getItems, getFn, setFn)
        if not typeRef or not typeRef[key] or not typeRef[key].swatchBtn then
            return
        end
        typeRef[key].swatchBtn.Activated:Connect(function()
            if not ctx.colorPicker then
                return
            end
            local items = getItems()
            if #items == 0 then
                return
            end
            local current = getFn(items[1], key)
            if not current or typeof(current) ~= "ColorSequence" then
                return
            end
            local snapshot = { table.unpack(items) }
            -- Each item's own colour: the picker knows only item 1's.
            local originalSeqs = {}
            for _, item in ipairs(snapshot) do
                originalSeqs[item] = getFn(item, key)
            end
            local firstColor = current.Keypoints[1].Value
            ctx.colorPicker:SetOnColorChanged(function(newColor)
                local newCS = ColorSequence.new(newColor)
                for _, item in ipairs(snapshot) do
                    setFn(item, key, newCS)
                end
                populateColorInput(typeRef[key], newCS)
            end)
            ctx.colorPicker:SetOnOK(function()
                ChangeHistoryService:SetWaypoint("Part-Icles: Color Pick " .. key)
                if ctx._refreshSnapshots then
                    task.defer(ctx._refreshSnapshots)
                end
            end)
            ctx.colorPicker:SetOnCancel(function()
                for _, item in ipairs(snapshot) do
                    local orig = originalSeqs[item]
                    if orig ~= nil then
                        setFn(item, key, orig)
                    end
                end
                populateColorInput(typeRef[key], originalSeqs[items[1]] or current)
                -- Closes the "Before" waypoint, so the undo stack stays balanced.
                ChangeHistoryService:SetWaypoint("Part-Icles: Color Pick Cancelled " .. key)
            end)
            -- One waypoint pair around the whole picker session: one undo reverts it.
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Color Pick " .. key)
            ctx.colorPicker:Open(firstColor, titleOf(typeRef, key), nil, {
                items = snapshot,
                live = #snapshot,
                anchor = typeRef[key].swatchBtn,
                classicTitle = "Color - " .. titleOf(typeRef, key)
            })
        end)
    end

    -- A row's gear opens its ConfigPanel picker for the items selected at the click. The
    -- connection key takes a serial: gears share the name "LinkConfigBtn", so a name key
    -- would collide.
    local _configBtnSerial = 0
    function Connectors.cConfigButton(ref, getItems, label, configPanelOverride)
        local panel = configPanelOverride or ctx.configPanel
        if not ref or not ref.configBtn or not panel then
            Log.warn("[Part-Icles] cConfigButton: missing ref/configBtn/panel")
            return
        end
        local conn = ref.configBtn.Activated:Connect(function()
            local snapshot = {}
            for _, it in ipairs(getItems()) do
                snapshot[#snapshot + 1] = it
            end
            if #snapshot == 0 then
                Log.warn("[Part-Icles] cConfigButton: no items selected")
                return
            end
            -- The panel's title names the items, which stay its target while the
            -- selection changes.
            local names = {}
            for i = 1, math.min(3, #snapshot) do
                names[i] = snapshot[i].Name
            end
            local context = table.concat(names, ", ")
            if #snapshot > 3 then
                context = context .. " (+" .. (#snapshot - 3) .. " more)"
            end

            -- configKind is a string or a table { kind, objectValue, setAttributes, ... }
            -- naming the ObjectValue child and its companion attributes.
            local meta = type(ref.configKind) == "table" and ref.configKind or { kind = ref.configKind }
            if meta.kind == "axis-link" then
                local axes = meta.axes or {}
                if #axes == 0 then
                    Log.warn("[Part-Icles] axis-link config missing axes list")
                    return
                end
                -- An axis is filled in only when every selected item agrees on it;
                -- otherwise it shows unset.
                local current = {}
                for _, a in ipairs(axes) do
                    local agreedValue, sawAny = nil, false
                    for _, item in ipairs(snapshot) do
                        local cfg = TypeRegistry.getConfig(item)
                        if cfg then
                            local v = cfg:GetAttribute(a .. "LinkedTo")
                            -- An absent attribute and "" both mean unlinked.
                            if v == "" then
                                v = nil
                            end
                            if not sawAny then
                                agreedValue = v
                                sawAny = true
                            elseif v ~= agreedValue then
                                agreedValue = nil
                                break
                            end
                        end
                    end
                    current[a] = agreedValue
                end
                local ok, err = pcall(function()
                    panel.openAxisLinkPanel({
                        title = "Link " .. (label or "axes"),
                        context = context,
                        axes = axes,
                        current = current,
                        onSet = function(linkMap, dirtyAxes)
                            ChangeHistoryService:SetWaypoint("Part-Icles: Before Link " .. (label or "axes"))
                            for _, item in ipairs(snapshot) do
                                local cfg = TypeRegistry.getConfig(item)
                                if cfg then
                                    for _, a in ipairs(axes) do
                                        if dirtyAxes and not dirtyAxes[a] then
                                            continue
                                        end
                                        local primary = linkMap[a]
                                        if primary == a then
                                            primary = nil
                                        end
                                        cfg:SetAttribute(a .. "LinkedTo", primary or "")
                                    end
                                end
                            end
                            ChangeHistoryService:SetWaypoint("Part-Icles: Link " .. (label or "axes"))
                            -- The row's input now reads another axis.
                            if ref.refresh then
                                ref.refresh()
                            end
                        end
                    })
                end)
                if not ok then
                    Log.warn("[Part-Icles] openAxisLinkPanel failed: " .. tostring(err))
                end
            elseif meta.kind == "instance-picker" then
                local ovName = meta.objectValue or "Link"
                local setAttrs = meta.setAttributes
                local clearAttrs = meta.clearAttributes
                local validateClass = meta.validate -- e.g. "Attachment": other classes are refused
                local directProperty = meta.directProperty -- writes item[directProperty] = picked
                -- Written on the RenderTemplate (Beam Attachment0 / 1), so every emitted
                -- clone carries it.
                local rtProperty = meta.renderTemplateProperty
                local targetName = label or meta.objectValue or directProperty or rtProperty or "Link"
                local ok, err = pcall(function()
                    -- Runs before close: a bad pick keeps the panel open with a message.
                    local function validatePick(picked)
                        if validateClass and not picked:IsA(validateClass) then
                            return false, ("Must be a %s"):format(validateClass)
                        end
                        -- Any instance that holds children, except the DataModel itself.
                        if meta.acceptAnyInstance then
                            if picked:IsA("DataModel") then
                                return false, "Pick a child instance, not the DataModel"
                            end
                            return true
                        end
                        if
                            not validateClass
                            and not (
                                picked:IsA("BasePart")
                                or picked:IsA("Attachment")
                                or picked:IsA("Camera")
                                or picked:IsA("Model")
                                or picked:IsA("Bone")
                            )
                        then
                            return false, "Pick a BasePart, Attachment, Camera, Model, or Bone"
                        end
                        return true
                    end
                    -- A class-checked target (Attachment0 / 1) needs a value; the others
                    -- take nil for unset.
                    local allowClear = not validateClass
                    -- Every close (Set, Clear, Cancel) selects the source items again;
                    -- otherwise the Properties panel would fill for the picked target.
                    local function restoreSourceSelection()
                        if ctx.Selection then
                            task.defer(function()
                                ctx.Selection:Set(snapshot)
                            end)
                        end
                    end
                    -- Emptied so the next click in Studio is the pick.
                    if ctx.Selection then
                        ctx.Selection:Set({})
                    end
                    panel.openInstancePicker({
                        title = "Set " .. targetName,
                        context = context,
                        label = "Select an instance in Studio:",
                        validate = validatePick,
                        allowClear = allowClear,
                        onClear = function()
                            ChangeHistoryService:SetWaypoint("Part-Icles: Before Clear " .. targetName)
                            for _, item in ipairs(snapshot) do
                                if rtProperty then
                                    local rt = item:FindFirstChild("RenderTemplate")
                                    if rt and rt:IsA("Beam") then
                                        pcall(function()
                                            rt[rtProperty] = nil
                                        end)
                                        -- A new _PoolGen, so pooled clones do not keep
                                        -- the old attachments.
                                        local cur = rt:GetAttribute("_PoolGen") or 0
                                        pcall(function()
                                            rt:SetAttribute("_PoolGen", cur + 1)
                                        end)
                                    end
                                elseif directProperty then
                                    pcall(function()
                                        item[directProperty] = nil
                                    end)
                                else
                                    local ov = item:FindFirstChild(ovName)
                                    if ov and ov:IsA("ObjectValue") then
                                        ov.Value = nil
                                        if clearAttrs then
                                            for k, v in pairs(clearAttrs) do
                                                item:SetAttribute(k, v)
                                            end
                                        end
                                    end
                                end
                            end
                            ChangeHistoryService:SetWaypoint("Part-Icles: Clear " .. targetName)
                            restoreSourceSelection()
                        end,
                        onCancel = restoreSourceSelection,
                        onSet = function(picked)
                            if not picked then
                                return
                            end
                            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. targetName)
                            for _, item in ipairs(snapshot) do
                                if rtProperty then
                                    -- On the item's LIVE RenderTemplate; emitted clones
                                    -- copy it.
                                    local rt = item:FindFirstChild("RenderTemplate")
                                    if rt and rt:IsA("Beam") then
                                        pcall(function()
                                            rt[rtProperty] = picked
                                        end)
                                        -- A new _PoolGen, so pooled clones do not keep
                                        -- the old attachments.
                                        local cur = rt:GetAttribute("_PoolGen") or 0
                                        pcall(function()
                                            rt:SetAttribute("_PoolGen", cur + 1)
                                        end)
                                    end
                                elseif directProperty then
                                    -- directAccess types (Trail) take the instance
                                    -- property itself.
                                    pcall(function()
                                        item[directProperty] = picked
                                    end)
                                else
                                    local ov = item:FindFirstChild(ovName)
                                    if ov and ov:IsA("ObjectValue") then
                                        ov.Value = picked
                                        if setAttrs then
                                            for k, v in pairs(setAttrs) do
                                                item:SetAttribute(k, v)
                                            end
                                        end
                                    end
                                end
                            end
                            ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. targetName)
                            restoreSourceSelection()
                        end
                    })
                end)
                if not ok then
                    Log.warn("[Part-Icles] openInstancePicker failed: " .. tostring(err))
                end
            else
                Log.warn(
                    "[Part-Icles] cConfigButton: unknown config kind '"
                        .. tostring(meta.kind)
                        .. "' on "
                        .. tostring(label or "?")
                )
            end
        end)
        _configBtnSerial += 1
        Connections["Cfg_" .. tostring(label or "Link") .. "_" .. _configBtnSerial] = conn
    end

    -- Writes the toggle through the type's writer and shows or hides its child rows.
    -- Populate sets both from the stored attribute.
    function Connectors.cToggleGroup(typeRef, key, writerType, label)
        local ref = typeRef and typeRef[key]
        if not ref or not ref.toggle then
            return
        end
        local listKey = "selected" .. writerType .. "s"
        Connections["T_" .. key .. "_" .. writerType] = ref.toggle.Activated:Connect(function()
            -- The items at the click; the deferred write must not read a later selection.
            local source = ctx[listKey] or {}
            local items = { table.unpack(source) }
            task.defer(function()
                local val = ref.toggle:GetAttribute("IsOn")
                if ref.fields then
                    ref.fields.Visible = val
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. (label or key))
                for _, item in ipairs(items) do
                    writeProp(item, key, val)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. (label or key))
            end)
        end)
    end

    -- Every row that has a gear (config="..." in BuildProperties).
    function Connectors.wireConfigButtons(typeRef, getItems)
        if not typeRef then
            return
        end
        for key, ref in pairs(typeRef) do
            if type(ref) == "table" and ref.configBtn then
                Connectors.cConfigButton(ref, getItems, key)
            end
        end
    end

    return Connectors
end
