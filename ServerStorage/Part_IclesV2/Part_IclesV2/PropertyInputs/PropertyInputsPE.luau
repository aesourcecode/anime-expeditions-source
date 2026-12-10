--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PropertyInputsPE: wires the native ParticleEmitter section and the rows' "more" (dots) menu.
    (ctx, connectors)
]]

local SequenceClipboard = require(script.Parent.Parent.Modules.SequenceClipboard)

return function(ctx, C)
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local TypeRegistry = ctx.TypeRegistry
    local UIBuilder = ctx.UIBuilder
    local util = ctx.util
    local sel = ctx.sel
    local UI = ctx.UI
    local selection = ctx.Selection

    local getPEGraph = util.getPEGraph
    local setPEGraph = util.setPEGraph
    local safeRange = util.safeRange
    local parseCSV = util.parseCSV
    local populateGraphInput = util.populateGraphInput
    local populateColorInput = util.populateColorInput

    -- The dots menu
    local dotsMenu = UI.Menu
    if dotsMenu then
        local _dotsTarget = nil

        local function hideDotsMenu()
            dotsMenu.Visible = false
        end

        local function showDotsMenu(btn, typeRef, key, getItems, getFn, setFn)
            if dotsMenu.Visible then
                hideDotsMenu()
                return
            end
            _dotsTarget = { typeRef = typeRef, key = key, getItems = getItems, getFn = getFn, setFn = setFn }
            local absPos = btn.AbsolutePosition
            local absSize = btn.AbsoluteSize
            local scale = 1
            local uiScaleObj = UI and UI.ScreenGui and UI.ScreenGui:FindFirstChildOfClass("UIScale")
            if uiScaleObj then
                scale = uiScaleObj.Scale
            end
            -- The menu hangs from the button's end of its field: left edges meet for a
            -- leading button (Widgets.makeGraphRow), right edges otherwise; in view
            -- units.
            local menuW = dotsMenu.Size.X.Offset
            local x = (absPos.X + absSize.X) / scale - menuW
            if btn.Position.X.Scale == 0 then
                x = absPos.X / scale
            end
            local y = (absPos.Y + absSize.Y + 2) / scale
            local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
            if vp then
                x = math.clamp(x, 0, vp.X / scale - menuW)
                y = math.min(y, vp.Y / scale - 80)
            end
            dotsMenu.Position = UDim2.new(0, x, 0, y)
            dotsMenu.Visible = true
            local pasteBtn = dotsMenu:FindFirstChild("Paste")
            if pasteBtn then
                -- Greyed while there is nothing to paste.
                local theme = UIBuilder.Theme
                pasteBtn.TextColor3 = SequenceClipboard.has() and theme.Gold or theme.DarkGold:Lerp(theme.PanelBg, 0.4)
            end
        end
        ctx._showDotsMenu = showDotsMenu

        local function refreshTargetDisplay()
            if not _dotsTarget then
                return
            end
            local ref = _dotsTarget.typeRef[_dotsTarget.key]
            if not ref then
                return
            end
            local items = _dotsTarget.getItems()
            if #items == 0 then
                return
            end
            local val = _dotsTarget.getFn(items[1], _dotsTarget.key)
            if val and typeof(val) == "NumberSequence" then
                populateGraphInput(ref, val)
            elseif val and typeof(val) == "ColorSequence" then
                populateColorInput(ref, val)
            end
        end

        if UI.CopyBtn then
            UI.CopyBtn.Activated:Connect(function()
                if not _dotsTarget then
                    return
                end
                local items = _dotsTarget.getItems()
                if #items == 0 then
                    hideDotsMenu()
                    return
                end
                local current = _dotsTarget.getFn(items[1], _dotsTarget.key)
                if current then
                    SequenceClipboard.set(current)
                end
                hideDotsMenu()
            end)
        end

        if UI.PasteBtn then
            UI.PasteBtn.Activated:Connect(function()
                if not _dotsTarget or not SequenceClipboard.has() then
                    hideDotsMenu()
                    return
                end
                local items = _dotsTarget.getItems()
                if #items == 0 then
                    hideDotsMenu()
                    return
                end
                local current = _dotsTarget.getFn(items[1], _dotsTarget.key)
                if current and SequenceClipboard.has(typeof(current)) then
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Paste " .. _dotsTarget.key)
                    for _, item in ipairs(items) do
                        _dotsTarget.setFn(item, _dotsTarget.key, SequenceClipboard.get())
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Paste " .. _dotsTarget.key)
                    refreshTargetDisplay()
                end
                hideDotsMenu()
            end)
        end

        if UI.ResetBtn then
            UI.ResetBtn.Activated:Connect(function()
                if not _dotsTarget then
                    hideDotsMenu()
                    return
                end
                local items = _dotsTarget.getItems()
                if #items == 0 then
                    hideDotsMenu()
                    return
                end
                -- Each item's own type default (a Trail's Brightness is a number, a
                -- Part's a sequence). Checked first, so no waypoint pair is left open
                -- when nothing writes.
                local anyWritable = false
                for _, item in ipairs(items) do
                    local typeName = TypeRegistry.getTypeName and TypeRegistry.getTypeName(item)
                    local defaultVal = typeName
                        and TypeRegistry.getDefault
                        and TypeRegistry.getDefault(typeName, _dotsTarget.key)
                    if defaultVal ~= nil then
                        anyWritable = true
                        break
                    end
                end
                if not anyWritable then
                    hideDotsMenu()
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Reset " .. _dotsTarget.key)
                for _, item in ipairs(items) do
                    local typeName = TypeRegistry.getTypeName and TypeRegistry.getTypeName(item)
                    local defaultVal = typeName
                        and TypeRegistry.getDefault
                        and TypeRegistry.getDefault(typeName, _dotsTarget.key)
                    if defaultVal ~= nil then
                        _dotsTarget.setFn(item, _dotsTarget.key, defaultVal)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Reset " .. _dotsTarget.key)
                refreshTargetDisplay()
                hideDotsMenu()
            end)
        end

        -- The clipboard outlives the selection; ColorGradientEditor's Copy and Paste
        -- share it.
        Connections["DotsHide"] = selection.SelectionChanged:Connect(function()
            hideDotsMenu()
            _dotsTarget = nil
            UIBuilder.hideDropdownExpansion()
        end)
    end

    -- ParticleEmitter
    local PE = UI.PE
    if PE then
        -- itemsSnapshot is the items at the click or focus; without it, the selection
        -- now.
        local function writePE(prop, value, itemsSnapshot)
            local items = itemsSnapshot or { table.unpack(ctx.selectedPEs) }
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. prop)
            for _, pe in ipairs(items) do
                pcall(function()
                    pe[prop] = value
                end)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. prop)
            if ctx._refreshSnapshots then
                task.defer(ctx._refreshSnapshots)
            end
        end

        -- The PEs selected when an input took focus: FocusLost writes those, not a later
        -- selection.
        local _peFocusSnap = nil
        local function _wirePEInputFocus(ref, key)
            if not (ref and ref.input) then
                return
            end
            Connections["PE_FocusSnap_" .. key] = ref.input.Focused:Connect(function()
                _peFocusSnap = { table.unpack(ctx.selectedPEs) }
            end)
        end
        local function _peWrite(prop, value)
            writePE(prop, value, _peFocusSnap)
        end

        -- An attribute toggle on each selected emitter, one undo step a click.
        local function wireAttributeToggle(key)
            local ref = PE[key]
            if not ref or not ref.toggle then
                return
            end
            Connections["T_" .. key .. "_PE"] = ref.toggle.Activated:Connect(function()
                task.defer(function()
                    local isOn = ref.toggle:GetAttribute("IsOn") or false
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. key)
                    for _, pe in ipairs(ctx.selectedPEs) do
                        pe:SetAttribute(key, isOn)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. key)
                    -- Follow Spin's row shows only while Lock Roll is on.
                    if key == "LockRoll" and ctx.populate and ctx.populate.populatePEs then
                        ctx.populate.populatePEs(ctx.selectedPEs)
                    end
                end)
            end)
        end
        -- PEs are never transformed; EnabledLoop's DescendantAdded scan still pins them.
        wireAttributeToggle("PreloadTexture")
        -- Part/RollLock fires the emitter so its image turns with its parent.
        wireAttributeToggle("LockRoll")
        -- With Lock Roll, each burst spins with the spinning copy it sits on.
        wireAttributeToggle("FollowSpin")

        if PE.Rate and PE.Rate.input then
            _wirePEInputFocus(PE.Rate, "Rate")
            Connections["PE_Rate"] = PE.Rate.input.FocusLost:Connect(function()
                local n = tonumber(PE.Rate.input.Text)
                if n then
                    _peWrite("Rate", n)
                end
            end)
        end
        if PE.Drag and PE.Drag.input then
            Connections["PE_Drag"] = PE.Drag.input.FocusLost:Connect(function()
                local n = tonumber(PE.Drag.input.Text)
                if n then
                    _peWrite("Drag", n)
                end
            end)
        end
        -- Not clamped: out-of-range values (negative Brightness, LightInfluence > 1) make
        -- effects, and the engine clamps what it must.
        if PE.Brightness and PE.Brightness.input then
            Connections["PE_Br"] = PE.Brightness.input.FocusLost:Connect(function()
                local n = tonumber(PE.Brightness.input.Text)
                if n then
                    _peWrite("Brightness", n)
                end
            end)
        end
        if PE.LightEmission and PE.LightEmission.input then
            Connections["PE_LE"] = PE.LightEmission.input.FocusLost:Connect(function()
                local n = tonumber(PE.LightEmission.input.Text)
                if n then
                    _peWrite("LightEmission", n)
                end
            end)
        end
        if PE.LightInfluence and PE.LightInfluence.input then
            Connections["PE_LI"] = PE.LightInfluence.input.FocusLost:Connect(function()
                local n = tonumber(PE.LightInfluence.input.Text)
                if n then
                    _peWrite("LightInfluence", n)
                end
            end)
        end
        if PE.ZOffset and PE.ZOffset.input then
            Connections["PE_ZO"] = PE.ZOffset.input.FocusLost:Connect(function()
                local n = tonumber(PE.ZOffset.input.Text)
                if n then
                    _peWrite("ZOffset", n)
                end
            end)
        end
        if PE.VelocityInheritance and PE.VelocityInheritance.input then
            Connections["PE_VI"] = PE.VelocityInheritance.input.FocusLost:Connect(function()
                local n = tonumber(PE.VelocityInheritance.input.Text)
                if n then
                    _peWrite("VelocityInheritance", n)
                end
            end)
        end
        if PE.TimeScale and PE.TimeScale.input then
            Connections["PE_TS"] = PE.TimeScale.input.FocusLost:Connect(function()
                local n = tonumber(PE.TimeScale.input.Text)
                if n then
                    _peWrite("TimeScale", n)
                end
            end)
        end
        if PE.ShapePartial and PE.ShapePartial.input then
            Connections["PE_SP"] = PE.ShapePartial.input.FocusLost:Connect(function()
                local n = tonumber(PE.ShapePartial.input.Text)
                if n then
                    _peWrite("ShapePartial", n)
                end
            end)
        end
        if PE.Lifetime and PE.Lifetime.input then
            Connections["PE_LT"] = PE.Lifetime.input.FocusLost:Connect(function()
                local r = safeRange(PE.Lifetime.input.Text)
                if r then
                    _peWrite("Lifetime", r)
                end
            end)
        end
        if PE.Speed and PE.Speed.input then
            Connections["PE_Spd"] = PE.Speed.input.FocusLost:Connect(function()
                local r = safeRange(PE.Speed.input.Text)
                if r then
                    _peWrite("Speed", r)
                end
            end)
        end
        if PE.Rotation and PE.Rotation.input then
            Connections["PE_Rot"] = PE.Rotation.input.FocusLost:Connect(function()
                local r = safeRange(PE.Rotation.input.Text)
                if r then
                    _peWrite("Rotation", r)
                end
            end)
        end
        if PE.RotSpeed and PE.RotSpeed.input then
            Connections["PE_RS"] = PE.RotSpeed.input.FocusLost:Connect(function()
                local r = safeRange(PE.RotSpeed.input.Text)
                if r then
                    _peWrite("RotSpeed", r)
                end
            end)
        end
        if PE.FlipbookFramerate and PE.FlipbookFramerate.input then
            Connections["PE_FF"] = PE.FlipbookFramerate.input.FocusLost:Connect(function()
                local r = safeRange(PE.FlipbookFramerate.input.Text)
                if r then
                    _peWrite("FlipbookFramerate", r)
                end
            end)
        end
        -- "cols, rows": "0" is None, a square 2, 4 or 8 a preset Grid layout, anything
        -- else Custom. The Inventory lays a sheet out by the same rule
        -- (InventoryDetailWiring layFlipbook).
        if PE.FlipbookGrid and PE.FlipbookGrid.input then
            Connections["PE_FBG"] = PE.FlipbookGrid.input.FocusLost:Connect(function()
                local txt = PE.FlipbookGrid.input.Text
                if txt == "~" or txt == "-" then
                    return
                end
                -- One undo step; the snapshots refresh so the next Hue / Resize / Retime
                -- preview starts here.
                ChangeHistoryService:SetWaypoint("Part-Icles: Before PE FlipbookGrid")
                local writeItems = _peFocusSnap or ctx.selectedPEs
                if txt == "" or txt == "0" or txt == "0, 0" then
                    for _, pe in ipairs(writeItems) do
                        pcall(function()
                            pe.FlipbookLayout = Enum.ParticleFlipbookLayout.None
                        end)
                    end
                    PE.FlipbookGrid.input.Text = "0, 0"
                    ChangeHistoryService:SetWaypoint("Part-Icles: PE FlipbookGrid")
                    if ctx._refreshSnapshots then
                        task.defer(ctx._refreshSnapshots)
                    end
                    return
                end
                local v = parseCSV(txt, 2)
                if not v then
                    ChangeHistoryService:SetWaypoint("Part-Icles: PE FlipbookGrid")
                    return
                end
                local cols, rows = math.max(1, math.floor(v[1] or 1)), math.max(1, math.floor(v[2] or 1))
                local layout
                if cols == rows and (cols == 2 or cols == 4 or cols == 8) then
                    layout = Enum.ParticleFlipbookLayout["Grid" .. cols .. "x" .. cols]
                else
                    layout = Enum.ParticleFlipbookLayout.Custom
                end
                for _, pe in ipairs(writeItems) do
                    pcall(function()
                        pe.FlipbookLayout = layout
                    end)
                    if layout == Enum.ParticleFlipbookLayout.Custom then
                        pcall(function()
                            pe.FlipbookSizeX = cols
                        end)
                        pcall(function()
                            pe.FlipbookSizeY = rows
                        end)
                    end
                end
                PE.FlipbookGrid.input.Text = cols .. ", " .. rows
                ChangeHistoryService:SetWaypoint("Part-Icles: PE FlipbookGrid")
                if ctx._refreshSnapshots then
                    task.defer(ctx._refreshSnapshots)
                end
            end)
        end
        if PE.SpreadAngle and PE.SpreadAngle.input then
            Connections["PE_SA"] = PE.SpreadAngle.input.FocusLost:Connect(function()
                local v = parseCSV(PE.SpreadAngle.input.Text, 2)
                if v then
                    _peWrite("SpreadAngle", Vector2.new(v[1], v[2]))
                end
            end)
        end
        if PE.Acceleration and PE.Acceleration.input then
            Connections["PE_Acc"] = PE.Acceleration.input.FocusLost:Connect(function()
                local v = parseCSV(PE.Acceleration.input.Text, 3)
                if v then
                    _peWrite("Acceleration", Vector3.new(v[1], v[2], v[3]))
                end
            end)
        end
        -- One focus snapshot serves every input: only one TextBox has focus at a time.
        for _, key in ipairs({
            "Rate",
            "Drag",
            "Brightness",
            "LightEmission",
            "LightInfluence",
            "ZOffset",
            "VelocityInheritance",
            "TimeScale",
            "ShapePartial",
            "Lifetime",
            "Speed",
            "Rotation",
            "RotSpeed",
            "FlipbookFramerate",
            "FlipbookGrid",
            "SpreadAngle",
            "Acceleration",
            "Texture"
        }) do
            _wirePEInputFocus(PE[key], key)
        end
        -- The items at the click, not when the deferred write runs.
        local function _wireToggle(ref, prop, key)
            if not (ref and ref.toggle) then
                return
            end
            Connections["PE_" .. key] = ref.toggle.Activated:Connect(function()
                local snap = { table.unpack(ctx.selectedPEs) }
                task.defer(function()
                    local v = ref.toggle:GetAttribute("IsOn")
                    writePE(prop, v, snap)
                end)
            end)
        end
        _wireToggle(PE.Enabled, "Enabled", "En")
        _wireToggle(PE.LockedToPart, "LockedToPart", "LTP")
        _wireToggle(PE.FlipbookStartRandom, "FlipbookStartRandom", "FSR")
        _wireToggle(PE.FlipbookBlendFrames, "FlipbookBlendFrames", "FBF")
        _wireToggle(PE.WindAffectsDrag, "WindAffectsDrag", "WAD")
        local function cPEDropdown(ref, enumType, prop)
            if not ref or not ref.setOnChanged then
                return
            end
            ref.setOnChanged(function()
                local snap = { table.unpack(ctx.selectedPEs) }
                task.defer(function()
                    local v = enumType[ref.dropdown.Text]
                    if v then
                        writePE(prop, v, snap)
                    end
                    -- Lock Roll's row shows only for VelocityPerpendicular.
                    if prop == "Orientation" and ctx.populate and ctx.populate.populatePEs then
                        ctx.populate.populatePEs(ctx.selectedPEs)
                    end
                end)
            end)
        end
        cPEDropdown(PE.EmissionDirection, Enum.NormalId, "EmissionDirection")
        cPEDropdown(PE.Orientation, Enum.ParticleOrientation, "Orientation")
        cPEDropdown(PE.Shape, Enum.ParticleEmitterShape, "Shape")
        cPEDropdown(PE.ShapeStyle, Enum.ParticleEmitterShapeStyle, "ShapeStyle")
        cPEDropdown(PE.ShapeInOut, Enum.ParticleEmitterShapeInOut, "ShapeInOut")
        cPEDropdown(PE.FlipbookMode, Enum.ParticleFlipbookMode, "FlipbookMode")

        local function spe()
            return ctx.selectedPEs
        end
        local function writePEGraph(item, k, v)
            setPEGraph(item, k, v)
        end
        local function writePEColor(item, k, v)
            pcall(function()
                item[k] = v
            end)
        end
        for _, k in ipairs({ "Size", "Transparency", "Squash" }) do
            C.cGraphDots(PE, k, spe, getPEGraph, writePEGraph)
            C.cGraphInline(PE, k, spe, writePEGraph, "PE_")
        end
        C.cColorDots(PE, "Color", spe, getPEGraph, writePEColor)
        C.cColorInline(PE, "Color", spe, writePEColor, "PE_")
        C.cColorSwatch(PE, "Color", spe, getPEGraph, writePEColor)

        if PE.Texture and PE.Texture.input then
            Connections["PE_Tex"] = PE.Texture.input.FocusLost:Connect(function()
                local txt = PE.Texture.input.Text
                if txt == "~" then
                    return
                end
                if txt == "-" or txt == "" then
                    _peWrite("Texture", "")
                else
                    local id = txt:match("%d+")
                    if id then
                        _peWrite("Texture", "rbxassetid://" .. id)
                    end
                end
            end)
        end
    end
end
