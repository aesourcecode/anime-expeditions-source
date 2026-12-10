--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    QOLWiring: the preview snapshots, the Settings panel, the panel toggles and the Blender's Add
    State; wires QOLSearch, QOLPreviews (Size, Time, Hue) and ClipShiftFix.
    (ctx) -> { takeSnapshots, refreshSnapshots, updateFixBanner, refreshClipShifterFilter }
]]

local HueShift = require(script.Parent.Modules.HueShift)

return function(ctx)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UIBuilder = ctx.UIBuilder
    local QOL = ctx.QOL
    local pluginn = ctx.plugin
    local populate = ctx.populate

    local result = {}

    -- Add State for any item with a GraphBlender folder. defaultAttrs: attribute ->
    -- default, used when there is no last state to copy from.
    local function _addBlenderState(item, defaultAttrs)
        local g = item:FindFirstChild("GraphBlender")
        if not g then
            return
        end
        local maxIdx = 0
        local ordered = {}
        local hasAnyMarker = false
        local allMarkedAuto = true
        for _, child in ipairs(g:GetChildren()) do
            if child:IsA("Configuration") then
                local n = tonumber(child.Name) or 0
                if n > maxIdx then
                    maxIdx = n
                end
                local marker = child:GetAttribute("_AutoTime")
                if marker ~= nil then
                    hasAnyMarker = true
                end
                if marker ~= true then
                    allMarkedAuto = false
                end
                table.insert(ordered, { cfg = child, time = child:GetAttribute("Time") or 0 })
            end
        end
        table.sort(ordered, function(a, b)
            return a.time < b.time
        end)
        local redistribute
        if hasAnyMarker then
            redistribute = allMarkedAuto
        else
            redistribute = true
            local n = #ordered
            if n > 1 then
                for i, entry in ipairs(ordered) do
                    if math.abs(entry.time - (i - 1) / (n - 1)) > 0.005 then
                        redistribute = false
                        break
                    end
                end
            end
        end
        local last = ordered[#ordered]
        local newCfg = Instance.new("Configuration")
        newCfg.Name = tostring(maxIdx + 1)
        for attrName, defaultVal in pairs(defaultAttrs) do
            local seedVal = (last and last.cfg:GetAttribute(attrName)) or defaultVal
            newCfg:SetAttribute(attrName, seedVal)
        end
        newCfg:SetAttribute("_AutoTime", true)
        if redistribute then
            local total = #ordered + 1
            for i, entry in ipairs(ordered) do
                entry.cfg:SetAttribute("Time", (i - 1) / (total - 1))
                entry.cfg:SetAttribute("_AutoTime", true)
            end
            newCfg:SetAttribute("Time", 1.0)
        else
            if last and last.time >= 1.0 - 0.001 then
                local prev = ordered[#ordered - 1]
                local prevTime = (prev and prev.time < 1.0 - 0.001) and prev.time or math.max(0, last.time - 0.1)
                last.cfg:SetAttribute("Time", (prevTime + 1.0) / 2)
            end
            newCfg:SetAttribute("Time", 1.0)
        end
        newCfg.Parent = g
        ctx.util.renumberBlenderStates(item)
    end

    if UI.BlenderAddBtn then
        Connections["BlenderAdd"] = UI.BlenderAddBtn.Activated:Connect(function()
            if #ctx.selectedBeams == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Add Blender State")
            for _, b in ipairs(ctx.selectedBeams) do
                _addBlenderState(b, {
                    Transparency = NumberSequence.new(0),
                    Color = ColorSequence.new(Color3.new(1, 1, 1))
                })
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Add Blender State")
            populate.populateBlender(ctx.selectedBeams)
        end)
    end

    if UI.TrailBlenderAddBtn then
        Connections["TrailBlenderAdd"] = UI.TrailBlenderAddBtn.Activated:Connect(function()
            if #ctx.selectedTrailEmitters == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Add Trail Blender State")
            for _, t in ipairs(ctx.selectedTrailEmitters) do
                _addBlenderState(t, {
                    Width = NumberSequence.new(1),
                    Transparency = NumberSequence.new(0),
                    Color = ColorSequence.new(Color3.new(1, 1, 1))
                })
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Add Trail Blender State")
            if populate.populateTrailBlender then
                populate.populateTrailBlender(ctx.selectedTrailEmitters)
            end
        end)
    end

    require(script.Parent.QOLSearch)(ctx, UI, Connections, populate)

    -- Settings
    local AutoEmitDelay = ctx.AutoEmitDelay

    if UI.AutoEmitDelayBox then
        UI.AutoEmitDelayBox.Text = tostring(AutoEmitDelay)
        Connections["AEDelay"] = UI.AutoEmitDelayBox.FocusLost:Connect(function()
            local n = tonumber(UI.AutoEmitDelayBox.Text)
            if n and n >= 0.01 then
                ctx.AutoEmitDelay = n
                pluginn:SetSetting("AutoEmitDelay", n)
            end
        end)
    end

    -- What the AutoEmit Delay counts from: "After" the effect has played (delay, duration
    -- and lifetime), or "Every" that many seconds from emit to emit
    -- (Modules/AutoEmitLoop).
    if UI.AutoEmitModeButton then
        UI.AutoEmitModeButton.Text = ctx.AutoEmitMode
        Connections["AEMode"] = UI.AutoEmitModeButton.Activated:Connect(function()
            ctx.AutoEmitMode = ctx.AutoEmitMode == "Every" and "After" or "Every"
            UI.AutoEmitModeButton.Text = ctx.AutoEmitMode
            pluginn:SetSetting("AutoEmitMode", ctx.AutoEmitMode)
        end)
    end

    -- The box shows a percentage of the base scale (UIBuilder.BASE_UI_SCALE). A value
    -- saved against another base is converted once, so the UI keeps its on-screen size.
    local baseScale = ctx.UIBuilder.BASE_UI_SCALE
    local savedScale = tonumber(pluginn:GetSetting("UIScale"))
    if savedScale and pluginn:GetSetting("UIScaleBase") ~= baseScale then
        savedScale = math.clamp(math.floor(savedScale / baseScale + 0.5), 25, 300)
        pluginn:SetSetting("UIScale", savedScale)
    end
    pluginn:SetSetting("UIScaleBase", baseScale)
    savedScale = savedScale or ctx.UIBuilder.DEFAULT_UI_SCALE_PERCENT
    if UI.UIScale then
        UI.UIScale.Scale = savedScale / 100 * baseScale
    end
    if UI.UIScaleBox then
        UI.UIScaleBox.Text = tostring(savedScale)
        Connections["UIScale"] = UI.UIScaleBox.FocusLost:Connect(function()
            local n = tonumber(UI.UIScaleBox.Text)
            if n and n >= 25 and n <= 300 then
                if UI.UIScale then
                    UI.UIScale.Scale = n / 100 * baseScale
                end
                pluginn:SetSetting("UIScale", n)
            end
        end)
    end

    -- The engine caps live particles at ctx.Part.MAX_ACTIVE_PARTICLES; 50 to 50000, and a
    -- value out of range restores the box.
    local savedCap = tonumber(pluginn:GetSetting("ParticleCap")) or 1000
    if ctx.Part then
        ctx.Part.MAX_ACTIVE_PARTICLES = savedCap
    end
    if UI.ParticleCapBox then
        UI.ParticleCapBox.Text = tostring(savedCap)
        Connections["ParticleCap"] = UI.ParticleCapBox.FocusLost:Connect(function()
            local n = tonumber(UI.ParticleCapBox.Text)
            if n and n >= 50 and n <= 50000 then
                n = math.floor(n)
                if ctx.Part then
                    ctx.Part.MAX_ACTIVE_PARTICLES = n
                end
                pluginn:SetSetting("ParticleCap", n)
                UI.ParticleCapBox.Text = tostring(n)
            else
                UI.ParticleCapBox.Text = tostring((ctx.Part and ctx.Part.MAX_ACTIVE_PARTICLES) or 1000)
            end
        end)
    end

    if UI.ResetLayoutButton and UI.ResetLayout then
        Connections["ResetLayout"] = UI.ResetLayoutButton.Activated:Connect(function()
            -- Previews and modal states end first, or they would outlive the reset.
            if ctx.RandomizerWiring and ctx.RandomizerWiring.cancel then
                pcall(function()
                    ctx.RandomizerWiring.cancel()
                end)
            end
            if ctx.ShortcutsWiring and ctx.ShortcutsWiring.close then
                pcall(function()
                    ctx.ShortcutsWiring.close()
                end)
            end
            if ctx.HitFilterPanel and ctx.HitFilterPanel.close then
                pcall(function()
                    ctx.HitFilterPanel.close()
                end)
            end
            UI.ResetLayout()
        end)
    end

    require(script.Parent.SettingsToggles)(ctx)

    if UI.Toggles and UI.Toggles.emitToggle then
        local savedHud = pluginn:GetSetting("ShowHUD")
        if savedHud == false then
            ctx.hudToggleEnabled = false
        end
        UI.Toggles.set(UI.Toggles.emitToggle, ctx.hudToggleEnabled)
        Connections["HudToggle"] = UI.Toggles.emitToggle.Activated:Connect(function()
            ctx.hudToggleEnabled = not ctx.hudToggleEnabled
            pluginn:SetSetting("ShowHUD", ctx.hudToggleEnabled)
            UI.Toggles.set(UI.Toggles.emitToggle, ctx.hudToggleEnabled)
            if ctx.hudToggleEnabled then
                -- Trails count, so a Trail-only selection shows the panel again.
                local hasItems = #ctx.currentTransformed > 0 or #ctx.selectedPEs > 0 or #(ctx.selectedTrails or {}) > 0
                UI.HUDPanel.Visible = hasItems
            else
                UI.HUDPanel.Visible = false
            end
        end)
        if UI.HUDClose then
            Connections["HudClose"] = UI.HUDClose.Activated:Connect(function()
                ctx.hudToggleEnabled = false
                pluginn:SetSetting("ShowHUD", false)
                UI.HUDPanel.Visible = false
                UI.Toggles.set(UI.Toggles.emitToggle, false)
            end)
        end
    end

    -- Draws the paths of the selected emitters' particles.
    if UI.Toggles and UI.Toggles.motionToggle and ctx.MotionPreview then
        local savedMotion = pluginn:GetSetting("PreviewMotion") == true
        if savedMotion then
            ctx.MotionPreview.setEnabled(true)
        end
        UI.Toggles.set(UI.Toggles.motionToggle, savedMotion)
        -- The toolbar and the ToggleMotionPreview shortcut both call this.
        local function toggleMotion()
            local newState = not ctx.MotionPreview.isEnabled()
            pluginn:SetSetting("PreviewMotion", newState)
            UI.Toggles.set(UI.Toggles.motionToggle, newState)
            ctx.MotionPreview.setEnabled(newState)
        end
        ctx.toggleMotionPreview = toggleMotion
        Connections["MotionToggle"] = UI.Toggles.motionToggle.Activated:Connect(toggleMotion)
    end

    if UI.Toggles and UI.Toggles.propsToggle then
        UI.Toggles.set(UI.Toggles.propsToggle, ctx.propsToggleEnabled)
        -- The toolbar and the ToggleProperties shortcut both call this.
        local function togglePropsVisible()
            ctx.propsToggleEnabled = not ctx.propsToggleEnabled
            UI.Toggles.set(UI.Toggles.propsToggle, ctx.propsToggleEnabled)
            if ctx.propsToggleEnabled then
                -- Trails count, so a Trail-only selection shows the panel again.
                local hasItems = #ctx.currentTransformed > 0 or #ctx.selectedPEs > 0 or #(ctx.selectedTrails or {}) > 0
                UI.PropsPanel.Visible = hasItems
            else
                UI.PropsPanel.Visible = false
            end
        end
        ctx.togglePropsVisible = togglePropsVisible
        Connections["PropsToggle"] = UI.Toggles.propsToggle.Activated:Connect(togglePropsVisible)
        if UI.CloseButton then
            Connections["PropsClose"] = UI.CloseButton.Activated:Connect(function()
                ctx.propsToggleEnabled = false
                UI.PropsPanel.Visible = false
                UI.Toggles.set(UI.Toggles.propsToggle, false)
                -- A picker must not float over the closed panel.
                if ctx.configPanel and ctx.configPanel.closeActive then
                    pcall(function()
                        ctx.configPanel.closeActive()
                    end)
                end
            end)
        end
    end

    -- Preview snapshots

    local snapshots = {}
    local blenderSnapshots = {}
    -- Decal layers and plain Highlights: colours that are not type properties (HueShift
    -- tints).
    local tintSnapshots = {}

    local function takeSnapshots()
        local resizeDesc = UI.ResizeDescToggle and UI.ResizeDescToggle:GetAttribute("IsOn")
        local retimeDesc = UI.RetimeDescToggle and UI.RetimeDescToggle:GetAttribute("IsOn")
        local seeds = { ctx.currentTransformed, ctx.selectedPEs, ctx.selectedTrails, ctx.selectedBeamNatives or {} }
        local items
        items, snapshots, blenderSnapshots =
            QOL.snapshotSelection(seeds, ctx.currentTransformed, resizeDesc or retimeDesc)
        tintSnapshots = HueShift.snapshotTints(items, ctx.selectedHighlightNatives or {})
    end
    result.takeSnapshots = takeSnapshots

    local function restoreSnapshots()
        QOL.restoreSnapshots(snapshots)
        QOL.restoreBlenderSnapshots(blenderSnapshots)
        HueShift.restoreTints(tintSnapshots)
    end

    -- Returns every preview slider to neutral without firing its change callback.
    local function resetToolSliders()
        if UI.HueSetVal then
            UI.HueSetVal(0, true)
        end
        if UI.SatSetVal then
            UI.SatSetVal(0, true)
        end
        if UI.ValSetVal then
            UI.ValSetVal(0, true)
        end
        if UI.ResizeSetVal then
            UI.ResizeSetVal(1, true)
        end
        if UI.RetimeSetVal then
            UI.RetimeSetVal(1, true)
        end
    end

    -- Restores the previews only when a slider is off neutral, then snapshots again.
    local function refreshSnapshots()
        local needRestore = false
        if UI.ResizePanel and UI.ResizePanel.Visible then
            local rv = UI.ResizeGetVal and UI.ResizeGetVal() or 1
            if rv ~= 1 then
                needRestore = true
            end
        end
        if not needRestore and UI.RetimePanel and UI.RetimePanel.Visible then
            local rv = UI.RetimeGetVal and UI.RetimeGetVal() or 1
            if rv ~= 1 then
                needRestore = true
            end
        end
        if not needRestore and UI.HuePanel and UI.HuePanel.Visible then
            local h = UI.HueGetVal and UI.HueGetVal() or 0
            local s = UI.SatGetVal and UI.SatGetVal() or 0
            local v = UI.ValGetVal and UI.ValGetVal() or 0
            if h ~= 0 or s ~= 0 or v ~= 0 then
                needRestore = true
            end
        end
        if needRestore then
            restoreSnapshots()
        end
        takeSnapshots()
        resetToolSliders()
    end
    result.refreshSnapshots = refreshSnapshots
    -- Connectors call this after an edit.
    ctx._refreshSnapshots = refreshSnapshots

    takeSnapshots()

    require(script.Parent.QOLPreviews)(ctx, {
        snapshots = function()
            return snapshots
        end,
        blenderSnapshots = function()
            return blenderSnapshots
        end,
        tintSnapshots = function()
            return tintSnapshots
        end,
        takeSnapshots = takeSnapshots,
        restoreSnapshots = restoreSnapshots
    })

    local initClipShiftFix = require(script.Parent.ClipShiftFix)
    local csfResult = initClipShiftFix(ctx, takeSnapshots)
    result.updateFixBanner = csfResult.updateFixBanner

    -- SelectionHandler, PopulateBlender and PopulateDecals call it.
    result.refreshClipShifterFilter = csfResult.refreshClipShifterFilter

    return result
end
