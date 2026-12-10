--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Randomizer/Cancel

    Cancel that reverts only the (item, property) pairs the Randomizer wrote, so an edit made
    elsewhere while the panel is open survives. Goes through QOL.restoreSnapshots' scoped path.
      restoreTouchedOnly(bag): bag = { snapshots, lastBatch, retainedBatch, QOL }; the three
        tables are RandomizerWiring's live ones.
]]

local Cancel = {}

-- Written propKey -> the snapshot key holding the original emit attribute.
local VIRTUAL_KEY = {
    EmitDuration = "_emitDuration",
    EmitDelay = "_emitDelay",
    EmitCount = "_emitCount"
}

-- Native PE properties whose snapshot sits under another key (QOL.restoreSnapshots reads
-- that key).
local PE_KEY = {
    Color = "_peColor"
}

-- Reverts what both roll batches touched. Items without a Parent (deleted) are skipped.
function Cancel.restoreTouchedOnly(bag)
    local snapshots = bag.snapshots
    if not snapshots then
        return
    end
    local QOL = bag.QOL
    local touchedMap = {}

    local function harvest(batch)
        if not batch then
            return
        end
        for item, itemBatch in pairs(batch) do
            local origSnap = snapshots[item]
            if not (origSnap and item.Parent) then
                continue
            end
            local touched = touchedMap[item] or {}
            touchedMap[item] = touched
            for propKey in pairs(itemBatch) do
                if origSnap[propKey] ~= nil then
                    touched[propKey] = origSnap[propKey]
                end
                -- An optional property that was absent (QOL.snapshotItem) is taken away
                -- again.
                if origSnap._absent and origSnap._absent[propKey] then
                    touched._absent = touched._absent or {}
                    touched._absent[propKey] = true
                end
                local virtualKey = VIRTUAL_KEY[propKey]
                if virtualKey then
                    -- nil would drop the key, which scoped restore skips; NIL_SENTINEL
                    -- clears the attribute again.
                    local origVal = origSnap[virtualKey]
                    touched[virtualKey] = (origVal == nil) and (QOL and QOL.NIL_SENTINEL) or origVal
                end
                local peKey = PE_KEY[propKey]
                if peKey then
                    touched[peKey] = origSnap[peKey]
                end
                if origSnap._bezierHandles then
                    touched._bezierHandles = touched._bezierHandles or {}
                    local handleAttr = propKey .. "_BezierHandles"
                    touched._bezierHandles[handleAttr] = origSnap._bezierHandles[handleAttr]
                end
            end
        end
    end

    harvest(bag.lastBatch)
    harvest(bag.retainedBatch)
    if next(touchedMap) then
        QOL.restoreSnapshots(touchedMap, true)
    end
end

return Cancel
