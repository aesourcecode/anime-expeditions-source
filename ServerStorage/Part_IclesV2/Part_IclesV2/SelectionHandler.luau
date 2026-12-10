--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SelectionHandler: what a selection change does: sorts the items into the ctx buckets, fills the
    type sections, shows the panels, and keeps them in sync with attribute writes.
    (ctx, deps) -> handler(selected, preserveFloating)
]]

local EngineAttr = require(script.Parent.Modules.Part.EngineAttr)
local PropertyCatalog = require(script.Parent.Modules.PropertyCatalog)
local initSelectionEditors = require(script.Parent.SelectionEditors)

-- Every type section of the Properties panel: its ctx bucket, frame, title and populate
-- function.
local SECTIONS = PropertyCatalog.SECTIONS

return function(ctx, deps)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local TypeRegistry = ctx.TypeRegistry
    local UIBuilder = ctx.UIBuilder
    local ChangeHistoryService = ctx.ChangeHistoryService
    local util = ctx.util
    local sel = deps.sel
    local populate = deps.populate
    local takeSnapshots = deps.takeSnapshots
    local refreshSnapshots = deps.refreshSnapshots
    local updateFixBanner = deps.updateFixBanner

    local setToggleState = util.setToggleState
    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local selectionEditors = initSelectionEditors(ctx)

    -- True while a tool slider is dragged: its own preview writes must not re-snapshot
    -- and reset it.
    local function isToolPreviewing()
        if UI.ResizePanel and UI.ResizePanel.Visible and UI.ResizeGetVal and UI.ResizeGetVal() ~= 1 then
            return true
        end
        if UI.RetimePanel and UI.RetimePanel.Visible and UI.RetimeGetVal and UI.RetimeGetVal() ~= 1 then
            return true
        end
        if UI.HuePanel and UI.HuePanel.Visible then
            local h = UI.HueGetVal and UI.HueGetVal() or 0
            local s = UI.SatGetVal and UI.SatGetVal() or 0
            local v = UI.ValGetVal and UI.ValGetVal() or 0
            if h ~= 0 or s ~= 0 or v ~= 0 then
                return true
            end
        end
        return false
    end

    local Th = UIBuilder.Theme
    -- The HUD toggle takes a state only when every item agrees.
    local function syncEnableToggle()
        local allEn, allDis = true, true
        for _, v in ipairs(ctx.currentTransformed) do
            local en
            if v:GetAttribute("EmissionMode") == "Animate" then
                en = v:GetAttribute("AnimateLoop") == true
            else
                en = readProp(v, "Enabled") == true
            end
            if en then
                allDis = false
            else
                allEn = false
            end
        end
        for _, pe in ipairs(ctx.selectedPEs) do
            if pe.Enabled then
                allDis = false
            else
                allEn = false
            end
        end
        for _, tr in ipairs(ctx.selectedTrails) do
            if tr.Enabled then
                allDis = false
            else
                allEn = false
            end
        end
        for _, bn in ipairs(ctx.selectedBeamNatives or {}) do
            if bn.Enabled then
                allDis = false
            else
                allEn = false
            end
        end
        if not (allEn or allDis) then
            util.setToggleMixed(UI.ToggleEnableButton)
            UI.EnabledIcon.Visible = false
            UI.StatusDot.BackgroundColor3 = Th.Warning
            return
        end
        setToggleState(UI.ToggleEnableButton, allEn, Th)
        UI.EnabledIcon.Visible = allEn
        UI.StatusDot.BackgroundColor3 = allEn and Th.Green or Th.DarkGold
    end

    -- `preserveFloating` refills the panel for the selection it already shows (an event
    -- edit, the hit filter closing) without closing the graph editor or an open dropdown;
    -- otherwise the graph editor closes on every run. The Color editor and a row's colour
    -- picker close when the listed items change, whatever the flag (SelectionEditors).
    return function(selected, preserveFloating)
        if not preserveFloating then
            if ctx.graphEditor and ctx.graphEditor:IsOpen() then
                ctx.graphEditor:Close()
            end
            UIBuilder.hideDropdownExpansion()
        end
        Connections:removePrefix("Sel_")
        Connections:removePrefix("AttrSync_")
        local listedBefore = selectionEditors.listed()
        ctx.currentParts = {}
        ctx.currentTransformed = {}
        ctx.currentValidParents = {}
        for _, entry in ipairs(SECTIONS) do
            ctx[entry.key] = {}
        end

        local parts, transformed, validParents, showEmit, showTransform, collectedPEs, collectedTrails, _selectedModels, collectedBeams, collectedHighlights =
            sel.classifySelection(selected)
        ctx.currentParts = parts
        ctx.currentTransformed = transformed
        ctx.currentValidParents = validParents

        for _, v in ipairs(transformed) do
            if v:IsA("Beam") then
                table.insert(ctx.selectedBeams, v)
            elseif v:IsA("Trail") and v:FindFirstChild("PartIcleProperties") then
                table.insert(ctx.selectedTrailEmitters, v)
            elseif v:IsA("Light") then
                table.insert(ctx.selectedPointLights, v)
            elseif v:IsA("Sound") then
                table.insert(ctx.selectedSounds, v)
            elseif v:IsA("Highlight") then
                table.insert(ctx.selectedHighlights, v)
            -- A Container is an Attachment or a BasePart: before both of their branches.
            elseif v:GetAttribute("IsContainer") then
                table.insert(ctx.selectedContainers, v)
            elseif v:GetAttribute("IsMatte") then
                table.insert(ctx.selectedMattes, v)
            -- A Force is an Attachment or a BasePart, a Reactor a Model or a BasePart:
            -- before those branches.
            elseif v:GetAttribute("IsForce") then
                table.insert(ctx.selectedForces, v)
            elseif v:GetAttribute("IsReactor") then
                table.insert(ctx.selectedReactors, v)
            elseif v:IsA("Attachment") then
                table.insert(ctx.selectedAttachments, v)
            elseif v:IsA("Model") then
                table.insert(ctx.selectedModels, v)
            elseif v:IsA("BlurEffect") then
                table.insert(ctx.selectedBlurs, v)
            elseif v:IsA("BloomEffect") then
                table.insert(ctx.selectedBlooms, v)
            elseif v:IsA("ColorCorrectionEffect") then
                table.insert(ctx.selectedColorCorrections, v)
            elseif v:IsA("Atmosphere") then
                table.insert(ctx.selectedAtmospheres, v)
            elseif v:IsA("ImageLabel") then
                table.insert(ctx.selectedImageLabels, v)
            -- Lightning, CameraShake, Rocks and Rope before the BasePart catch-all.
            elseif v:IsA("BasePart") and v:GetAttribute("IsLightning") then
                table.insert(ctx.selectedLightnings, v)
            elseif v:IsA("BasePart") and v:GetAttribute("IsCameraShake") then
                table.insert(ctx.selectedCameraShakes, v)
            elseif v:IsA("BasePart") and v:GetAttribute("IsRocks") then
                table.insert(ctx.selectedRocks, v)
            elseif v:IsA("BasePart") and v:GetAttribute("IsRope") then
                table.insert(ctx.selectedRopes, v)
            elseif v:IsA("BasePart") and v:GetAttribute("IsDistortion") then
                table.insert(ctx.selectedDistortions, v)
            elseif v:IsA("BasePart") then
                table.insert(ctx.selectedParts, v)
            end
        end
        ctx.selectedPEs = collectedPEs or {}
        ctx.selectedTrails = collectedTrails or {}
        ctx.selectedBeamNatives = collectedBeams or {}
        ctx.selectedHighlightNatives = collectedHighlights or {}
        -- After the old AttrSync listeners are gone and before the new ones: what a
        -- Cancel writes back rebuilds no panel.
        selectionEditors.closeStale(listedBefore)

        local showPEOnly = (#ctx.selectedPEs > 0 or #ctx.selectedTrails > 0 or #ctx.selectedBeamNatives > 0)
            and not showEmit

        task.defer(function()
            if not UI then
                return
            end
            local showHud = (showEmit or showPEOnly) and ctx.hudToggleEnabled
            UI.HUDPanel.Visible = showHud
            local directOnly = (#ctx.selectedTrails > 0 or #ctx.selectedBeamNatives > 0)
                and not showEmit
                and #ctx.selectedPEs == 0
            if UI.EmitRow then
                UI.EmitRow.Visible = not directOnly
            end
            local hasPartIcles = false
            for _, entry in ipairs(SECTIONS) do
                if not entry.native and #ctx[entry.key] > 0 then
                    hasPartIcles = true
                    break
                end
            end
            -- Plain Beams and Trails can be transformed (into a Beam or TrailEmitter),
            -- and so can a Part, Attachment or Model holding native emitters;
            -- ParticleEmitters alone cannot.
            UI.TransformButton.Visible = showTransform and not showEmit
            if ctx.updateTransformMenu then
                ctx.updateTransformMenu()
            end
            local hasEditable = hasPartIcles
                or #ctx.selectedPEs > 0
                or #ctx.selectedTrails > 0
                or #ctx.selectedBeamNatives > 0
            UI.PropsPanel.Visible = hasEditable and ctx.propsToggleEnabled
            -- A plain Highlight has no properties here, but the Hue tool recolours it.
            if UI.autoTidy then
                UI.autoTidy(hasEditable or #ctx.selectedHighlightNatives > 0)
            end
            -- The Clipboard and Shifter stay open across selections; ClipShiftFix hides
            -- the rows that do not apply.

            local function setSectionTitle(sec, baseName, count)
                if not sec then
                    return
                end
                local hdr = sec:FindFirstChild("Header")
                if hdr then
                    local t = hdr:FindFirstChild("Title")
                    if t then
                        t.Text = count > 1 and baseName .. " (" .. count .. ")" or baseName
                    end
                end
            end
            for _, entry in ipairs(SECTIONS) do
                local section = UI[entry.section]
                if section then
                    local count = #ctx[entry.key]
                    section.Visible = count > 0
                    setSectionTitle(section, entry.title, count)
                end
            end

            if showEmit and #transformed > 0 then
                local name = transformed[1].Name
                if #transformed > 1 then
                    name = name .. " (+" .. (#transformed - 1) .. ")"
                end
                UI.NameLabel.Text = name
                syncEnableToggle()

                local function getCA(attr)
                    if #transformed == 0 then
                        return nil
                    end
                    local f = transformed[1]:GetAttribute(attr)
                    for i = 2, #transformed do
                        if transformed[i]:GetAttribute(attr) ~= f then
                            return "-"
                        end
                    end
                    return f
                end
                local function fmtAttr(v)
                    if v == nil or v == "-" then
                        return "-"
                    end
                    if typeof(v) == "number" then
                        return string.format("%.4g", v)
                    end
                    return tostring(v)
                end
                UI.EmitBox.Text = fmtAttr(getCA("EmitCount"))
                UI.DurationBox.Text = fmtAttr(getCA("EmitDuration"))
                UI.DelayBox.Text = fmtAttr(getCA("EmitDelay"))
                -- Animate plays one cycle in place and ignores EmitCount.
                if UI.EmitRow then
                    local allAnimate = #transformed > 0
                    for _, t in ipairs(transformed) do
                        if t:GetAttribute("EmissionMode") ~= "Animate" then
                            allAnimate = false
                            break
                        end
                    end
                    UI.EmitRow.Visible = not allAnimate
                end

                for _, entry in ipairs(SECTIONS) do
                    local items = ctx[entry.key]
                    local fill = populate[entry.populate]
                    if #items > 0 and fill then
                        fill(items)
                    end
                end
            elseif showPEOnly then
                if #ctx.selectedPEs > 0 then
                    local pe = ctx.selectedPEs[1]
                    local peName = pe.Name
                    if #ctx.selectedPEs > 1 then
                        peName = peName .. " (+" .. (#ctx.selectedPEs - 1) .. ")"
                    end
                    UI.NameLabel.Text = peName
                    local allEn, allDis = true, true
                    for _, pe2 in ipairs(ctx.selectedPEs) do
                        if pe2.Enabled then
                            allDis = false
                        else
                            allEn = false
                        end
                    end
                    if allEn or allDis then
                        UI.EnabledIcon.Visible = allEn
                        UI.StatusDot.BackgroundColor3 = allEn and Th.Green or Th.DarkGold
                        setToggleState(UI.ToggleEnableButton, allEn, Th)
                    else
                        syncEnableToggle()
                    end

                    local function getPECommon(attr, default)
                        local f = ctx.selectedPEs[1]:GetAttribute(attr)
                        if f == nil then
                            f = default
                        end
                        for i = 2, #ctx.selectedPEs do
                            local v = ctx.selectedPEs[i]:GetAttribute(attr)
                            if v == nil then
                                v = default
                            end
                            if v ~= f then
                                return "-"
                            end
                        end
                        return f
                    end
                    local function fmtPE(v)
                        if v == nil or v == "-" then
                            return "-"
                        end
                        if typeof(v) == "number" then
                            return string.format("%.4g", v)
                        end
                        return tostring(v)
                    end
                    UI.EmitBox.Text = fmtPE(getPECommon("EmitCount", 1))
                    UI.DurationBox.Text = fmtPE(getPECommon("EmitDuration", 0))
                    UI.DelayBox.Text = fmtPE(getPECommon("EmitDelay", 0))
                    populate.populatePEs(ctx.selectedPEs)
                    -- The Trail section shows whenever a Trail is selected, so it is
                    -- filled too.
                    if #ctx.selectedTrails > 0 then
                        populate.populateTrails(ctx.selectedTrails)
                    end
                    if #ctx.selectedBeamNatives > 0 and populate.populateBeamNatives then
                        populate.populateBeamNatives(ctx.selectedBeamNatives)
                    end
                elseif #ctx.selectedBeamNatives > 0 and #ctx.selectedTrails == 0 then
                    local bn = ctx.selectedBeamNatives[1]
                    local bnName = bn.Name
                    if #ctx.selectedBeamNatives > 1 then
                        bnName = bnName .. " (+" .. (#ctx.selectedBeamNatives - 1) .. ")"
                    end
                    UI.NameLabel.Text = bnName
                    local allEn, allDis = true, true
                    for _, b2 in ipairs(ctx.selectedBeamNatives) do
                        if b2.Enabled then
                            allDis = false
                        else
                            allEn = false
                        end
                    end
                    if allEn or allDis then
                        UI.EnabledIcon.Visible = allEn
                        UI.StatusDot.BackgroundColor3 = allEn and Th.Green or Th.DarkGold
                        setToggleState(UI.ToggleEnableButton, allEn, Th)
                    else
                        syncEnableToggle()
                    end
                    local function getBNCommon(attr, default)
                        local f = ctx.selectedBeamNatives[1]:GetAttribute(attr)
                        if f == nil then
                            f = default
                        end
                        for i = 2, #ctx.selectedBeamNatives do
                            local v2 = ctx.selectedBeamNatives[i]:GetAttribute(attr)
                            if v2 == nil then
                                v2 = default
                            end
                            if v2 ~= f then
                                return "-"
                            end
                        end
                        return f
                    end
                    local function fmtBN(v)
                        if v == nil or v == "-" then
                            return "-"
                        end
                        if typeof(v) == "number" then
                            return string.format("%.4g", v)
                        end
                        return tostring(v)
                    end
                    if UI.DurationBox then
                        UI.DurationBox.Text = fmtBN(getBNCommon("EmitDuration", 0))
                    end
                    if UI.DelayBox then
                        UI.DelayBox.Text = fmtBN(getBNCommon("EmitDelay", 0))
                    end
                    if populate.populateBeamNatives then
                        populate.populateBeamNatives(ctx.selectedBeamNatives)
                    end
                elseif #ctx.selectedTrails > 0 then
                    -- An older Trail without EmitDuration / EmitDelay gets them once: its
                    -- Lifetime (as text, for the range) and 0.
                    for _, trail in ipairs(ctx.selectedTrails) do
                        if trail:GetAttribute("EmitDuration") == nil then
                            trail:SetAttribute("EmitDuration", tostring(trail.Lifetime))
                        end
                        if trail:GetAttribute("EmitDelay") == nil then
                            trail:SetAttribute("EmitDelay", 0)
                        end
                    end
                    local trail = ctx.selectedTrails[1]
                    local tName = trail.Name
                    if #ctx.selectedTrails > 1 then
                        tName = tName .. " (+" .. (#ctx.selectedTrails - 1) .. ")"
                    end
                    UI.NameLabel.Text = tName
                    local allEn, allDis = true, true
                    for _, tr2 in ipairs(ctx.selectedTrails) do
                        if tr2.Enabled then
                            allDis = false
                        else
                            allEn = false
                        end
                    end
                    if allEn or allDis then
                        UI.EnabledIcon.Visible = allEn
                        UI.StatusDot.BackgroundColor3 = allEn and Th.Green or Th.DarkGold
                        setToggleState(UI.ToggleEnableButton, allEn, Th)
                    else
                        syncEnableToggle()
                    end
                    local function getTrailCommon(attr, default)
                        local f = ctx.selectedTrails[1]:GetAttribute(attr)
                        if f == nil then
                            f = default
                        end
                        for i = 2, #ctx.selectedTrails do
                            local v2 = ctx.selectedTrails[i]:GetAttribute(attr)
                            if v2 == nil then
                                v2 = default
                            end
                            if v2 ~= f then
                                return "-"
                            end
                        end
                        return f
                    end
                    local function fmtTr(v)
                        if v == nil or v == "-" then
                            return "-"
                        end
                        if typeof(v) == "number" then
                            return string.format("%.4g", v)
                        end
                        return tostring(v)
                    end
                    UI.DurationBox.Text = fmtTr(getTrailCommon("EmitDuration", 0))
                    UI.DelayBox.Text = fmtTr(getTrailCommon("EmitDelay", 0))
                    populate.populateTrails(ctx.selectedTrails)
                end
            end
            if ctx._refreshEmitCode then
                ctx._refreshEmitCode()
            end
        end)

        -- Fills every selected type again (after a Randomizer, Clipboard or Explorer
        -- write).
        local function repopulateSelected()
            for _, entry in ipairs(SECTIONS) do
                local items = ctx[entry.key]
                local fill = populate[entry.populate]
                if not entry.native and #items > 0 and fill then
                    fill(items)
                end
            end
        end
        -- One pending flag per type, so one type's refresh never drops another's.
        local _configSyncPending, _peSyncPending, _trailSyncPending, _beamNativeSyncPending = false, false, false, false
        local graphEditor = ctx.graphEditor
        local colorGradientEditor = ctx.colorGradientEditor
        local colorPicker = ctx.colorPicker
        local function editorsOpen()
            return (graphEditor and graphEditor:IsOpen())
                or (colorGradientEditor and colorGradientEditor:IsOpen())
                or (colorPicker and colorPicker:IsOpen())
        end
        local _emitSyncPending = false
        local _emitTimingAttrs = { EmitCount = true, EmitDelay = true, EmitDuration = true }
        for i, item in ipairs(transformed) do
            local config = TypeRegistry.getConfig(item)
            if config then
                Connections["AttrSync_" .. i] = config.AttributeChanged:Connect(function(attrName)
                    -- Engine bookkeeping (Enabled windows, _emitGen ...) must not rebuild
                    -- the panel or reset sliders.
                    if EngineAttr.isEngineWrite(config, attrName) then
                        if attrName == "Enabled" then
                            syncEnableToggle()
                        end
                        return
                    end
                    if _configSyncPending or editorsOpen() then
                        return
                    end
                    _configSyncPending = true
                    task.defer(function()
                        _configSyncPending = false
                        repopulateSelected()
                        if attrName == "Enabled" then
                            syncEnableToggle()
                        end
                        if refreshSnapshots and not isToolPreviewing() then
                            refreshSnapshots()
                        end
                        if ctx._refreshOpt then
                            ctx._refreshOpt()
                        end
                    end)
                end)
            end
            Connections["AttrSync_Item_" .. i] = item.AttributeChanged:Connect(function(attrName)
                if EngineAttr.isEngineWrite(item, attrName) then
                    if attrName == "AnimateLoop" then
                        syncEnableToggle()
                    end
                    return
                end
                -- EmitMode (the Type row) rides along: an undo or a paste must reach the
                -- row.
                if attrName == "AnimateLoop" or attrName == "EmissionMode" or attrName == "EmitMode" then
                    -- The mode, Loop and Enabled rows and the HUD toggle all follow
                    -- these; every type's fill recomputes them, screen types included.
                    syncEnableToggle()
                    if not _configSyncPending then
                        _configSyncPending = true
                        task.defer(function()
                            _configSyncPending = false
                            repopulateSelected()
                        end)
                    end
                    return
                end
                if not _emitTimingAttrs[attrName] or _emitSyncPending then
                    return
                end
                _emitSyncPending = true
                task.defer(function()
                    _emitSyncPending = false
                    -- Randomizer and Clipboard writes refresh the emit boxes here.
                    local function getCommon(attr)
                        if #transformed == 0 then
                            return nil
                        end
                        local f = transformed[1]:GetAttribute(attr)
                        for k = 2, #transformed do
                            if transformed[k]:GetAttribute(attr) ~= f then
                                return "-"
                            end
                        end
                        return f
                    end
                    local function fmt(v)
                        if v == nil or v == "-" then
                            return "-"
                        end
                        if typeof(v) == "number" then
                            return string.format("%.4g", v)
                        end
                        return tostring(v)
                    end
                    UI.EmitBox.Text = fmt(getCommon("EmitCount"))
                    UI.DurationBox.Text = fmt(getCommon("EmitDuration"))
                    UI.DelayBox.Text = fmt(getCommon("EmitDelay"))
                    if ctx._refreshOpt then
                        ctx._refreshOpt()
                    end
                end)
            end)
        end
        -- Changed fires for native properties, not for attributes, so writes by the
        -- Randomizer, Clipboard or Shifter come through AttributeChanged. The type fills
        -- do not touch the shared emit boxes (EmitBox, DurationBox, DelayBox): these
        -- refresh them.
        local function _refreshEmitForPEs()
            if #ctx.selectedPEs == 0 or #ctx.currentTransformed > 0 then
                return
            end
            local function getPECommon(attr, default)
                local f = ctx.selectedPEs[1]:GetAttribute(attr)
                if f == nil then
                    f = default
                end
                for k = 2, #ctx.selectedPEs do
                    local v = ctx.selectedPEs[k]:GetAttribute(attr)
                    if v == nil then
                        v = default
                    end
                    if v ~= f then
                        return "-"
                    end
                end
                return f
            end
            local function fmt(v)
                if v == nil or v == "-" then
                    return "-"
                end
                if typeof(v) == "number" then
                    return string.format("%.4g", v)
                end
                return tostring(v)
            end
            if UI.EmitBox then
                UI.EmitBox.Text = fmt(getPECommon("EmitCount", 1))
            end
            if UI.DurationBox then
                UI.DurationBox.Text = fmt(getPECommon("EmitDuration", 0))
            end
            if UI.DelayBox then
                UI.DelayBox.Text = fmt(getPECommon("EmitDelay", 0))
            end
        end
        local function _refreshEmitForTrails()
            if #ctx.selectedTrails == 0 or #ctx.currentTransformed > 0 or #ctx.selectedPEs > 0 then
                return
            end
            local function getTrailCommon(attr, default)
                local f = ctx.selectedTrails[1]:GetAttribute(attr)
                if f == nil then
                    f = default
                end
                for k = 2, #ctx.selectedTrails do
                    local v2 = ctx.selectedTrails[k]:GetAttribute(attr)
                    if v2 == nil then
                        v2 = default
                    end
                    if v2 ~= f then
                        return "-"
                    end
                end
                return f
            end
            local function fmt(v)
                if v == nil or v == "-" then
                    return "-"
                end
                if typeof(v) == "number" then
                    return string.format("%.4g", v)
                end
                return tostring(v)
            end
            if UI.DurationBox then
                UI.DurationBox.Text = fmt(getTrailCommon("EmitDuration", 0))
            end
            if UI.DelayBox then
                UI.DelayBox.Text = fmt(getTrailCommon("EmitDelay", 0))
            end
        end
        local function guardedAttrRefresh(inst, refresh)
            return function(attrName)
                if EngineAttr.isEngineWrite(inst, attrName) then
                    return
                end
                refresh()
            end
        end
        local function _refreshPESelection()
            if _peSyncPending or editorsOpen() then
                return
            end
            _peSyncPending = true
            task.defer(function()
                _peSyncPending = false
                if #ctx.selectedPEs > 0 then
                    populate.populatePEs(ctx.selectedPEs)
                end
                _refreshEmitForPEs()
                if refreshSnapshots and not isToolPreviewing() then
                    refreshSnapshots()
                end
                if ctx._refreshOpt then
                    ctx._refreshOpt()
                end
            end)
        end
        local function _refreshTrailSelection()
            if _trailSyncPending or editorsOpen() then
                return
            end
            _trailSyncPending = true
            task.defer(function()
                _trailSyncPending = false
                if #ctx.selectedTrails > 0 then
                    populate.populateTrails(ctx.selectedTrails)
                end
                _refreshEmitForTrails()
                if refreshSnapshots and not isToolPreviewing() then
                    refreshSnapshots()
                end
                if ctx._refreshOpt then
                    ctx._refreshOpt()
                end
            end)
        end
        local function _refreshEmitForBeamNatives()
            if
                #(ctx.selectedBeamNatives or {}) == 0
                or #ctx.currentTransformed > 0
                or #ctx.selectedPEs > 0
                or #ctx.selectedTrails > 0
            then
                return
            end
            local function getBNCommon(attr, default)
                local f = ctx.selectedBeamNatives[1]:GetAttribute(attr)
                if f == nil then
                    f = default
                end
                for k = 2, #ctx.selectedBeamNatives do
                    local v2 = ctx.selectedBeamNatives[k]:GetAttribute(attr)
                    if v2 == nil then
                        v2 = default
                    end
                    if v2 ~= f then
                        return "-"
                    end
                end
                return f
            end
            local function fmt(v)
                if v == nil or v == "-" then
                    return "-"
                end
                if typeof(v) == "number" then
                    return string.format("%.4g", v)
                end
                return tostring(v)
            end
            if UI.DurationBox then
                UI.DurationBox.Text = fmt(getBNCommon("EmitDuration", 0))
            end
            if UI.DelayBox then
                UI.DelayBox.Text = fmt(getBNCommon("EmitDelay", 0))
            end
        end
        local function _refreshBeamNativeSelection()
            if _beamNativeSyncPending or editorsOpen() then
                return
            end
            _beamNativeSyncPending = true
            task.defer(function()
                _beamNativeSyncPending = false
                if #(ctx.selectedBeamNatives or {}) > 0 and populate.populateBeamNatives then
                    populate.populateBeamNatives(ctx.selectedBeamNatives)
                end
                _refreshEmitForBeamNatives()
                if refreshSnapshots and not isToolPreviewing() then
                    refreshSnapshots()
                end
                if ctx._refreshOpt then
                    ctx._refreshOpt()
                end
            end)
        end
        for i, pe in ipairs(ctx.selectedPEs) do
            Connections["AttrSync_PE_" .. i] = pe.Changed:Connect(function(propName)
                if propName == "Enabled" then
                    syncEnableToggle()
                end
                if EngineAttr.isEngineProp(pe, propName) then
                    return
                end
                _refreshPESelection()
            end)
            Connections["AttrSync_PEAttr_" .. i] =
                pe.AttributeChanged:Connect(guardedAttrRefresh(pe, _refreshPESelection))
        end
        for i, trail in ipairs(ctx.selectedTrails) do
            Connections["AttrSync_Trail_" .. i] = trail.Changed:Connect(function(propName)
                if propName == "Enabled" then
                    syncEnableToggle()
                end
                if EngineAttr.isEngineProp(trail, propName) then
                    return
                end
                _refreshTrailSelection()
            end)
            Connections["AttrSync_TrailAttr_" .. i] =
                trail.AttributeChanged:Connect(guardedAttrRefresh(trail, _refreshTrailSelection))
        end
        -- Changed: native writes (Enabled from Studio's Properties); AttributeChanged:
        -- EmitDuration and EmitDelay.
        for i, beam in ipairs(ctx.selectedBeamNatives or {}) do
            Connections["AttrSync_BN_" .. i] = beam.Changed:Connect(function(propName)
                if propName == "Enabled" then
                    syncEnableToggle()
                end
                if EngineAttr.isEngineProp(beam, propName) then
                    return
                end
                _refreshBeamNativeSelection()
            end)
            Connections["AttrSync_BNAttr_" .. i] =
                beam.AttributeChanged:Connect(guardedAttrRefresh(beam, _refreshBeamNativeSelection))
        end

        local function connectAttrBox(box, attr, key)
            Connections["Sel_" .. key] = box.FocusLost:Connect(function()
                if box.Text == "-" then
                    return
                end
                local n = tonumber(box.Text)
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Edit " .. attr)
                if n then
                    if attr == "EmitDelay" and n < 0 then
                        n = 0
                        box.Text = "0"
                    end
                    for _, v in ipairs(ctx.currentTransformed) do
                        if v:GetAttribute("IsEmitter") then
                            v:SetAttribute(attr, n)
                        end
                    end
                    for _, pe2 in ipairs(ctx.selectedPEs) do
                        pe2:SetAttribute(attr, n)
                    end
                end
                -- A Trail's EmitDuration is text: "5,2" is a range.
                if #ctx.selectedTrails > 0 then
                    if attr == "EmitDuration" then
                        local text = box.Text:match("^%s*(.-)%s*$")
                        for _, trail in ipairs(ctx.selectedTrails) do
                            trail:SetAttribute("EmitDuration", text)
                        end
                        if UI.Trail and UI.Trail.Duration and UI.Trail.Duration.input then
                            UI.Trail.Duration.input.Text = text
                        end
                    elseif n then
                        for _, trail in ipairs(ctx.selectedTrails) do
                            trail:SetAttribute(attr, n)
                        end
                    end
                end
                -- A plain Beam's are numbers.
                if n and #ctx.selectedBeamNatives > 0 then
                    for _, beam in ipairs(ctx.selectedBeamNatives) do
                        beam:SetAttribute(attr, n)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Edit " .. attr)
                if refreshSnapshots then
                    task.defer(refreshSnapshots)
                end
            end)
        end
        connectAttrBox(UI.EmitBox, "EmitCount", "EC")
        connectAttrBox(UI.DurationBox, "EmitDuration", "ED")
        connectAttrBox(UI.DelayBox, "EmitDelay", "EDL")

        -- The raw selection: items of the first format (Factors or BakedFactors, no
        -- Transformed) need Fix too.
        local fixItems = { table.unpack(selected) }
        task.defer(function()
            if updateFixBanner then
                updateFixBanner(fixItems)
            end
        end)
        task.defer(refreshSnapshots or takeSnapshots)
        if deps.refreshClipShifterFilter then
            task.defer(deps.refreshClipShifterFilter)
        end
        if ctx.MotionPreview then
            task.defer(ctx.MotionPreview.refresh)
        end
        if ctx.ForceGizmo then
            task.defer(ctx.ForceGizmo.refresh)
        end
    end
end
