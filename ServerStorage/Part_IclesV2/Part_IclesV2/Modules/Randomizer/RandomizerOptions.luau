--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RandomizerOptions  -  the Randomizer panel's three session option rows (Group axes, Randomize
    keypoint count, Reset on uncheck). Their state lives in RandomizerWiring, reached through the bag.
]]

local RandomizerOptions = {}

local function optionRow(bag, name, labelText, isOn, onFlip)
    local W, Th = bag.W, bag.Th
    local row = W.makeBlob(name .. "Row", bag.sectionList, UDim2.new(1, -8, 0, 22))
    row.LayoutOrder = -1
    W.addPadding(row, 8, 4, 0, 0)
    local label = W.makeLabel("L", row, labelText, Th.MutedGold, Th.Font, 9)
    label.Size = UDim2.new(1, -28, 1, 0)
    local toggle = W.makeToggle(name, row)
    toggle.Position = UDim2.new(1, -26, 0.5, -8)
    toggle:SetAttribute("IsOn", isOn)
    local conn = toggle:GetAttributeChangedSignal("IsOn"):Connect(function()
        onFlip(toggle:GetAttribute("IsOn") == true)
    end)
    table.insert(bag.toggleConns, conn)
end

-- bag = { W, Th, sectionList, toggleConns, get/set for GroupAxes / RandomizeKeypoints /
-- ResetOnUncheck, hasRetained, clearRetained, hasLastBatch, restoreSnapshots, rollBatch,
-- replayBatch }
function RandomizerOptions.emit(bag)
    -- Flipping drops the retained batch (keyed under the other grouping) and rolls again
    -- from the snapshot.
    optionRow(bag, "GroupAxes", "Group axes (X/Y/Z share one rolled value)", bag.getGroupAxes(), function(on)
        bag.setGroupAxes(on)
        bag.clearRetained()
        bag.restoreSnapshots()
        if bag.hasLastBatch() then
            bag.rollBatch()
        end
    end)

    -- OFF: sequences roll 2 keypoints; ON: NumberSequence 3..7, ColorSequence 3..6
    -- (palette kept).
    optionRow(
        bag,
        "RandomizeKeypoints",
        "Randomize Keypoint/ColorSequence Count",
        bag.getRandomizeKeypoints(),
        function(on)
            bag.setRandomizeKeypoints(on)
            if bag.hasLastBatch() then
                bag.rollBatch()
            end
        end
    )

    -- ON: unchecking reverts that property's preview. OFF: the rolled look stays but
    -- leaves the apply batch.
    optionRow(bag, "ResetOnUncheck", "Reset to initial on uncheck", bag.getResetOnUncheck(), function(on)
        bag.setResetOnUncheck(on)
        if on and bag.hasRetained() then
            bag.clearRetained()
            bag.restoreSnapshots()
            bag.replayBatch()
        end
    end)
end

return RandomizerOptions
