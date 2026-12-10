--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RandomizerSection  -  Randomizer System

    Builds one category section of the Randomizer panel: a header (collapse arrow, none / some / all
    glyph, label) and a row per property (label, palette dropdown on colour sequences, toggle).
      emit(bag, sec, sectionTypeName, sectionUid, headerText, parent)
    The bag passes RandomizerWiring's tables by reference and its changing scalars as getters, so
    the row closures always read current values.
]]

local M = {}

function M.emit(bag, sec, sectionTypeName, sectionUid, headerText, parent)
    local W = bag.W
    local Th = bag.Th
    local TypeRegistry = bag.TypeRegistry
    local Rules = bag.Rules
    local _checked = bag.checked
    local _paletteMode = bag.paletteMode
    local _itemTypeName = bag.itemTypeName
    local _sectionProps = bag.sectionProps
    local _sectionHeaderRefresh = bag.sectionHeaderRefresh
    local _typeRowToggles = bag.typeRowToggles
    local _typeHeaderRefresh = bag.typeHeaderRefresh
    local _toggleConns = bag.toggleConns
    local AXIS_TO_FAMILY = bag.AXIS_TO_FAMILY
    local _compKey = bag.compKey
    local _hasMixedLinkState = bag.hasMixedLinkState
    local _refreshHeaderGlyph = bag.refreshHeaderGlyph
    local _restoreSnapshots = bag.restoreSnapshots
    local _replayBatch = bag.replayBatch
    local _rollBatch = bag.rollBatch
    local getLastBatch = bag.getLastBatch
    local getGroupAxes = bag.getGroupAxes
    local getResetOnUncheck = bag.getResetOnUncheck
    local getOrInitRetainedBatch = bag.getOrInitRetainedBatch

    local hdr = W.makeBlob("Section_" .. sectionUid, parent, UDim2.new(1, -8, 0, 22))
    W.addPadding(hdr, 4, 4, 0, 0)
    local glyph = Instance.new("TextButton")
    glyph.Name = "Glyph"
    glyph.BackgroundTransparency = 1
    glyph.Text = "[ ]"
    glyph.Font = Th.Font
    glyph.TextSize = 11
    glyph.TextColor3 = Th.Gold
    glyph.TextXAlignment = Enum.TextXAlignment.Left
    -- As wide as the bracket text, so [ ] sits next to the label.
    glyph.Position = UDim2.new(0, 16, 0, 0)
    glyph.Size = UDim2.new(0, 16, 1, 0)
    glyph.Parent = hdr
    local label = W.makeLabel("L", hdr, headerText, Th.Gold, Th.Font, 11)
    label.Position = UDim2.new(0, 34, 0, 0)
    label.Size = UDim2.new(1, -38, 1, 0)

    local sectionBody = Instance.new("Frame")
    sectionBody.Name = "Body_" .. sectionUid
    sectionBody.BackgroundTransparency = 1
    sectionBody.AutomaticSize = Enum.AutomaticSize.Y
    sectionBody.Size = UDim2.new(1, -8, 0, 0)
    sectionBody.Parent = parent
    W.addListLayout(sectionBody, 4, Enum.FillDirection.Vertical)
    W.addCollapseButton(hdr, { sectionBody }, { anchorLeft = true, arrowPos = UDim2.new(0, 0, 0, 0) })

    local sectionComps = {}
    for _, propKey in ipairs(sec.props) do
        table.insert(sectionComps, _compKey(sectionTypeName, propKey))
    end
    _sectionProps[sectionUid] = sectionComps
    local sectionPropsRef = sec.props
    _sectionHeaderRefresh[sectionUid] = function()
        _refreshHeaderGlyph(sectionUid, glyph)
    end

    local rowToggles = {}
    for _, propKey in ipairs(sec.props) do
        local rowComp = _compKey(sectionTypeName, propKey)
        local row = Instance.new("Frame")
        row.Name = "Row_" .. rowComp
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 22)
        row.Parent = sectionBody

        -- "(mixed link)" when items of this type disagree on whether this axis is linked.
        local labelText = propKey
        if _hasMixedLinkState(sectionTypeName, propKey) then
            labelText = labelText .. "  (mixed link)"
        end

        -- Rules.derive, not the propDef, so PE Color (no TypeRegistry entry) still gets
        -- the palette dropdown.
        local typeDef = TypeRegistry.Types[sectionTypeName]
        local pd = typeDef and typeDef.properties and typeDef.properties[propKey]
        local probeRule = Rules.derive(sectionTypeName, propKey, pd)
        local isColorSeq = probeRule and probeRule.colorSequence
        -- Right padding keeps the text clear of the toggle and, on colour sequences, the
        -- dropdown.
        local rightPad = isColorSeq and 122 or 34

        local labelBlob = W.makeBlob("LabelBlob_" .. rowComp, row, UDim2.new(1, 0, 1, -2))
        labelBlob.Position = UDim2.new(0, 0, 0, 1)
        W.addPadding(labelBlob, 14, rightPad, 0, 0)
        W.makeLabel("L", labelBlob, labelText, Th.MutedGold, Th.Font, 10)

        if isColorSeq then
            local current = _paletteMode[rowComp] or "Auto"
            local _, dd, setOnChanged = W.makeDropdown("Pal_" .. rowComp, row, Rules.PALETTE_MODES, current)
            dd.Size = UDim2.new(0, 84, 0, 18)
            dd.Position = UDim2.new(1, -116, 0.5, -9)
            setOnChanged(function(modeName)
                _paletteMode[rowComp] = modeName ~= "Auto" and modeName or nil
                if _checked[rowComp] and getLastBatch() then
                    _rollBatch()
                end
            end)
        end

        local toggle = W.makeToggle("Rand_" .. rowComp, row)
        toggle.Position = UDim2.new(1, -26, 0.5, -8)
        rowToggles[propKey] = toggle
        table.insert(_typeRowToggles[sectionTypeName], { comp = rowComp, toggle = toggle })

        -- Uncheck: the row's entries leave the last batch. With Reset on uncheck they are
        -- reverted; without it they move to the retained batch and still apply. Re-check
        -- brings them back.
        local conn = toggle:GetAttributeChangedSignal("IsOn"):Connect(function()
            local on = toggle:GetAttribute("IsOn") == true
            _checked[rowComp] = on or nil
            local lastBatch = getLastBatch()
            -- A grouped axis moves its family's entries only once no sibling axis is
            -- checked.
            local family = getGroupAxes() and AXIS_TO_FAMILY[propKey]
            local originsToRemove = {}
            if family then
                local anySiblingChecked = false
                for _, axis in ipairs(family.all) do
                    if axis ~= propKey and _checked[_compKey(sectionTypeName, axis)] then
                        anySiblingChecked = true
                        break
                    end
                end
                if not anySiblingChecked then
                    originsToRemove[family.primary] = true
                end
            else
                originsToRemove[propKey] = true
            end

            if on then
                -- Back into the last batch so Apply records them in its undo step; a Roll
                -- rebuilds it anyway.
                if next(originsToRemove) then
                    local retained = getOrInitRetainedBatch()
                    local target = lastBatch
                    for item, itemBatch in pairs(retained) do
                        if _itemTypeName[item] == sectionTypeName then
                            for axis, entry in pairs(itemBatch) do
                                if entry.origin and originsToRemove[entry.origin] then
                                    if target then
                                        target[item] = target[item] or {}
                                        target[item][axis] = entry
                                    end
                                    itemBatch[axis] = nil
                                end
                            end
                            if not next(itemBatch) then
                                retained[item] = nil
                            end
                        end
                    end
                end
            elseif lastBatch and next(originsToRemove) then
                local resetOn = getResetOnUncheck()
                local retained = (not resetOn) and getOrInitRetainedBatch() or nil
                for item, itemBatch in pairs(lastBatch) do
                    if _itemTypeName[item] == sectionTypeName then
                        for axis, entry in pairs(itemBatch) do
                            if entry.origin and originsToRemove[entry.origin] then
                                if retained then
                                    retained[item] = retained[item] or {}
                                    retained[item][axis] = entry
                                end
                                itemBatch[axis] = nil
                            end
                        end
                        -- An emptied item would pass Apply's _batchHasEntries check.
                        if not next(itemBatch) then
                            lastBatch[item] = nil
                        end
                    end
                end
                if resetOn then
                    _restoreSnapshots()
                    _replayBatch()
                end
            end
            if _sectionHeaderRefresh[sectionUid] then
                _sectionHeaderRefresh[sectionUid]()
            end
            if _typeHeaderRefresh[sectionTypeName] then
                _typeHeaderRefresh[sectionTypeName]()
            end
        end)
        table.insert(_toggleConns, conn)
    end

    -- Any on -> all off, else all on. Each row's IsOn handler does the rest.
    local hdrConn = glyph.Activated:Connect(function()
        local anyOn = false
        for _, pk in ipairs(sectionPropsRef) do
            if _checked[_compKey(sectionTypeName, pk)] then
                anyOn = true
                break
            end
        end
        local target = not anyOn
        for _, pk in ipairs(sectionPropsRef) do
            local t = rowToggles[pk]
            if t then
                t:SetAttribute("IsOn", target)
            end
        end
    end)
    table.insert(_toggleConns, hdrConn)
end

return M
