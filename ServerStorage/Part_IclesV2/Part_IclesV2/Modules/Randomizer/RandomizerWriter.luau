--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Writes one rolled value to an item.
      write(item, propKey, value, rule): emit attributes (EmitCount, EmitDelay, EmitDuration) go on
        the item, native PE properties on the emitter, the rest through TypeRegistry.write. A graph
        write also clears <propKey>_BezierHandles, which no longer match the new keypoints.
      writeBatch(item, batch): batch = {[propKey] = {value, rule}}.
]]

local TypeRegistry = require(script.Parent.Parent.Part.TypeRegistry)

local RandomizerWriter = {}

function RandomizerWriter.write(item, propKey, value, rule)
    if rule and rule.virtualEmitAttr then
        pcall(function()
            item:SetAttribute(propKey, value)
        end)
        return
    end
    -- A raw PE has no Configuration: its properties are the emitter's own.
    if rule and rule.nativePE then
        local nativeOk = pcall(function()
            item[propKey] = value
        end)
        -- Leftover handles would make the Graph editor redraw the pre-roll curve.
        if nativeOk and (rule.numberSequence or rule.colorSequence) then
            pcall(function()
                item:SetAttribute(propKey .. "_BezierHandles", nil)
            end)
        end
        return
    end
    -- stringForm rules (Trail Duration) store a string.
    local writeValue = value
    if rule and rule.stringForm and type(value) == "number" then
        writeValue = tostring(value)
    end
    -- pcall so one bad write does not stop a Roll All.
    local writeOk = pcall(function()
        TypeRegistry.write(item, propKey, writeValue)
    end)

    -- Only after a good write, so a failed one keeps its graph's handles. Keyed by the
    -- logical propKey, not the attrName override.
    if writeOk and rule and (rule.numberSequence or rule.colorSequence) then
        -- On the Configuration when there is one, else on the item (raw PE, directAccess
        -- Trail).
        local target = TypeRegistry.getConfig(item) or item
        pcall(function()
            target:SetAttribute(propKey .. "_BezierHandles", nil)
        end)
    end
end

function RandomizerWriter.writeBatch(item, batch)
    for propKey, entry in pairs(batch) do
        RandomizerWriter.write(item, propKey, entry.value, entry.rule)
    end
end

return RandomizerWriter
