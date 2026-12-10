--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetEvents  -  the Properties panel's Events section, one per type: a block per event (OnEmit /
    OnDeath / OnDestruction / OnHit), each a header with its enable toggle over its fields:
      Hit Filter: [summary] [...]        (type level; types with OnHit only)
      [Toggle] OnEmit -> Sparks · AtPosition
         description, Emit [instance picker], Mode [AtPosition v] + hint + badge,
         Script [Run Script] [Edit Script], Chain [depth 1..32], [Reset Event]
    The fields hide while the event is off; Populate fills the refs from the selection:
      refs.Events = { _HitFilter = { row, label, dotsBtn },
        OnEmit = { row, toggle, fields, description, headerLabel, baseLabel, EmitTarget = { label, dotsBtn },
          EmitMode = { dropdown, setOnChanged }, ModeHint, ModeBadge, ScriptEnabled = { toggle },
          EditScript, ChainDepth = { input, setVal, getVal }, ResetEvent }, OnDeath = { ... }, ... }
    WidgetEventShapes gives the row shapes; this module decides which rows exist and in what order.
    OnHit is left out where EventsSchema.isValidForTypeName says it means nothing (Beam, PointLight,
    screens, ImageLabel): the section is built once per type, before any item exists.
]]

local W = require(script.Parent.Widgets)
local WidgetEventShapes = require(script.Parent.WidgetEventShapes)
local EventsSchema = require(script.Parent.Parent.Part.EventsSchema)

local WidgetEvents = {}

local EVENT_LABELS = {
    OnEmit = "On Emit",
    OnDeath = "On Death",
    OnDestruction = "On Destruction",
    OnHit = "On Hit"
}
local EVENT_DESCRIPTIONS = {
    OnEmit = "Fires right after a particle clone spawns + enters the Heartbeat loop.",
    OnDeath = "Fires when a particle's lifetime exhausts (each cycle if AnimateLoop=true).",
    OnDestruction = "Fires once just before the visual is destroyed (after PartLife linger).",
    OnHit = "Fires per-frame on a sweep raycast hit between previous and current pose."
}

-- Hit Filter row: summary label + "..." opening the HitFilterPanel. Wired by
-- EventsConnectors.
local function buildHitFilterRow(shapes, parent)
    local row, content = shapes.rowSlot(parent, "Hit Filter")
    row.LayoutOrder = -1
    local label, dotsBtn = shapes.summary(content)
    return { row = row, label = label, dotsBtn = dotsBtn }
end

-- One event block (toggle + fields); returns its refs.
local function buildEventBlock(shapes, parent, eventName, layoutOrder)
    local block = Instance.new("Frame")
    block.Name = eventName .. "Block"
    block.BackgroundTransparency = 1
    block.BorderSizePixel = 0
    block.Size = UDim2.new(1, 0, 0, 0)
    block.AutomaticSize = Enum.AutomaticSize.Y
    block.LayoutOrder = layoutOrder
    block.Parent = parent
    W.addListLayout(block, shapes.gap)

    local refs = {}

    refs.baseLabel = EVENT_LABELS[eventName] or eventName
    refs.headerLabel, refs.toggle = shapes.header(block, refs.baseLabel)
    refs.row = block

    -- Shown while the event is on (Populate).
    local fields = Instance.new("Frame")
    fields.Name = "Fields"
    fields.BackgroundTransparency = 1
    fields.BorderSizePixel = 0
    fields.Size = UDim2.new(1, 0, 0, 0)
    fields.AutomaticSize = Enum.AutomaticSize.Y
    fields.LayoutOrder = 1
    fields.Visible = false
    fields.Parent = block
    W.addListLayout(fields, shapes.gap)
    refs.fields = fields

    -- Shown by Populate while a selected item has ImportedUntrusted. Trust permits
    -- running but does not turn the event on.
    local untrustedBadge =
        shapes.note(fields, "Untrusted  -  review the script, then click Trust before this can run.", true)
    untrustedBadge.LayoutOrder = -1
    untrustedBadge.Visible = false
    refs.UntrustedBadge = untrustedBadge

    local description = shapes.note(fields, EVENT_DESCRIPTIONS[eventName] or "", false)
    description.LayoutOrder = 0
    refs.description = description

    -- The target's FullName and "..." for the instance picker (EventsConnectors).
    local pickerRow, pickerContent = shapes.rowSlot(fields, "Emit")
    pickerRow.LayoutOrder = 1
    local pickerLabel, pickerDots = shapes.picker(pickerContent)
    refs.EmitTarget = { label = pickerLabel, dotsBtn = pickerDots }

    local modeRow, modeContent = shapes.rowSlot(fields, "Mode")
    modeRow.LayoutOrder = 2
    local modeBtn, modeFrame, modeSetOnChanged =
        W.makeDropdown("Mode", modeContent, { "AtPosition", "AtSource", "AtTarget", "AtCFrame" }, "AtPosition")
    modeFrame.Size = UDim2.new(1, 0, 1, 0)
    modeFrame.Position = UDim2.new(0, 0, 0, 0)
    refs.EmitMode = { dropdown = modeBtn, setOnChanged = modeSetOnChanged }

    -- One-line hint for the selected mode + a badge when the picked target cannot honour
    -- it.
    local modeHint = shapes.note(fields, EventsSchema.EMIT_MODE_HINTS.AtPosition or "", false)
    modeHint.LayoutOrder = 3
    refs.ModeHint = modeHint
    local modeBadge = shapes.note(fields, "", true)
    modeBadge.LayoutOrder = 4
    modeBadge.Visible = false
    refs.ModeBadge = modeBadge

    local scriptRow, scriptContent = shapes.rowSlot(fields, "Script")
    scriptRow.LayoutOrder = 5
    local scriptToggle, editButton = shapes.scriptControls(scriptContent)
    refs.ScriptEnabled = { toggle = scriptToggle }
    refs.EditScript = editButton

    local depthRow, depthContent = shapes.rowSlot(fields, "Chain")
    depthRow.LayoutOrder = 6
    refs.ChainDepth = { input = shapes.valueBox(depthContent, "DW", "4", "1..32") }

    -- OnHit only: Collision Off (default) passes through; Kill / Stop / Bounce change the
    -- particle at the hit. OnHit itself is limited to Part / Attachment / Model
    -- (EventsSchema.VALID_PER_TYPE).
    if eventName == "OnHit" then
        local collRow, collContent = shapes.rowSlot(fields, "Collide")
        collRow.LayoutOrder = 7
        local collBtn, collFrame, collSetOnChanged =
            W.makeDropdown("Collide", collContent, { "Off", "Kill", "Stop", "Bounce" }, "Off")
        collFrame.Size = UDim2.new(1, 0, 1, 0)
        collFrame.Position = UDim2.new(0, 0, 0, 0)
        refs.Collision = { dropdown = collBtn, setOnChanged = collSetOnChanged }

        -- Shown only for Bounce (Populate). Bounciness, Friction and Spin: restitution,
        -- tangential damping and an angular impulse coefficient.
        local function makePhysicsRow(label, order, default)
            local row, content = shapes.rowSlot(fields, label)
            row.LayoutOrder = order
            row.Visible = false
            return row, shapes.valueBox(content, label .. "W", tostring(default), nil)
        end
        local bRow, bBox = makePhysicsRow("Bounce%", 8, 0.7)
        local fRow, fBox = makePhysicsRow("Friction", 9, 0.2)
        local sRow, sBox = makePhysicsRow("Spin", 10, 0.5)
        refs.Bounciness = { row = bRow, input = bBox }
        refs.Friction = { row = fRow, input = fBox }
        refs.SpinAttr = { row = sRow, input = sBox }

        -- OnHit's raycast interval, shown whatever the Collision: 0 checks every
        -- Heartbeat; more costs fewer rays but can tunnel between checks. Clamped 0..0.5.
        local hRow, hBox = makePhysicsRow("HitTick", 11, 0)
        hRow.Visible = true
        refs.HitCheckInterval = { row = hRow, input = hBox }
    end

    -- Shown by Populate with ImportedUntrusted; EventsConnectors calls
    -- EventsSchema.trustEvent.
    local trustBtn = shapes.button(fields, "Trust", "Trust Script", "trust")
    trustBtn.LayoutOrder = 12
    trustBtn.Visible = false
    refs.TrustScript = trustBtn

    -- EventsConnectors wires it with a confirm.
    local resetBtn = shapes.button(fields, "Reset", "Reset Event", "reset")
    resetBtn.LayoutOrder = 13
    refs.ResetEvent = resetBtn

    return refs
end

-- Builds the Events section into `scrollParent`; returns the refs the caller keeps as
-- refs.Events. `typeName` decides which event rows show.
function WidgetEvents.buildEventsSection(scrollParent, typeName, layoutOrder)
    local shapes = WidgetEventShapes.current()
    local section, body = W.makeSection(scrollParent, "Events", layoutOrder, true)
    local refs = {}
    -- Type-level hit filter (OnHit, Rocks and Lightning raycasts share it). Above the
    -- event blocks so it stays reachable while OnHit is off.
    if EventsSchema.isValidForTypeName(typeName, "OnHit") then
        refs._HitFilter = buildHitFilterRow(shapes, body)
    end
    local order = 0
    for _, eventName in ipairs(EventsSchema.EVENT_NAMES) do
        if EventsSchema.isValidForTypeName(typeName, eventName) then
            refs[eventName] = buildEventBlock(shapes, body, eventName, order)
            order += 1
        end
    end
    refs._section = section
    refs._body = body
    return refs
end

return WidgetEvents
