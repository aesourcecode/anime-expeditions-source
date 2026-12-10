--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EventsPopulate: fills the Events section from the selected items' event configs.
    Values the selection disagrees on show as mixed (a striped toggle, "~").
      EventsPopulate.populate(typeRefs, items, helpers)
]]

local EventsSchema = require(script.Parent.Parent.Modules.Part.EventsSchema)
local HitFilter = require(script.Parent.Parent.Modules.Part.HitFilter)
local Constants = require(script.Parent.Parent.Modules.UIBuilder.Constants)
local T = Constants.T

local EventsPopulate = {}

local function getCommon(items, fn)
    local first
    local mixed = false
    for i, it in ipairs(items) do
        local v = fn(it)
        if i == 1 then
            first = v
        elseif v ~= first then
            mixed = true
            break
        end
    end
    return first, mixed
end

local function pathOf(inst)
    if not inst then
        return ""
    end
    local ok, name = pcall(function()
        return inst:GetFullName()
    end)
    return ok and name or tostring(inst)
end

local function readEventState(item, eventName)
    local cfg = EventsSchema.readEvent(item, eventName)
    if not cfg then
        return {
            Enabled = false,
            EmitMode = "AtPosition",
            ScriptEnabled = false,
            ChainDepthLimit = 4,
            EmitTarget = nil,
            ImportedUntrusted = false,
            Collision = "Off",
            Bounciness = 0.7,
            Friction = 0.2,
            Spin = 0.5
        }
    end
    local et = cfg:FindFirstChild("EmitTarget")
    return {
        Enabled = cfg:GetAttribute("Enabled") == true,
        EmitMode = cfg:GetAttribute("EmitMode") or "AtPosition",
        ScriptEnabled = cfg:GetAttribute("ScriptEnabled") == true,
        ChainDepthLimit = cfg:GetAttribute("ChainDepthLimit") or 4,
        EmitTarget = et and et:IsA("ObjectValue") and et.Value or nil,
        ImportedUntrusted = cfg:GetAttribute("ImportedUntrusted") == true,
        Collision = cfg:GetAttribute("Collision") or "Off",
        Bounciness = cfg:GetAttribute("Bounciness") or 0.7,
        Friction = cfg:GetAttribute("Friction") or 0.2,
        Spin = cfg:GetAttribute("Spin") or 0.5,
        HitCheckInterval = cfg:GetAttribute("HitCheckInterval") or 0
    }
end

local function setToggleSafe(helpers, toggle, value, mixed)
    if not toggle or not helpers then
        return
    end
    if mixed then
        helpers.setToggleMixed(toggle)
    else
        helpers.setToggleState(toggle, value == true)
    end
end

local function populateEventBlock(eventRefs, items, eventName, helpers)
    if not eventRefs then
        return
    end
    local en, enMix = getCommon(items, function(it)
        return readEventState(it, eventName).Enabled
    end)
    if eventRefs.toggle then
        setToggleSafe(helpers, eventRefs.toggle, en, enMix)
    end
    -- An untrusted event shows its rows even when off, so Trust and Edit Script can be
    -- reached.
    local ut, utMix = getCommon(items, function(it)
        return readEventState(it, eventName).ImportedUntrusted
    end)
    local anyUntrusted = (ut == true) or utMix

    -- Shown when every item has the event on, or any item's is untrusted.
    if eventRefs.fields then
        eventRefs.fields.Visible = anyUntrusted or ((not enMix) and (en == true))
    end

    if eventRefs.UntrustedBadge then
        eventRefs.UntrustedBadge.Visible = anyUntrusted
    end
    if eventRefs.TrustScript then
        eventRefs.TrustScript.Visible = anyUntrusted
    end

    -- Filled even while hidden, so turning the event on shows this selection's values
    -- (schema defaults for items without a config).

    local mode, modeMix = getCommon(items, function(it)
        return readEventState(it, eventName).EmitMode
    end)
    if eventRefs.EmitMode and eventRefs.EmitMode.dropdown then
        eventRefs.EmitMode.dropdown.Text = modeMix and "~" or (mode or "AtPosition")
    end

    local se, seMix = getCommon(items, function(it)
        return readEventState(it, eventName).ScriptEnabled
    end)
    if eventRefs.ScriptEnabled and eventRefs.ScriptEnabled.toggle then
        setToggleSafe(helpers, eventRefs.ScriptEnabled.toggle, se, seMix)
    end

    local depth, depthMix = getCommon(items, function(it)
        return readEventState(it, eventName).ChainDepthLimit
    end)
    if eventRefs.ChainDepth and eventRefs.ChainDepth.input then
        eventRefs.ChainDepth.input.Text = depthMix and "~" or tostring(depth or 4)
    end

    -- Collision exists on OnHit only. The physics rows show only for "Bounce": Kill and
    -- Stop use none of them.
    local activeCollisionMode = nil
    if eventRefs.Collision and eventRefs.Collision.dropdown then
        local col, colMix = getCommon(items, function(it)
            return readEventState(it, eventName).Collision
        end)
        eventRefs.Collision.dropdown.Text = colMix and "~" or (col or "Off")
        activeCollisionMode = (not colMix) and col or nil
    end
    local physicsVisible = activeCollisionMode == "Bounce"
    local function setPhysicsRow(refsField, valueKey)
        local bundle = eventRefs[refsField]
        if not bundle or not bundle.input then
            return
        end
        if bundle.row then
            bundle.row.Visible = physicsVisible
        end
        local v, mix = getCommon(items, function(it)
            return readEventState(it, eventName)[valueKey]
        end)
        bundle.input.Text = mix and "~" or tostring(v)
    end
    setPhysicsRow("Bounciness", "Bounciness")
    setPhysicsRow("Friction", "Friction")
    setPhysicsRow("SpinAttr", "Spin")

    -- Shown with every OnHit row: the ray throttle does not depend on Collision.
    if eventRefs.HitCheckInterval and eventRefs.HitCheckInterval.input then
        eventRefs.HitCheckInterval.row.Visible = true
        local v, mix = getCommon(items, function(it)
            return readEventState(it, eventName).HitCheckInterval
        end)
        eventRefs.HitCheckInterval.input.Text = mix and "~" or tostring(v or 0)
    end

    local et, etMix = getCommon(items, function(it)
        return readEventState(it, eventName).EmitTarget
    end)
    -- Mixed "~" muted, a target by FullName bright, "(none)" muted.
    if eventRefs.EmitTarget and eventRefs.EmitTarget.label then
        local lbl = eventRefs.EmitTarget.label
        if etMix then
            lbl.Text = "~"
            lbl.TextColor3 = T.MutedGold
        elseif et then
            lbl.Text = pathOf(et)
            lbl.TextColor3 = T.BrightGold
        else
            lbl.Text = "(none)"
            lbl.TextColor3 = T.MutedGold
        end
    end

    if eventRefs.ModeHint then
        eventRefs.ModeHint.Text = (not modeMix and EventsSchema.EMIT_MODE_HINTS[mode]) or ""
    end
    -- The picked target cannot spawn at an event origin (it emits in place instead).
    if eventRefs.ModeBadge then
        local reason = nil
        if not etMix and et and not modeMix and mode ~= "AtTarget" then
            reason = EventsSchema.emitCapabilityReason(et)
        end
        eventRefs.ModeBadge.Visible = reason ~= nil
        eventRefs.ModeBadge.Text = reason and ("Emits in place: " .. reason .. ".") or ""
    end
    -- Once the event is on: "On Death -> Sparks · AtPosition · script".
    if eventRefs.headerLabel then
        local base = eventRefs.baseLabel or eventName
        local summary = base
        if en == true and not enMix then
            local parts = {}
            if not etMix and et then
                table.insert(parts, et.Name)
            end
            if not modeMix and mode then
                table.insert(parts, mode)
            end
            if se == true and not seMix then
                table.insert(parts, "script")
            end
            if #parts > 0 then
                summary = base .. " \u{2192} " .. table.concat(parts, " \u{00B7} ")
            end
        end
        eventRefs.headerLabel.Text = summary
    end
end

-- "Group: X, N excludes", "(none)", or "~" when the selection disagrees. Also fills the
-- Reactor section's Hit Filter row (PopulateReactor).
local function populateHitFilter(hitFilter, items)
    if not hitFilter or not hitFilter.label then
        return
    end
    local lbl = hitFilter.label
    local group, groupMix = getCommon(items, function(it)
        local g = HitFilter.read(it)
        return g
    end)
    local count, countMix = getCommon(items, function(it)
        local _, excludes = HitFilter.read(it)
        return #excludes
    end)
    if groupMix or countMix then
        lbl.Text = "~"
        lbl.TextColor3 = T.MutedGold
        return
    end
    local parts = {}
    if group and group ~= "" then
        table.insert(parts, "Group: " .. group)
    end
    if (count or 0) > 0 then
        table.insert(parts, tostring(count) .. " excludes")
    end
    if #parts == 0 then
        lbl.Text = "(none)"
        lbl.TextColor3 = T.MutedGold
    else
        lbl.Text = table.concat(parts, ", ")
        lbl.TextColor3 = T.BrightGold
    end
end

-- - `helpers` must be Populate/init's { setToggleState, setToggleMixed }, which carry the
--   Theme:
-- - raw ctx.util lacks it and the toggles draw wrong.
function EventsPopulate.populate(typeRefs, items, helpers)
    if not typeRefs or not typeRefs.Events or #items == 0 then
        return
    end
    populateHitFilter(typeRefs.Events._HitFilter, items)
    for _, eventName in ipairs(EventsSchema.EVENT_NAMES) do
        populateEventBlock(typeRefs.Events[eventName], items, eventName, helpers)
    end
end

EventsPopulate.populateHitFilter = populateHitFilter

return EventsPopulate
