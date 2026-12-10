--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The Enable toggle's one body, for the toolbar button and the shortcut: EnabledIcon, StatusDot,
    the sections' toggles and Animate mode's timed auto-off. Sets ctx.UI.toggleEnableAll.
]]

return function(ctx, deps)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = deps.UIBuilder
    local TypeRegistry = deps.TypeRegistry
    local Part = deps.Part
    local setToggleState = deps.setToggleState

    local ChangeHistoryService = ctx.ChangeHistoryService

    -- Natives inside a RenderTemplate are here only when selected themselves. Their
    -- Enabled is authored data that clones inherit (_restoreAuthoredEnabled), so it is
    -- written as the HUD boxes do.
    local function applyToggleEnableState(newState)
        local transformed = { table.unpack(ctx.currentTransformed) }
        local pes = { table.unpack(ctx.selectedPEs or {}) }
        local trails = { table.unpack(ctx.selectedTrails or {}) }
        local beamNatives = { table.unpack(ctx.selectedBeamNatives or {}) }
        task.defer(function()
            -- One undo step for the whole toggle.
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle Enable")
            local Th = UIBuilder.Theme
            for _, v in ipairs(transformed) do
                if v:GetAttribute("EmissionMode") == "Animate" then
                    v:SetAttribute("AnimateLoop", newState)
                    if newState and not Part.ActiveAnimates[v] then
                        Part:EmitAnimate(v)
                    end
                    if newState then
                        local dur = v:GetAttribute("EmitDuration") or 0
                        if dur > 0 then
                            -- A newer on/off cycle makes an older scheduled off do
                            -- nothing.
                            local gen = (v:GetAttribute("_autoOffGen") or 0) + 1
                            v:SetAttribute("_autoOffGen", gen)
                            task.delay(dur, function()
                                if
                                    v.Parent
                                    and v:GetAttribute("AnimateLoop")
                                    and v:GetAttribute("_autoOffGen") == gen
                                then
                                    v:SetAttribute("AnimateLoop", false)
                                end
                            end)
                        end
                    end
                else
                    local cfg = TypeRegistry.getConfig(v)
                    if cfg then
                        cfg:SetAttribute("Enabled", newState)
                    end
                end
            end
            for _, pe in ipairs(pes) do
                pe.Enabled = newState
            end
            for _, trail in ipairs(trails) do
                trail.Enabled = newState
            end
            for _, beam in ipairs(beamNatives) do
                beam.Enabled = newState
            end
            for _, k in ipairs({
                "Trail",
                "BeamNative",
                "Part",
                "Beam",
                "PointLight",
                "Sound",
                "Attachment",
                "Model",
                "Blur",
                "Bloom",
                "ColorCorrection",
                "Atmosphere",
                "ImageLabel",
                "PE"
            }) do
                local s = UI[k]
                if s and s.Enabled and s.Enabled.toggle then
                    setToggleState(s.Enabled.toggle, newState, Th)
                end
                if s and s.AnimateLoop and s.AnimateLoop.toggle then
                    setToggleState(s.AnimateLoop.toggle, newState, Th)
                end
            end
            UI.EnabledIcon.Visible = newState
            UI.StatusDot.BackgroundColor3 = newState and Th.Green or Th.DarkGold
            ChangeHistoryService:SetWaypoint("Part-Icles: Toggle Enable")
        end)
    end

    -- Any item on turns all off, else all on; the toolbar's IsOn follows before the
    -- writes.
    UI.toggleEnableAll = function()
        local transformed = ctx.currentTransformed or {}
        local pes = ctx.selectedPEs or {}
        local trails = ctx.selectedTrails or {}
        local beamNatives = ctx.selectedBeamNatives or {}
        if #transformed == 0 and #pes == 0 and #trails == 0 and #beamNatives == 0 then
            return
        end
        local anyOn = false
        for _, v in ipairs(transformed) do
            if v:GetAttribute("EmissionMode") == "Animate" then
                if v:GetAttribute("AnimateLoop") == true then
                    anyOn = true
                    break
                end
            else
                local cfg = TypeRegistry.getConfig(v)
                if cfg and cfg:GetAttribute("Enabled") == true then
                    anyOn = true
                    break
                end
            end
        end
        if not anyOn then
            for _, pe in ipairs(pes) do
                if pe.Enabled then
                    anyOn = true
                    break
                end
            end
        end
        if not anyOn then
            for _, t in ipairs(trails) do
                if t.Enabled then
                    anyOn = true
                    break
                end
            end
        end
        if not anyOn then
            for _, b in ipairs(beamNatives) do
                if b.Enabled then
                    anyOn = true
                    break
                end
            end
        end
        local newState = not anyOn
        pcall(function()
            UI.ToggleEnableButton:SetAttribute("IsOn", newState)
        end)
        applyToggleEnableState(newState)
    end

    -- Clicks go through toggleEnableAll too: a mixed selection shows IsOn false, and the
    -- widget's own flip would turn everything on instead of off.
    if UI.ToggleEnableButton then
        Connections["ToggleEnable"] = UI.ToggleEnableButton.Activated:Connect(function()
            UI.toggleEnableAll()
        end)
    end
end
