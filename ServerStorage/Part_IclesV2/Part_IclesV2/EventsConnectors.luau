--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EventsConnectors: wires the Events section to each item's EventsSchema config tree.
      wire(ctx, typeName, getItems): every event block of a type (toggle, EmitTarget, EmitMode,
        Collision, ScriptEnabled, Edit Script, ChainDepth, Trust, Reset) and its Hit Filter row
      wireHitFilter(ctx, connectionKey, hitFilter, getItems): one Hit Filter row
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local EventsSchema = require(script.Parent.Modules.Part.EventsSchema)
local Log = require(script.Parent.Modules.Part.Log)

local EventsConnectors = {}

local function setToggleAttr(toggle, on)
    if not toggle then
        return
    end
    pcall(function()
        toggle:SetAttribute("IsOn", on == true)
    end)
end

local function setDropdownText(ref, text)
    if ref and ref.dropdown then
        ref.dropdown.Text = text or ""
    end
end

-- Writes the picked Instance into the event config's EmitTarget ObjectValue.
local function openEmitPicker(ctx, snapshot, eventName)
    local panel = ctx.configPanel
    if not panel or not panel.openInstancePicker then
        return
    end
    if ctx.Selection then
        ctx.Selection:Set({})
    end
    panel.openInstancePicker({
        title = "Set " .. eventName .. " Emit Target",
        label = "Select an instance in Studio:",
        validate = function(picked)
            -- Transformed items, native PEs and Trails, Folders, and containers holding
            -- any of those: the runtime walks a container's children.
            if picked:IsA("Folder") then
                return true
            end
            if picked:IsA("ParticleEmitter") or picked:IsA("Trail") then
                return true
            end
            if picked:GetAttribute("Transformed") then
                return true
            end
            if picked:IsA("Attachment") or picked:IsA("BasePart") or picked:IsA("Model") then
                return true
            end
            return false,
                "Pick a Part-Icle, raw ParticleEmitter / Trail, Folder, or container (Attachment / Part / Model)"
        end,
        allowClear = true,
        onClear = function()
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Clear " .. eventName .. " EmitTarget")
            for _, item in ipairs(snapshot) do
                local cfg = EventsSchema.readEvent(item, eventName)
                if cfg then
                    local et = cfg:FindFirstChild("EmitTarget")
                    if et and et:IsA("ObjectValue") then
                        et.Value = nil
                    end
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Clear " .. eventName .. " EmitTarget")
            if ctx.Selection then
                task.defer(function()
                    ctx.Selection:Set(snapshot)
                end)
            end
        end,
        onCancel = function()
            if ctx.Selection then
                task.defer(function()
                    ctx.Selection:Set(snapshot)
                end)
            end
        end,
        onSet = function(picked)
            if not picked then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. eventName .. " EmitTarget")
            for _, item in ipairs(snapshot) do
                local cfg = EventsSchema.readEvent(item, eventName)
                if not cfg then
                    -- The pick can come before the event is enabled.
                    cfg = EventsSchema.ensureEvent(item, eventName)
                end
                if cfg then
                    local et = cfg:FindFirstChild("EmitTarget")
                    if et and et:IsA("ObjectValue") then
                        et.Value = picked
                    end
                end
            end
            -- Re-picking the same target flushes clones pooled from its old settings.
            pcall(function()
                require(script.Parent.Modules.Part.Pool).bumpGen(picked)
            end)
            ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. eventName .. " EmitTarget")
            if ctx.Selection then
                task.defer(function()
                    ctx.Selection:Set(snapshot)
                end)
            end
        end
    })
end

local function clampDepth(v)
    v = tonumber(v)
    if not v then
        return nil
    end
    return math.clamp(math.floor(v), 1, 32)
end

local function wireEventBlock(ctx, typeName, eventName, eventRefs, getItems)
    if not eventRefs then
        return
    end
    local Connections = ctx.Connections
    -- Every type has the same event names, so the key needs the type or one type's wiring
    -- would disconnect another's.
    local connKey = function(suffix)
        return "EV_" .. typeName .. "_" .. eventName .. "_" .. suffix
    end

    -- The Trust row shows for an untrusted event or an enabled one, the same rule as
    -- Populate.
    local function refreshUntrustedRow(items, on)
        local stillUntrusted = false
        for _, item in ipairs(items) do
            local cfg = EventsSchema.readEvent(item, eventName)
            if cfg and cfg:GetAttribute("ImportedUntrusted") == true then
                stillUntrusted = true
                break
            end
        end
        if eventRefs.fields then
            eventRefs.fields.Visible = stillUntrusted or (on == true)
        end
        if eventRefs.UntrustedBadge then
            eventRefs.UntrustedBadge.Visible = stillUntrusted
        end
        if eventRefs.TrustScript then
            eventRefs.TrustScript.Visible = stillUntrusted
        end
    end

    -- Populate writes the header summary, hint and badge; re-run after edits that change
    -- them.
    local function repopulate()
        task.defer(function()
            if ctx.SelectionHandler then
                ctx.SelectionHandler(ctx.Selection:Get(), true)
            end
        end)
    end

    if eventRefs.toggle then
        Connections[connKey("Toggle")] = eventRefs.toggle.Activated:Connect(function()
            task.defer(function()
                local on = eventRefs.toggle:GetAttribute("IsOn") == true
                -- The toggle has already flipped IsOn; the config is made on first
                -- enable.
                local items = getItems()
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. eventName)
                for _, item in ipairs(items) do
                    EventsSchema.setEnabled(item, eventName, on)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. eventName)
                refreshUntrustedRow(items, on)
                repopulate()
            end)
        end)
    end

    if eventRefs.EmitTarget and eventRefs.EmitTarget.dotsBtn then
        Connections[connKey("EmitTargetPick")] = eventRefs.EmitTarget.dotsBtn.Activated:Connect(function()
            local snapshot = {}
            for _, it in ipairs(getItems()) do
                table.insert(snapshot, it)
            end
            openEmitPicker(ctx, snapshot, eventName)
        end)
    end

    if eventRefs.EmitMode and eventRefs.EmitMode.setOnChanged then
        eventRefs.EmitMode.setOnChanged(function()
            task.defer(function()
                local text = eventRefs.EmitMode.dropdown and eventRefs.EmitMode.dropdown.Text
                if not text or text == "" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. eventName .. " EmitMode")
                for _, item in ipairs(getItems()) do
                    local cfg = EventsSchema.readEvent(item, eventName)
                    if cfg then
                        cfg:SetAttribute("EmitMode", text)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. eventName .. " EmitMode")
                if eventRefs.ModeHint then
                    eventRefs.ModeHint.Text = EventsSchema.EMIT_MODE_HINTS[text] or ""
                end
                repopulate()
            end)
        end)
    end

    -- OnHit only. EventsSchema.sanitize snaps the value to its allowed list on read.
    if eventRefs.Collision and eventRefs.Collision.setOnChanged then
        eventRefs.Collision.setOnChanged(function()
            task.defer(function()
                local text = eventRefs.Collision.dropdown and eventRefs.Collision.dropdown.Text
                if not text or text == "" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. eventName .. " Collision")
                for _, item in ipairs(getItems()) do
                    local cfg = EventsSchema.readEvent(item, eventName)
                    if cfg then
                        cfg:SetAttribute("Collision", text)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. eventName .. " Collision")
                -- The physics rows depend on the mode.
                repopulate()
            end)
        end)
    end

    -- OnHit with Collision on: each field writes its clamped number; sanitize clamps
    -- again on load.
    local function wireNumeric(refsField, attrName, lo, hi, default)
        local refsBundle = eventRefs[refsField]
        if not refsBundle or not refsBundle.input then
            return
        end
        Connections[connKey(attrName)] = refsBundle.input.FocusLost:Connect(function()
            local raw = refsBundle.input.Text
            -- "~" (mixed values) left untouched keeps each item's own value.
            if raw == "~" then
                return
            end
            local n = tonumber(raw)
            if n then
                if n < lo then
                    n = lo
                elseif n > hi then
                    n = hi
                end
            else
                n = default
            end
            refsBundle.input.Text = tostring(n)
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. eventName .. " " .. attrName)
            for _, item in ipairs(getItems()) do
                local cfg = EventsSchema.readEvent(item, eventName)
                if cfg then
                    cfg:SetAttribute(attrName, n)
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. eventName .. " " .. attrName)
        end)
    end
    wireNumeric("Bounciness", "Bounciness", 0, 1, 0.7)
    wireNumeric("Friction", "Friction", 0, 1, 0.2)
    wireNumeric("SpinAttr", "Spin", 0, 2, 0.5)
    wireNumeric("HitCheckInterval", "HitCheckInterval", 0, 0.5, 0)

    if eventRefs.ScriptEnabled and eventRefs.ScriptEnabled.toggle then
        Connections[connKey("ScriptEn")] = eventRefs.ScriptEnabled.toggle.Activated:Connect(function()
            task.defer(function()
                local on = eventRefs.ScriptEnabled.toggle:GetAttribute("IsOn") == true
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle " .. eventName .. " Script")
                for _, item in ipairs(getItems()) do
                    local cfg = EventsSchema.readEvent(item, eventName)
                    if cfg then
                        cfg:SetAttribute("ScriptEnabled", on)
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Toggle " .. eventName .. " Script")
                repopulate()
            end)
        end)
    end

    if eventRefs.EditScript then
        Connections[connKey("EditScript")] = eventRefs.EditScript.Activated:Connect(function()
            -- Capped, so a large selection cannot open a flood of tabs.
            for index, item in ipairs(getItems()) do
                if index > 6 then
                    break
                end
                local cfg = EventsSchema.ensureEvent(item, eventName)
                local mod = cfg and cfg:FindFirstChild("Module")
                if mod and mod:IsA("ModuleScript") then
                    task.spawn(function()
                        local ok, err = pcall(function()
                            ScriptEditorService:OpenScriptDocumentAsync(mod)
                        end)
                        if not ok then
                            Log.warn("[Part-Icles] open event script failed: " .. tostring(err))
                        end
                    end)
                end
            end
        end)
    end

    if eventRefs.ChainDepth and eventRefs.ChainDepth.input then
        Connections[connKey("Depth")] = eventRefs.ChainDepth.input.FocusLost:Connect(function()
            local raw = eventRefs.ChainDepth.input.Text
            if raw == "~" then
                return
            end
            local clamped = clampDepth(raw)
            if not clamped then
                eventRefs.ChainDepth.input.Text = "4"
                clamped = 4
            else
                eventRefs.ChainDepth.input.Text = tostring(clamped)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set " .. eventName .. " ChainDepth")
            for _, item in ipairs(getItems()) do
                local cfg = EventsSchema.readEvent(item, eventName)
                if cfg then
                    cfg:SetAttribute("ChainDepthLimit", clamped)
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Set " .. eventName .. " ChainDepth")
        end)
    end

    -- Trust allows the script to run; Enabled stays separate.
    if eventRefs.TrustScript then
        Connections[connKey("Trust")] = eventRefs.TrustScript.Activated:Connect(function()
            local items = getItems()
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Trust " .. eventName)
            for _, item in ipairs(items) do
                EventsSchema.trustEvent(item, eventName)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Trust " .. eventName)
            local on = eventRefs.toggle and eventRefs.toggle:GetAttribute("IsOn") == true
            refreshUntrustedRow(items, on)
        end)
    end

    -- A second click within 2 s confirms.
    if eventRefs.ResetEvent then
        -- The items at the first click: a selection change before the second must not
        -- reset others.
        local armedSnapshot
        Connections[connKey("Reset")] = eventRefs.ResetEvent.Activated:Connect(function()
            local btn = eventRefs.ResetEvent
            if btn:GetAttribute("_resetArmed") and armedSnapshot then
                btn:SetAttribute("_resetArmed", nil)
                btn.Text = "Reset Event"
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Reset " .. eventName)
                for _, item in ipairs(armedSnapshot) do
                    EventsSchema.deleteEvent(item, eventName)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Reset " .. eventName)
                armedSnapshot = nil
                if eventRefs.fields then
                    eventRefs.fields.Visible = false
                end
                if eventRefs.toggle then
                    setToggleAttr(eventRefs.toggle, false)
                end
            else
                armedSnapshot = {}
                for _, it in ipairs(getItems()) do
                    table.insert(armedSnapshot, it)
                end
                btn:SetAttribute("_resetArmed", true)
                btn.Text = "Click again to confirm"
                task.delay(2, function()
                    if btn and btn.Parent and btn:GetAttribute("_resetArmed") then
                        btn:SetAttribute("_resetArmed", nil)
                        btn.Text = "Reset Event"
                        armedSnapshot = nil
                    end
                end)
            end
        end)
    end
end

-- - A Hit Filter row ({ label, dotsBtn }): "..." opens the HitFilterPanel for getItems'
--   items.
-- - Used by the Events section and the Reactor's Advanced group; connectionKey keeps them
--   apart.
function EventsConnectors.wireHitFilter(ctx, connectionKey, hitFilter, getItems)
    if not (hitFilter and hitFilter.dotsBtn) then
        return
    end
    ctx.Connections[connectionKey] = hitFilter.dotsBtn.Activated:Connect(function()
        local snapshot = {}
        for _, it in ipairs(getItems()) do
            table.insert(snapshot, it)
        end
        if not (ctx.HitFilterPanel and ctx.HitFilterPanel.open) then
            return
        end
        ctx.HitFilterPanel.open({
            items = snapshot,
            onClose = function()
                task.defer(function()
                    if ctx.SelectionHandler then
                        ctx.SelectionHandler(ctx.Selection:Get(), true)
                    end
                end)
            end
        })
    end)
end

-- - Wires every event block of a type; a type without an Events section (Trail) is
--   skipped.
function EventsConnectors.wire(ctx, typeName, getItems)
    local typeRefs = ctx.UI and ctx.UI[typeName]
    if not typeRefs or not typeRefs.Events then
        return
    end
    for _, eventName in ipairs(EventsSchema.EVENT_NAMES) do
        wireEventBlock(ctx, typeName, eventName, typeRefs.Events[eventName], getItems)
    end
    EventsConnectors.wireHitFilter(ctx, "EV_" .. typeName .. "_HitFilterPick", typeRefs.Events._HitFilter, getItems)
end

return EventsConnectors
