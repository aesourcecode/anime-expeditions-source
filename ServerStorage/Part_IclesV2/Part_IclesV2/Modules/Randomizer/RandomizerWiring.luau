--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RandomizerWiring  -  Randomizer System

    State machine of the Randomizer panel: snapshot, preview, then apply or revert.
      require(RandomizerWiring)(deps) -> M
      M.open(): snapshots the selected items and builds the panel; a selection change snapshots again.
      M.rollAll(): restores the snapshots, rolls each checked property and writes the preview.
      M.apply(): restores, then writes the batches between two waypoints, so undo holds one step.
      M.cancel(): reverts only what the Randomizer wrote.
      M.isOpen(), M.isChecked(typeName, propKey), M.populateSections()
    Rows are keyed "TypeName::PropKey", so each type's section keeps its own ticks. Toggles are read
    from their IsOn attribute, which stays in step with Widgets.makeToggle's own flip.
]]

-- Links are read through AxisLinks.sanitize, as the runtime reads them, so both agree on
-- followers.
local AxisLinks = require(script.Parent.Parent.Part.AxisLinks)
local RandomizerSection = require(script.Parent.RandomizerSection)
local RandomizerOptions = require(script.Parent.RandomizerOptions)
local Cancel = require(script.Parent.Cancel)
local Selection = game:GetService("Selection")

return function(deps)
    local ctx = deps.ctx
    local panel = deps.panel
    local PropertyCatalog = deps.PropertyCatalog
    local Rules = deps.RandomizerRules
    local Writer = deps.RandomizerWriter
    local QOL = deps.QOL
    local TypeRegistry = deps.TypeRegistry
    local CHS = deps.ChangeHistoryService
    local PE_SECTIONS = deps.PE_SECTIONS or {}
    -- UIBuilder does not re-export Widgets, so it comes as a dep.
    local Widgets = deps.Widgets
    -- The live theme table: each populate reads its current colours.
    local Theme = deps.Theme

    local M = {}

    local _items = nil -- array of {item, typeName}
    local _snapshots = nil -- {[item] = QOL.snapshotItem(item)}
    local _checked = {} -- {[compositeKey] = true|nil}
    -- The last roll, {[item] = {[propKey] = {value, rule, origin}}}; Apply replays it on
    -- the snapshots.
    local _lastBatch = nil
    -- Entries unchecked while Reset on uncheck is off: replayed after every restore, and
    -- applied.
    local _retainedBatch = nil
    local _open = false
    local _toggleConns = {} -- IsOn listeners, disconnected on close
    -- sectionUid ("TypeName::Category") -> its rows' composite keys, for the header
    -- glyph.
    local _sectionProps = {}
    local _sectionHeaderRefresh = {} -- sectionUid -> refreshes its header glyph
    -- typeName -> {{comp, toggle}} of every row of that type; the type glyph flips them
    -- all.
    local _typeRowToggles = {}
    local _typeHeaderRefresh = {} -- typeName -> refreshes its type glyph

    -- Axis keys that can be linked (<Key>LinkedTo).
    local AXIS_KEYS_LIST = {
        "SizeX",
        "SizeY",
        "SizeZ",
        "RotX",
        "RotY",
        "RotZ",
        "RotSpeedX",
        "RotSpeedY",
        "RotSpeedZ",
        "PosX",
        "PosY",
        "PosZ",
        "PosOffsetX",
        "PosOffsetY",
        "PosOffsetZ"
    }
    local AXIS_PROPS = {}
    for _, k in ipairs(AXIS_KEYS_LIST) do
        AXIS_PROPS[k] = true
    end

    -- Group axes: one value per family and type, rolled for the primary and written to X,
    -- Y and Z (a linked follower writes its primary instead). Off: each checked axis
    -- rolls alone.
    local AXIS_FAMILIES = {
        { primary = "SizeX", all = { "SizeX", "SizeY", "SizeZ" } },
        { primary = "RotX", all = { "RotX", "RotY", "RotZ" } },
        { primary = "RotSpeedX", all = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" } },
        { primary = "PosX", all = { "PosX", "PosY", "PosZ" } },
        { primary = "PosOffsetX", all = { "PosOffsetX", "PosOffsetY", "PosOffsetZ" } }
    }
    local AXIS_TO_FAMILY = {}
    for _, fam in ipairs(AXIS_FAMILIES) do
        for _, axis in ipairs(fam.all) do
            AXIS_TO_FAMILY[axis] = fam
        end
    end
    local _groupAxes = false
    -- Off: sequences roll 2 keypoints (start, end). On: 3..7 for numbers, 3..6 for
    -- colours.
    local _randomizeKeypoints = false
    -- On: unchecking a row reverts its preview. Off: the rolled look stays and Apply
    -- still writes it (the retained batch).
    local _resetOnUncheck = true
    -- "TypeName::PropKey" -> that colour row's palette mode; absent means Auto.
    local _paletteMode = {}

    -- Sanitized links per item, or "none" without a Configuration. Cleared before each
    -- roll and on open and close, so link edits made in Properties are read again.
    local _resolvedLinks = {} -- {[item] = AxisLinks.sanitize(raw) | "none"}

    -- item -> typeName, read by the uncheck pass.
    local _itemTypeName = {}
    local function _compKey(typeName, propKey)
        return typeName .. "::" .. propKey
    end
    local function _splitComp(comp)
        return comp:match("^(.-)::(.+)$")
    end

    local function _resolveLinksFor(item)
        local cached = _resolvedLinks[item]
        if cached == "none" then
            return nil
        end
        if cached then
            return cached
        end
        local config = TypeRegistry.getConfig(item)
        if not config then
            _resolvedLinks[item] = "none"
            return nil
        end
        local raw = {}
        for _, k in ipairs(AXIS_KEYS_LIST) do
            raw[k] = config:GetAttribute(k .. "LinkedTo")
        end
        local resolved = AxisLinks.sanitize(raw)
        _resolvedLinks[item] = resolved
        return resolved
    end

    -- True when items of this type disagree on whether propKey is linked: its row says
    -- "(mixed link)".
    local function _hasMixedLinkState(typeName, propKey)
        if not AXIS_PROPS[propKey] or not _items then
            return false
        end
        local linkedSeen, unlinkedSeen = false, false
        for _, e in ipairs(_items) do
            if e.typeName ~= typeName then
                continue
            end
            -- No Configuration (Trail, PE): no links.
            local resolved = _resolveLinksFor(e.item)
            if resolved then
                if resolved[propKey] ~= nil then
                    linkedSeen = true
                else
                    unlinkedSeen = true
                end
                if linkedSeen and unlinkedSeen then
                    return true
                end
            end
        end
        return false
    end

    local function _typeNameFor(item)
        local typeDef = TypeRegistry.getTypeFor(item)
        if not typeDef then
            return nil
        end
        for _, name in ipairs(PropertyCatalog.TYPE_NAMES) do
            if TypeRegistry.Types[name] == typeDef then
                return name
            end
        end
        return nil
    end

    -- {item, typeName} for each selected item, raw PEs and Trails included.
    local function _collectFromSelection()
        local list = {}
        for _, item in ipairs(ctx.currentTransformed or {}) do
            local typeName = _typeNameFor(item)
            if typeName then
                table.insert(list, { item = item, typeName = typeName })
            end
        end
        for _, trail in ipairs(ctx.selectedTrails or {}) do
            table.insert(list, { item = trail, typeName = "Trail" })
        end
        for _, pe in ipairs(ctx.selectedPEs or {}) do
            table.insert(list, { item = pe, typeName = "PE" })
        end
        -- A plain BeamNative has nothing to roll and is left out.
        return list
    end

    -- Reverts only what the Randomizer wrote, so edits made in Properties meanwhile
    -- survive.
    local function _restoreSnapshots()
        if not _snapshots then
            return
        end
        Cancel.restoreTouchedOnly({
            snapshots = _snapshots,
            lastBatch = _lastBatch,
            retainedBatch = _retainedBatch,
            QOL = QOL
        })
    end

    -- An item's batch can be empty after uncheck pruning.
    local function _batchHasEntries(batch)
        if not batch then
            return false
        end
        for _, itemBatch in pairs(batch) do
            if next(itemBatch) then
                return true
            end
        end
        return false
    end

    local function _writeBatch(batch)
        if not batch then
            return
        end
        for item, itemBatch in pairs(batch) do
            if item.Parent then
                for propKey, entry in pairs(itemBatch) do
                    Writer.write(item, propKey, entry.value, entry.rule)
                end
            end
        end
    end
    -- Retained first, so a fresh roll wins where both write.
    local function _replayBatch()
        _writeBatch(_retainedBatch)
        _writeBatch(_lastBatch)
    end

    -- Restores the snapshots, then rolls each checked property once per (type, bucket)
    -- and writes it to every item of that type. The bucket is the family primary when
    -- axes are grouped, else the propKey. _lastBatch records the writes actually made,
    -- promoted primaries included.
    local function _rollBatch()
        if not _items or not _snapshots then
            return
        end
        _resolvedLinks = {}
        _restoreSnapshots()
        -- Retained entries first; fresh rolls overwrite them where both write.
        _writeBatch(_retainedBatch)
        _lastBatch = {}

        -- (typeName, bucketKey) -> {value, rule}, or false when nothing rolls. A nil
        -- propDef still derives (emit attributes are not in TypeRegistry).
        local rolledBuckets = {}
        local function _ensureBucketRoll(typeName, bucketKey)
            rolledBuckets[typeName] = rolledBuckets[typeName] or {}
            local cache = rolledBuckets[typeName]
            local cached = cache[bucketKey]
            if cached ~= nil then
                return cached or nil
            end
            local typeDef = TypeRegistry.Types[typeName]
            local propDef = typeDef and typeDef.properties and typeDef.properties[bucketKey]
            local rule = Rules.derive(typeName, bucketKey, propDef)
            if not rule then
                cache[bucketKey] = false
                return nil
            end
            if rule.colorSequence and _paletteMode[_compKey(typeName, bucketKey)] then
                rule.paletteMode = _paletteMode[_compKey(typeName, bucketKey)]
            end
            rule.randomizeKeypoints = _randomizeKeypoints
            local value = Rules.roll(rule)
            if value == nil then
                cache[bucketKey] = false
                return nil
            end
            local entry = { value = value, rule = rule }
            cache[bucketKey] = entry
            return entry
        end

        -- Per type: checking Part SizeX does not roll a Beam's axes.
        local familyTouchedByType = {} -- {[typeName]={[primary]=true}}
        if _groupAxes then
            for comp, on in pairs(_checked) do
                if on then
                    local tn, pk = _splitComp(comp)
                    if tn and pk and AXIS_TO_FAMILY[pk] then
                        familyTouchedByType[tn] = familyTouchedByType[tn] or {}
                        familyTouchedByType[tn][AXIS_TO_FAMILY[pk].primary] = true
                    end
                end
            end
        end

        for _, e in ipairs(_items) do
            if not e.item.Parent then
                continue
            end
            local itemBatch = {}
            local typeName = e.typeName
            local typeDef = TypeRegistry.Types[typeName]
            local resolved = _resolveLinksFor(e.item)
            local typeChecked = {} -- {[propKey]=true}
            for comp, on in pairs(_checked) do
                if on then
                    local tn, pk = _splitComp(comp)
                    if tn == typeName and pk then
                        typeChecked[pk] = true
                    end
                end
            end
            if not next(typeChecked) then
                continue
            end

            -- Writes one rolled entry to axis, or to its linked primary. origin is the
            -- checked key (the family primary when grouped) that the uncheck pass looks
            -- for. Emit attributes and native PE properties skip the property check and
            -- the links. mode "any": follow links. "direct": skip linked axes.
            -- "promoted": only linked axes, and only when the primary is still unwritten,
            -- so a directly checked primary wins.
            local function _writeOrPromote(axis, origin, entry, mode)
                mode = mode or "any"
                local isVirtual = entry.rule and entry.rule.virtualEmitAttr
                -- A PE has no TypeRegistry entry; derive already checked the key.
                local isNativePE = entry.rule and entry.rule.nativePE
                if
                    not isVirtual
                    and not isNativePE
                    and not (typeDef and typeDef.properties and typeDef.properties[axis])
                then
                    return
                end
                local link = (not isVirtual) and not isNativePE and resolved and resolved[axis] or nil
                if mode == "direct" and link then
                    return
                end
                if mode == "promoted" and (isVirtual or not link) then
                    return
                end
                local target
                if isVirtual then
                    target = axis
                elseif link and (mode == "any" or mode == "promoted") then
                    target = link
                else
                    target = axis
                end
                if itemBatch[target] then
                    return
                end
                itemBatch[target] = { value = entry.value, rule = entry.rule, origin = origin }
                Writer.write(e.item, target, entry.value, entry.rule)
            end

            if _groupAxes then
                -- One roll per family touched. origin is the family primary, so
                -- unchecking its last axis finds it.
                local typeFamilies = familyTouchedByType[typeName] or {}
                for primary, _ in pairs(typeFamilies) do
                    local family = AXIS_TO_FAMILY[primary]
                    local entry = _ensureBucketRoll(typeName, primary)
                    if entry then
                        for _, axis in ipairs(family.all) do
                            _writeOrPromote(axis, primary, entry)
                        end
                    end
                end
                for propKey, _on in pairs(typeChecked) do
                    if not AXIS_TO_FAMILY[propKey] then
                        local entry = _ensureBucketRoll(typeName, propKey)
                        if entry then
                            _writeOrPromote(propKey, propKey, entry)
                        end
                    end
                end
            else
                -- Two passes: with SizeX and its linked follower SizeY both checked, the
                -- direct SizeX value wins whatever order pairs() gives.
                for propKey, _on in pairs(typeChecked) do
                    local entry = _ensureBucketRoll(typeName, propKey)
                    if entry then
                        _writeOrPromote(propKey, propKey, entry, "direct")
                    end
                end
                for propKey, _on in pairs(typeChecked) do
                    local entry = _ensureBucketRoll(typeName, propKey)
                    if entry then
                        _writeOrPromote(propKey, propKey, entry, "promoted")
                    end
                end
            end

            if next(itemBatch) then
                _lastBatch[e.item] = itemBatch
            end
        end
    end

    -- Studio can clear and restore Selection during a click: snapshot again only when the
    -- items or their types really change.
    local function _sameItems(a, b)
        if not a or not b or #a ~= #b then
            return false
        end
        local seen = {}
        for _, e in ipairs(a) do
            seen[e.item] = e.typeName
        end
        for _, e in ipairs(b) do
            if seen[e.item] ~= e.typeName then
                return false
            end
            seen[e.item] = nil
        end
        return true
    end

    -- Restores, then snapshots the selection again. Ticks and palette modes of types
    -- still selected survive, so growing the selection keeps them.
    local function _reinitFromSelection(precollected)
        _restoreSnapshots()
        local items = precollected or _collectFromSelection()
        _items = items
        _snapshots = {}
        _itemTypeName = {}
        local typeNamesPresent = {}
        for _, e in ipairs(_items) do
            _snapshots[e.item] = QOL.snapshotItem(e.item)
            _itemTypeName[e.item] = e.typeName
            typeNamesPresent[e.typeName] = true
        end
        _lastBatch = nil
        _retainedBatch = nil
        _resolvedLinks = {}
        for compositeKey in pairs(_checked) do
            local typeName = compositeKey:match("^([^:]+)::")
            if not (typeName and typeNamesPresent[typeName]) then
                _checked[compositeKey] = nil
            end
        end
        for compositeKey in pairs(_paletteMode) do
            local typeName = compositeKey:match("^([^:]+)::")
            if not (typeName and typeNamesPresent[typeName]) then
                _paletteMode[compositeKey] = nil
            end
        end
    end

    local _selectionConn = nil

    function M.open()
        if _open then
            return
        end
        _snapshots = nil -- so the first restore does nothing
        _reinitFromSelection()
        -- Session options start at their defaults on every open.
        _groupAxes = true
        _randomizeKeypoints = false
        _resetOnUncheck = true
        _open = true
        M.populateSections()
        panel.panel.Visible = true
        -- Deferred: connection order is not guaranteed, and the plugin's own selection
        -- handler must update ctx.currentTransformed first.
        if _selectionConn then
            _selectionConn:Disconnect()
        end
        _selectionConn = Selection.SelectionChanged:Connect(function()
            task.defer(function()
                if not _open then
                    return
                end
                local nextItems = _collectFromSelection()
                if _sameItems(_items or {}, nextItems) then
                    return
                end
                _reinitFromSelection(nextItems)
                M.populateSections()
            end)
        end)
    end

    function M.rollAll()
        _rollBatch()
    end

    function M.apply()
        if not _open then
            return
        end
        -- Nothing rolled: close without a waypoint.
        if not _batchHasEntries(_lastBatch) and not _batchHasEntries(_retainedBatch) then
            M._teardown()
            return
        end
        CHS:SetWaypoint("Part-Icles: Before Randomize")
        _restoreSnapshots()
        _replayBatch()
        CHS:SetWaypoint("Part-Icles: Randomize")
        M._teardown()
    end

    function M.cancel()
        if not _open then
            return
        end
        Cancel.restoreTouchedOnly({
            snapshots = _snapshots,
            lastBatch = _lastBatch,
            retainedBatch = _retainedBatch,
            QOL = QOL
        })
        M._teardown()
    end

    -- The palette dropdown's list lives in the ScreenGui and outlives the panel, and
    -- makeDropdown turns the section list's ScrollingEnabled off while hovered: rows
    -- rebuilt under the cursor never get MouseLeave. Used by populateSections and
    -- _teardown.
    local function _closeDropdownUi()
        if Widgets.hideDropdownExpansion then
            Widgets.hideDropdownExpansion()
        end
        if panel.sectionList then
            panel.sectionList.ScrollingEnabled = true
        end
    end

    function M._teardown()
        _snapshots = nil
        _items = nil
        _itemTypeName = {}
        _lastBatch = nil
        _retainedBatch = nil
        _checked = {}
        _open = false
        for _, conn in ipairs(_toggleConns) do
            conn:Disconnect()
        end
        _toggleConns = {}
        _resolvedLinks = {}
        if _selectionConn then
            _selectionConn:Disconnect()
            _selectionConn = nil
        end
        _closeDropdownUi()
        panel.panel.Visible = false
        -- A minimized panel has a tray chip; the session it would reopen is gone.
        if Widgets.restoreChip then
            Widgets.restoreChip(panel.panel)
        end
    end

    function M.isChecked(typeName, propKey)
        return _checked[_compKey(typeName, propKey)] == true
    end
    function M.isOpen()
        return _open
    end

    -- A section header's glyph from _checked: [ ], [~] or [X].
    local function _refreshHeaderGlyph(sectionName, glyphLabel)
        local props = _sectionProps[sectionName]
        if not props or #props == 0 then
            glyphLabel.Text = "[ ]"
            return
        end
        local on = 0
        for _, k in ipairs(props) do
            if _checked[k] then
                on = on + 1
            end
        end
        if on == 0 then
            glyphLabel.Text = "[ ]"
        elseif on == #props then
            glyphLabel.Text = "[X]"
        else
            glyphLabel.Text = "[~]"
        end
    end

    -- Rebuilds the option rows, a header per type and each category section.
    function M.populateSections()
        _closeDropdownUi()
        for _, child in ipairs(panel.sectionList:GetChildren()) do
            if child:IsA("TextLabel") or child:IsA("Frame") then
                child:Destroy()
            end
        end
        for _, conn in ipairs(_toggleConns) do
            conn:Disconnect()
        end
        _toggleConns = {}
        _sectionProps = {}
        _sectionHeaderRefresh = {}
        _typeRowToggles = {}
        _typeHeaderRefresh = {}
        -- One header per selected type ("Part (3 selected)") with its categories beneath,
        -- as in Properties.
        local typesInSel = {}
        local countByType = {}
        if _items then
            for _, e in ipairs(_items) do
                typesInSel[e.typeName] = true
                countByType[e.typeName] = (countByType[e.typeName] or 0) + 1
            end
        end
        local sections = PropertyCatalog.randomizableSectionsByType(TypeRegistry, PE_SECTIONS, Rules, typesInSel)
        local Th = Theme
        local W = Widgets

        RandomizerOptions.emit({
            W = W,
            Th = Th,
            sectionList = panel.sectionList,
            toggleConns = _toggleConns,
            getGroupAxes = function()
                return _groupAxes
            end,
            setGroupAxes = function(on)
                _groupAxes = on
            end,
            getRandomizeKeypoints = function()
                return _randomizeKeypoints
            end,
            setRandomizeKeypoints = function(on)
                _randomizeKeypoints = on
            end,
            getResetOnUncheck = function()
                return _resetOnUncheck
            end,
            setResetOnUncheck = function(on)
                _resetOnUncheck = on
            end,
            hasRetained = function()
                return _retainedBatch ~= nil
            end,
            clearRetained = function()
                _retainedBatch = nil
            end,
            hasLastBatch = function()
                return _lastBatch ~= nil
            end,
            restoreSnapshots = _restoreSnapshots,
            rollBatch = _rollBatch,
            replayBatch = _replayBatch
        })

        local sectionsByType = {}
        local typeOrder = {}
        for _, sec in ipairs(sections) do
            if not sectionsByType[sec.typeName] then
                sectionsByType[sec.typeName] = {}
                table.insert(typeOrder, sec.typeName)
            end
            table.insert(sectionsByType[sec.typeName], sec)
        end
        for _, typeName in ipairs(typeOrder) do
            -- The type header's arrow collapses typeChildren, every category beneath it.
            local typeContainer = Instance.new("Frame")
            typeContainer.Name = "TypeContainer_" .. typeName
            typeContainer.BackgroundTransparency = 1
            typeContainer.AutomaticSize = Enum.AutomaticSize.Y
            typeContainer.Size = UDim2.new(1, 0, 0, 0)
            typeContainer.Parent = panel.sectionList
            W.addListLayout(typeContainer, 4, Enum.FillDirection.Vertical)

            local typeHdr = W.makeBlob("Type_" .. typeName, typeContainer, UDim2.new(1, -8, 0, 26))
            W.addPadding(typeHdr, 4, 4, 0, 0)
            local typeGlyph = Instance.new("TextButton")
            typeGlyph.Name = "TypeGlyph"
            typeGlyph.BackgroundTransparency = 1
            typeGlyph.Text = "[ ]"
            typeGlyph.Font = Th.Font
            typeGlyph.TextSize = 12
            typeGlyph.TextColor3 = Th.BrightGold
            typeGlyph.TextXAlignment = Enum.TextXAlignment.Left
            -- As wide as the bracket text, so [ ] sits next to the label.
            typeGlyph.Position = UDim2.new(0, 16, 0, 0)
            typeGlyph.Size = UDim2.new(0, 16, 1, 0)
            typeGlyph.Parent = typeHdr
            -- A raw PE has no TypeRegistry entry: titled "Particles", as in Properties.
            local typeDef0 = TypeRegistry.Types[typeName]
            local displayName = (typeDef0 and typeDef0.uiSection) or (typeName == "PE" and "Particles") or typeName
            local typeLbl = W.makeLabel(
                "L",
                typeHdr,
                ("%s (%d selected)"):format(displayName, countByType[typeName] or 0),
                Th.BrightGold,
                Th.Font,
                12
            )
            typeLbl.Position = UDim2.new(0, 34, 0, 0)
            typeLbl.Size = UDim2.new(1, -38, 1, 0)
            typeLbl.TextXAlignment = Enum.TextXAlignment.Left

            local typeChildren = Instance.new("Frame")
            typeChildren.Name = "TypeChildren_" .. typeName
            typeChildren.BackgroundTransparency = 1
            typeChildren.AutomaticSize = Enum.AutomaticSize.Y
            typeChildren.Size = UDim2.new(1, 0, 0, 0)
            typeChildren.Parent = typeContainer
            W.addListLayout(typeChildren, 4, Enum.FillDirection.Vertical)
            W.addPadding(typeChildren, 12, 0, 0, 0)
            W.addCollapseButton(typeHdr, { typeChildren }, { anchorLeft = true, arrowPos = UDim2.new(0, 0, 0, 0) })

            _typeRowToggles[typeName] = {}
            local typeNameRef = typeName
            local typeGlyphRef = typeGlyph
            _typeHeaderRefresh[typeName] = function()
                local lst = _typeRowToggles[typeNameRef]
                if not lst or #lst == 0 then
                    typeGlyphRef.Text = "[ ]"
                    return
                end
                local on = 0
                for _, e in ipairs(lst) do
                    if _checked[e.comp] then
                        on = on + 1
                    end
                end
                typeGlyphRef.Text = (on == 0 and "[ ]") or (on == #lst and "[X]") or "[~]"
            end
            local typeGlyphConn = typeGlyph.Activated:Connect(function()
                local lst = _typeRowToggles[typeNameRef]
                if not lst then
                    return
                end
                local anyOn = false
                for _, e in ipairs(lst) do
                    if _checked[e.comp] then
                        anyOn = true
                        break
                    end
                end
                local target = not anyOn
                for _, e in ipairs(lst) do
                    e.toggle:SetAttribute("IsOn", target)
                end
            end)
            table.insert(_toggleConns, typeGlyphConn)

            local sectionBag = {
                W = W,
                Th = Th,
                TypeRegistry = TypeRegistry,
                Rules = Rules,
                checked = _checked,
                paletteMode = _paletteMode,
                itemTypeName = _itemTypeName,
                sectionProps = _sectionProps,
                sectionHeaderRefresh = _sectionHeaderRefresh,
                typeRowToggles = _typeRowToggles,
                typeHeaderRefresh = _typeHeaderRefresh,
                toggleConns = _toggleConns,
                AXIS_TO_FAMILY = AXIS_TO_FAMILY,
                compKey = _compKey,
                hasMixedLinkState = _hasMixedLinkState,
                refreshHeaderGlyph = _refreshHeaderGlyph,
                restoreSnapshots = _restoreSnapshots,
                replayBatch = _replayBatch,
                rollBatch = _rollBatch,
                getLastBatch = function()
                    return _lastBatch
                end,
                getGroupAxes = function()
                    return _groupAxes
                end,
                getResetOnUncheck = function()
                    return _resetOnUncheck
                end,
                getOrInitRetainedBatch = function()
                    _retainedBatch = _retainedBatch or {}
                    return _retainedBatch
                end
            }
            for _, sec in ipairs(sectionsByType[typeName]) do
                local sectionUid = _compKey(sec.typeName, sec.name)
                RandomizerSection.emit(sectionBag, sec, sec.typeName, sectionUid, sec.name, typeChildren)
            end
        end
        if #typeOrder == 0 then
            local emptyBlob = W.makeBlob("EmptyHint", panel.sectionList, UDim2.new(1, -8, 0, 22))
            W.addPadding(emptyBlob, 8, 4, 0, 0)
            local emptyLbl = W.makeLabel("L", emptyBlob, "No transformed items selected", Th.DarkGold, Th.Font, 10)
            emptyLbl.TextXAlignment = Enum.TextXAlignment.Left
        end
    end

    return M
end
