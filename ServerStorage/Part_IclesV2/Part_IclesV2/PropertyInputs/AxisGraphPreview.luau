--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    AxisGraphPreview: the live-preview callback of a graph editor opened on several axes.
      AxisGraphPreview(items, axisKeys, openedSeq, readProp, writeProp) -> function(previewSeq)
    Cross-file: GraphEditor (Close / _reload) hands back the sequence it was opened with to revert:
    that restores every item's own graph on every axis; any other sequence is a live edit for all.
    The same contract as Connectors.cGraphDots.
]]

return function(items, axisKeys, openedSeq, readProp, writeProp)
    local originals = {}
    for _, item in ipairs(items) do
        local perAxis = {}
        for _, axisKey in ipairs(axisKeys) do
            perAxis[axisKey] = readProp(item, axisKey)
        end
        originals[item] = perAxis
    end

    return function(previewSeq)
        local reverting = previewSeq == openedSeq
        for _, axisKey in ipairs(axisKeys) do
            for _, item in ipairs(items) do
                local original = originals[item][axisKey]
                if reverting and original ~= nil then
                    writeProp(item, axisKey, original)
                else
                    writeProp(item, axisKey, previewSeq)
                end
            end
        end
    end
end
