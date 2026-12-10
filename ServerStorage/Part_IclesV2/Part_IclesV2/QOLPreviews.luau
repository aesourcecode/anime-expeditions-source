--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    QOLPreviews: the Size (Resize), Time (Retime) and Hue tools: live previews, Apply, Reset.
    Previews stack, each pass built from the snapshot (QOLWiring.takeSnapshots): Size, then Time on
    the resized values (both scale Speed and Acceleration), then Hue. Apply commits one tool and keeps
    the others previewing on the new snapshot; Reset drops one tool's preview.
    A preview is dropped when its tool leaves the screen (its panel closes, or the Re: deck closes,
    minimizes or tidies away); switching the deck's Size and Time tabs keeps both.
    Writes the LIVE selected items (and their Blender states) through QOL.apply* and HueShift.
    store = { snapshots(), blenderSnapshots(), tintSnapshots(), takeSnapshots(), restoreSnapshots() }
    from QOLWiring.
]]

local RunService = game:GetService("RunService")

local HueShift = require(script.Parent.Modules.HueShift)

local PREVIEW_INTERVAL = 0.1

return function(ctx, store)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local QOL = ctx.QOL
    local populate = ctx.populate
    local populateColorInput = ctx.util.populateColorInput

    local function sizeValue()
        return UI.ResizeGetVal and UI.ResizeGetVal() or 1
    end
    local function timeValue()
        return UI.RetimeGetVal and UI.RetimeGetVal() or 1
    end
    local function hueValues()
        local hue = UI.HueGetVal and UI.HueGetVal() or 0
        local saturation = UI.SatGetVal and UI.SatGetVal() or 0
        local value = UI.ValGetVal and UI.ValGetVal() or 0
        return hue, saturation, value
    end
    local function hueActive()
        local hue, saturation, value = hueValues()
        return hue ~= 0 or saturation ~= 0 or value ~= 0
    end
    local function scaleShape()
        return UI.ResizeScaleShapeToggle and UI.ResizeScaleShapeToggle:GetAttribute("IsOn")
    end

    -- Trail and BeamNative colours are native properties (no AttributeChanged) and
    -- Blender states show their colour inline, so both refresh by hand. The Decals
    -- section is rebuilt whole, only once the colours settle: on Apply and when the
    -- preview drops, not on every slider step.
    local function refreshColorFields(settled)
        if UI._blenderColorRefs then
            for _, entry in ipairs(UI._blenderColorRefs) do
                if entry.config and entry.config.Parent then
                    populateColorInput(entry.refs, entry.config:GetAttribute("Color"))
                end
            end
        end
        if not populate then
            return
        end
        if #ctx.selectedTrails > 0 and populate.populateTrails then
            pcall(populate.populateTrails, ctx.selectedTrails)
        end
        if #ctx.selectedBeamNatives > 0 and populate.populateBeamNatives then
            pcall(populate.populateBeamNatives, ctx.selectedBeamNatives)
        end
        if settled and #ctx.selectedParts > 0 and populate.populateDecals then
            pcall(populate.populateDecals, ctx.selectedParts)
        end
    end

    -- What the last pass left on the items.
    local shown = { size = 1, time = 1, hue = false }

    -- A tool just back at neutral, or Size and Time together, needs the snapshot restored
    -- first.
    local function rebuildPreviews()
        local snapshots = store.snapshots()
        local size = sizeValue()
        local time = timeValue()
        local hueOn = hueActive()
        local restore = (size ~= 1 and time ~= 1)
            or (shown.size ~= 1 and size == 1)
            or (shown.time ~= 1 and time == 1)
            or (shown.hue and not hueOn)
        if restore then
            store.restoreSnapshots()
        end

        if size ~= 1 then
            QOL.applyResize(snapshots, size, scaleShape())
        end
        if time ~= 1 then
            local base = snapshots
            if size ~= 1 then
                base = {}
                for item in pairs(snapshots) do
                    if item.Parent then
                        base[item] = QOL.snapshotItem(item)
                    end
                end
            end
            QOL.applyRetime(base, time)
        end
        if hueOn then
            local hue, saturation, value = hueValues()
            HueShift.applyToSnapshots(snapshots, hue, saturation, value)
            HueShift.applyToBlender(store.blenderSnapshots(), hue, saturation, value)
            HueShift.applyToTints(store.tintSnapshots(), hue, saturation, value)
        end
        if hueOn or shown.hue then
            refreshColorFields(not hueOn)
        end
        shown = { size = size, time = time, hue = hueOn }
    end

    -- One pass per slider change, at most every PREVIEW_INTERVAL.
    local last = { size = 1, time = 1, hue = 0, saturation = 0, value = 0, scaleShape = nil, at = 0 }
    Connections["ToolPreview"] = RunService.Heartbeat:Connect(function()
        local size = sizeValue()
        local time = timeValue()
        local hue, saturation, value = hueValues()
        local shape = scaleShape()
        if
            size == last.size
            and time == last.time
            and hue == last.hue
            and saturation == last.saturation
            and value == last.value
            and shape == last.scaleShape
        then
            return
        end
        if os.clock() - last.at < PREVIEW_INTERVAL then
            return
        end
        last = {
            size = size,
            time = time,
            hue = hue,
            saturation = saturation,
            value = value,
            scaleShape = shape,
            at = os.clock()
        }
        rebuildPreviews()
    end)

    local function neutralSize()
        if UI.ResizeSetVal then
            UI.ResizeSetVal(1, true)
        end
    end
    local function neutralTime()
        if UI.RetimeSetVal then
            UI.RetimeSetVal(1, true)
        end
    end
    local function neutralHue()
        if UI.HueSetVal then
            UI.HueSetVal(0, true)
        end
        if UI.SatSetVal then
            UI.SatSetVal(0, true)
        end
        if UI.ValSetVal then
            UI.ValSetVal(0, true)
        end
    end

    -- The snapshot becomes the original plus that tool alone; the other previews go back
    -- on top.
    local function commit(beforeWaypoint, afterWaypoint, applyTool, neutral)
        ChangeHistoryService:SetWaypoint(beforeWaypoint)
        store.restoreSnapshots()
        applyTool(store.snapshots(), store.blenderSnapshots())
        store.takeSnapshots()
        ChangeHistoryService:SetWaypoint(afterWaypoint)
        neutral()
        shown = { size = 1, time = 1, hue = false }
        rebuildPreviews()
    end

    local function onClick(button, connKey, handler)
        if button then
            Connections[connKey] = button.Activated:Connect(handler)
        end
    end

    onClick(UI.ResizeApply, "ResizeApply", function()
        commit("Part-Icles: Before Resize", "Part-Icles: Resize", function(snapshots)
            QOL.applyResize(snapshots, sizeValue(), scaleShape())
        end, neutralSize)
    end)
    onClick(UI.RetimeApply, "RetimeApply", function()
        commit("Part-Icles: Before Retime", "Part-Icles: Retime", function(snapshots)
            QOL.applyRetime(snapshots, timeValue())
        end, neutralTime)
    end)
    onClick(UI.HueApply, "HueApply", function()
        commit("Part-Icles: Before Hue Shift", "Part-Icles: Hue Shift", function(snapshots, blenderSnapshots)
            local hue, saturation, value = hueValues()
            HueShift.applyToSnapshots(snapshots, hue, saturation, value)
            HueShift.applyToBlender(blenderSnapshots, hue, saturation, value)
            HueShift.applyToTints(store.tintSnapshots(), hue, saturation, value)
            refreshColorFields(true)
        end, neutralHue)
    end)

    onClick(UI.ResizeReset, "ResizeReset", function()
        neutralSize()
        rebuildPreviews()
    end)
    onClick(UI.RetimeReset, "RetimeReset", function()
        neutralTime()
        rebuildPreviews()
    end)
    onClick(UI.HueReset, "HueReset", function()
        neutralHue()
        rebuildPreviews()
    end)

    -- `deck` (optional): while it is open, the page is only behind another tab.
    local function dropWhenClosed(connKey, page, deck, isDirty, neutral)
        if not page then
            return
        end
        Connections[connKey] = page:GetPropertyChangedSignal("Visible"):Connect(function()
            if page.Visible or not isDirty() then
                return
            end
            if deck and deck.Visible then
                return
            end
            neutral()
            rebuildPreviews()
        end)
    end
    dropWhenClosed("ResizeHideRevert", UI.ResizePanel, UI.ReDeck, function()
        return sizeValue() ~= 1
    end, neutralSize)
    dropWhenClosed("RetimeHideRevert", UI.RetimePanel, UI.ReDeck, function()
        return timeValue() ~= 1
    end, neutralTime)
    dropWhenClosed("HueHideRevert", UI.HuePanel, nil, hueActive, neutralHue)
end
