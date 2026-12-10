--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ClipShiftFix: the Clipboard, the Shifter and the Scan / Fix / Migrate tools.
    (ctx, takeSnapshots) -> { updateFixBanner, refreshClipShifterFilter }
      refreshClipShifterFilter(): shows the rows for what is selected, Blender states and decal
      layers included (Modules/ClipSlots).
    Sets ctx.refreshClipShifterSlots, which PopulateBlender and PopulateDecals call on every fill.
]]

local Log = require(script.Parent.Modules.Part.Log)
local ClipSlots = require(script.Parent.Modules.ClipSlots)

return function(ctx, takeSnapshots)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local TypeRegistry = ctx.TypeRegistry
    local Migrate = ctx.Migrate
    local QOL = ctx.QOL
    local selection = ctx.Selection
    local util = ctx.util

    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local writeProp = function(item, propName, value)
        util.writeProp(TypeRegistry, item, propName, value)
    end
    local getPEGraph = util.getPEGraph
    local setPEGraph = util.setPEGraph

    local TP = require(script.Parent.Modules.UIBuilder.ToolPanels)
    -- Each event (OnEmit, OnDeath, OnDestruction, OnHit) is its own clipboard row.
    local EventsSchema = require(script.Parent.Modules.Part.EventsSchema)
    local EVENT_PROP_SET = {}
    for _, n in ipairs(EventsSchema.EVENT_NAMES) do
        EVENT_PROP_SET[n] = true
    end
    local result = {}

    local function findSelectedProps(scroll)
        local props = {}
        if not scroll then
            return props
        end
        for _, child in ipairs(scroll:GetDescendants()) do
            if child:GetAttribute("Selected") and child:IsA("Frame") then
                local key = child:GetAttribute("PropKey")
                if key then
                    props[#props + 1] = key
                end
            end
        end
        return props
    end

    -- Clipboard

    local clipboardData = nil -- { [propName] = { value, source = type name } }
    local ITEM_KEYS = TP.TYPE_ITEM_KEYS
    local function itemsOf(typeName)
        return ctx[ITEM_KEYS[typeName]] or {}
    end
    -- A Blender state's or decal layer's field, from the first selected item that has it.
    local function copySlot(propName)
        for _, typeName in ipairs(ClipSlots.typesOf(propName)) do
            for _, item in ipairs(itemsOf(typeName)) do
                local found, value, handles = ClipSlots.read(item, propName)
                if found then
                    return { value = value, handles = handles, source = typeName }
                end
            end
        end
        return nil
    end
    -- Every selected item a state's or layer's row reaches; those without the place skip
    -- in ClipSlots.
    local function eachSlotItem(propName, fn)
        for _, typeName in ipairs(ClipSlots.typesOf(propName)) do
            for _, item in ipairs(itemsOf(typeName)) do
                fn(item)
            end
        end
    end
    -- A copied graph takes its Bezier handles along (QOL.handleHost).
    local function withHandles(entry, item, propName)
        if typeof(entry.value) == "NumberSequence" then
            entry.handles = QOL.handleHost(item):GetAttribute(propName .. "_BezierHandles")
        end
        return entry
    end
    -- nil handles clear those of the graph being replaced.
    local function pasteHandles(item, propName, value, handles)
        if typeof(value) == "NumberSequence" then
            QOL.handleHost(item):SetAttribute(propName .. "_BezierHandles", handles)
        end
    end
    -- Pasted only as that very type: one name can be a range on one type and a vector on
    -- another.
    local PLAIN_TYPES = { number = true, boolean = true, NumberRange = true, Vector2 = true, Vector3 = true }
    -- One copied property onto one item, as its type takes it. A range pastes into a
    -- number as its mean; a sequence never takes another kind, and a mismatch skips
    -- without aborting the batch.
    local function pasteInto(item, propName, entry)
        local writeVal = entry.value
        local td = TypeRegistry.getTypeFor(item)
        if td and td.properties[propName] then
            local expectedType = td.properties[propName].type
            local kind = typeof(writeVal)
            if expectedType == "NumberRange" and kind == "number" then
                writeVal = NumberRange.new(writeVal)
            elseif expectedType == "number" and kind == "NumberRange" then
                writeVal = (writeVal.Min + writeVal.Max) / 2
            elseif expectedType == "NumberSequence" and kind ~= "NumberSequence" then
                return
            elseif expectedType == "number" and kind == "NumberSequence" then
                return
            elseif expectedType == "ColorSequence" and kind ~= "ColorSequence" then
                return
            end
            if PLAIN_TYPES[expectedType] and typeof(writeVal) ~= expectedType then
                return
            end
        end
        if pcall(writeProp, item, propName, writeVal) then
            pasteHandles(item, propName, writeVal, entry.handles)
        end
    end

    if UI.ClipCopy then
        Connections["ClipCopy"] = UI.ClipCopy.Activated:Connect(function()
            -- An empty Copy keeps the previous clipboard.
            local pending = {}
            local selectedProps = findSelectedProps(UI.ClipboardScroll)
            local ptm = TP.propTypeMap
            for _, propName in ipairs(selectedProps) do
                if ClipSlots.parse(propName) then
                    pending[propName] = copySlot(propName)
                    continue
                end
                local types = ptm[propName]
                if not types then
                    continue
                end
                for _, typeName in ipairs(types) do
                    if pending[propName] then
                        break
                    end
                    if typeName == "PE" then
                        if #ctx.selectedPEs > 0 then
                            local item = ctx.selectedPEs[1]
                            if propName == "EmitCount" or propName == "EmitDelay" or propName == "EmitDuration" then
                                local av = item:GetAttribute(propName)
                                if av ~= nil then
                                    pending[propName] = { value = av, source = "PE" }
                                end
                            else
                                local g = getPEGraph(item, propName)
                                if g then
                                    pending[propName] = withHandles({ value = g, source = "PE" }, item, propName)
                                else
                                    pcall(function()
                                        pending[propName] = { value = item[propName], source = "PE" }
                                    end)
                                end
                            end
                        end
                    else
                        local items = ctx[ITEM_KEYS[typeName]]
                        if not items or #items == 0 then
                            continue
                        end
                        if propName == "Material" then
                            local rt = items[1]:FindFirstChild("RenderTemplate")
                            if rt and rt:IsA("BasePart") then
                                pending[propName] = { value = rt.Material.Name, source = typeName }
                            end
                        elseif propName == "Blender" then
                            local states = ClipSlots.readStates(items[1])
                            if states then
                                pending[propName] = { value = states, source = typeName }
                            end
                        elseif EVENT_PROP_SET[propName] then
                            -- snapshot is nil without an Events folder; the entry is nil
                            -- when the event is not authored.
                            local snap = EventsSchema.snapshot(items[1])
                            local entry = snap and snap[propName]
                            if entry then
                                pending[propName] = { value = entry, source = typeName }
                            end
                        elseif propName == "EmitCount" or propName == "EmitDelay" or propName == "EmitDuration" then
                            local av = items[1]:GetAttribute(propName)
                            if av ~= nil then
                                pending[propName] = { value = av, source = typeName }
                            end
                        else
                            pending[propName] = withHandles(
                                { value = readProp(items[1], propName), source = typeName },
                                items[1],
                                propName
                            )
                        end
                    end
                end
            end
            if next(pending) then
                clipboardData = pending
                Log.print("Part-Icles: Clipboard copied")
            else
                Log.print("Part-Icles: Clipboard copy skipped (empty selection)")
            end
        end)
    end

    if UI.ClipPaste then
        Connections["ClipPaste"] = UI.ClipPaste.Activated:Connect(function()
            if not clipboardData then
                return
            end
            -- The selection is read again here: rows deselected since Copy are not
            -- pasted.
            local selectedProps = findSelectedProps(UI.ClipboardScroll)
            if #selectedProps == 0 then
                return
            end
            local selectedSet = {}
            for _, p in ipairs(selectedProps) do
                selectedSet[p] = true
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Clip Paste")
            local ptm = TP.propTypeMap
            -- After the rest, so it lands on the states an All States paste has just
            -- given.
            local placed = {}
            for propName, entry in pairs(clipboardData) do
                if not selectedSet[propName] then
                    continue
                end
                if ClipSlots.parse(propName) then
                    placed[propName] = entry
                    continue
                end
                local types = ptm[propName]
                if not types then
                    continue
                end
                for _, typeName in ipairs(types) do
                    if typeName == "PE" then
                        local peVal = entry.value
                        if propName == "EmitCount" or propName == "EmitDelay" or propName == "EmitDuration" then
                            for _, item in ipairs(ctx.selectedPEs) do
                                item:SetAttribute(propName, peVal)
                            end
                        else
                            if propName == "Lifetime" and typeof(peVal) == "number" then
                                peVal = NumberRange.new(peVal)
                            end
                            for _, item in ipairs(ctx.selectedPEs) do
                                setPEGraph(item, propName, peVal)
                                pasteHandles(item, propName, peVal, entry.handles)
                            end
                        end
                    else
                        local items = ctx[ITEM_KEYS[typeName]]
                        if not items then
                            continue
                        end
                        if propName == "Material" then
                            for _, item in ipairs(items) do
                                local rt = item:FindFirstChild("RenderTemplate")
                                if rt and rt:IsA("BasePart") then
                                    pcall(function()
                                        rt.Material = Enum.Material[entry.value]
                                    end)
                                end
                            end
                        elseif propName == "Blender" then
                            for _, item in ipairs(items) do
                                ClipSlots.writeStates(item, entry.value)
                            end
                        elseif EVENT_PROP_SET[propName] then
                            -- apply skips events the target type lacks; a module's trust
                            -- state is pasted as copied.
                            local oneEvent = { [propName] = entry.value }
                            for _, item in ipairs(items) do
                                pcall(function()
                                    EventsSchema.apply(item, oneEvent)
                                end)
                            end
                        elseif propName == "EmitCount" or propName == "EmitDelay" or propName == "EmitDuration" then
                            for _, item in ipairs(items) do
                                item:SetAttribute(propName, entry.value)
                            end
                        else
                            for _, item in ipairs(items) do
                                pasteInto(item, propName, entry)
                            end
                        end
                    end
                end
            end
            local slots = ClipSlots.session()
            for propName, entry in pairs(placed) do
                eachSlotItem(propName, function(item)
                    slots:write(item, propName, entry.value, entry.handles)
                end)
            end
            slots:finish()
            ChangeHistoryService:SetWaypoint("Part-Icles: Clip Paste")
            takeSnapshots()
            local resel = {}
            for _, v in ipairs(ctx.currentTransformed) do
                table.insert(resel, v)
            end
            for _, v in ipairs(ctx.selectedPEs) do
                table.insert(resel, v)
            end
            for _, v in ipairs(ctx.selectedTrails) do
                table.insert(resel, v)
            end
            for _, v in ipairs(ctx.selectedBeamNatives or {}) do
                table.insert(resel, v)
            end
            task.defer(function()
                selection:Set(resel)
            end)
        end)
    end

    -- Shifter

    local function applyShift(op)
        local val = tonumber(UI.ShiftInput and UI.ShiftInput.Text)
        if not val then
            return
        end
        -- inf, nan and huge values would give unusable graphs.
        if val ~= val or math.abs(val) > 1e10 then
            return
        end
        if op == "/" and val == 0 then
            return
        end
        local scaleEnv = UI.EnvelopeToggle and UI.EnvelopeToggle:GetAttribute("IsOn") or false
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Shift")
        local selectedProps = findSelectedProps(UI.ShifterScroll)
        local ptm = TP.propTypeMapShifter
        local slots = ClipSlots.session()
        local function shiftValue(value, clamp)
            return QOL.shiftValue(op, val, value, scaleEnv, clamp)
        end
        local byType = {}
        for _, propName in ipairs(selectedProps) do
            if ClipSlots.parse(propName) then
                eachSlotItem(propName, function(item)
                    slots:shift(item, propName, shiftValue)
                end)
                continue
            end
            local types = ptm[propName]
            if not types then
                continue
            end
            for _, typeName in ipairs(types) do
                if not byType[typeName] then
                    byType[typeName] = {}
                end
                table.insert(byType[typeName], propName)
            end
        end
        for typeName, props in pairs(byType) do
            if typeName == "PE" then
                QOL.shiftPEs(ctx.selectedPEs, props, op, val, scaleEnv)
            else
                local items = ctx[ITEM_KEYS[typeName]]
                if items then
                    QOL.shiftItems(items, props, op, val, scaleEnv)
                end
            end
        end
        slots:finish()
        ChangeHistoryService:SetWaypoint("Part-Icles: Shift")
        takeSnapshots()
        local resel = {}
        for _, v in ipairs(ctx.currentTransformed) do
            table.insert(resel, v)
        end
        for _, v in ipairs(ctx.selectedPEs) do
            table.insert(resel, v)
        end
        for _, v in ipairs(ctx.selectedTrails) do
            table.insert(resel, v)
        end
        for _, v in ipairs(ctx.selectedBeamNatives or {}) do
            table.insert(resel, v)
        end
        task.defer(function()
            selection:Set(resel)
        end)
    end

    if UI.ShiftMul then
        Connections["ShiftMul"] = UI.ShiftMul.Activated:Connect(function()
            applyShift("x")
        end)
    end
    if UI.ShiftDiv then
        Connections["ShiftDiv"] = UI.ShiftDiv.Activated:Connect(function()
            applyShift("/")
        end)
    end
    if UI.ShiftAdd then
        Connections["ShiftAdd"] = UI.ShiftAdd.Activated:Connect(function()
            applyShift("+")
        end)
    end
    if UI.ShiftSub then
        Connections["ShiftSub"] = UI.ShiftSub.Activated:Connect(function()
            applyShift("-")
        end)
    end

    -- Scan / Fix / Migrate

    local pendingFixItems = {}
    local pendingMigrateItems = {}

    local function updateFixBanner(items)
        if not UI or not UI.FixBanner then
            return
        end
        local fixList, migrateList = {}, {}
        for _, obj in ipairs(items) do
            -- As Migrate.scanAll: an item of the first format (a Factors or BakedFactors
            -- child) has no Transformed.
            if
                not (
                    obj:GetAttribute("Transformed")
                    or obj:FindFirstChild("Factors")
                    or obj:FindFirstChild("BakedFactors")
                )
            then
                continue
            end
            local issues = Migrate.getIssues(obj)
            if #issues > 0 then
                local fmt = Migrate.detect(obj)
                if fmt and fmt ~= "new" then
                    table.insert(migrateList, obj)
                else
                    table.insert(fixList, obj)
                end
            end
        end
        pendingFixItems = fixList
        pendingMigrateItems = migrateList
        local total = #fixList + #migrateList
        if total > 0 then
            local parts = {}
            if #fixList > 0 then
                table.insert(parts, #fixList .. " to fix")
            end
            if #migrateList > 0 then
                table.insert(parts, #migrateList .. " to migrate")
            end
            UI.FixCountLabel.Text = table.concat(parts, ", ")
            if #migrateList > 0 and #fixList > 0 then
                UI.FixTitleLabel.Text = "Issues Found"
            elseif #migrateList > 0 then
                UI.FixTitleLabel.Text = "Migration Needed"
            else
                UI.FixTitleLabel.Text = "Issues Found"
            end
            UI.FixButton.Visible = #fixList > 0
            UI.MigrateButton.Visible = #migrateList > 0
            UI.FixBanner.Visible = true
        else
            UI.FixBanner.Visible = false
        end
    end
    result.updateFixBanner = updateFixBanner

    if UI.Scan then
        Connections["Scan"] = UI.Scan.Activated:Connect(function()
            local fixList, oldList = Migrate.scanAll()
            local all = {}
            for _, v in ipairs(fixList) do
                table.insert(all, v)
            end
            for _, v in ipairs(oldList) do
                table.insert(all, v)
            end
            if #all > 0 then
                selection:Set(all)
                local msg = "Part-Icles: Scan found "
                local parts = {}
                if #fixList > 0 then
                    table.insert(parts, #fixList .. " with issues")
                end
                if #oldList > 0 then
                    table.insert(parts, #oldList .. " needing migration")
                end
                Log.print(msg .. table.concat(parts, ", "))
            else
                Log.print("Part-Icles: Scan complete  -  no issues found")
                if UI.FixBanner then
                    UI.FixBanner.Visible = false
                end
            end
        end)
    end

    if UI.FixButton then
        Connections["FixBtn"] = UI.FixButton.Activated:Connect(function()
            if #pendingFixItems == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Fix")
            local fixed = 0
            for _, obj in ipairs(pendingFixItems) do
                if Migrate.fix(obj) then
                    fixed = fixed + 1
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Fix")
            Log.print("Part-Icles: Fixed " .. fixed .. " items")
            for _, obj in ipairs(pendingFixItems) do
                ctx.connectPartEnabled(obj)
                ctx.connectRenderTemplateSync(obj)
            end
            updateFixBanner(ctx.currentTransformed)
            task.defer(function()
                ctx.Selection:Set(ctx.Selection:Get())
            end)
        end)
    end

    if UI.MigrateButton then
        Connections["MigrateBtn"] = UI.MigrateButton.Activated:Connect(function()
            if #pendingMigrateItems == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Migrate")
            local migrated = 0
            for _, obj in ipairs(pendingMigrateItems) do
                if Migrate.convert(obj) then
                    migrated = migrated + 1
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Migrate")
            Log.print("Part-Icles: Migrated " .. migrated .. " items (speed x10, drag/accel adjusted for new physics)")
            for _, obj in ipairs(pendingMigrateItems) do
                ctx.connectPartEnabled(obj)
                ctx.connectRenderTemplateSync(obj)
            end
            updateFixBanner(ctx.currentTransformed)
            task.defer(function()
                ctx.Selection:Set(ctx.Selection:Get())
            end)
        end)
    end

    -- The most Blender states and decal layers one selected item has, per kind: { most,
    -- byType }.
    local KIND_NAMES = {}
    for kindName in pairs(ClipSlots.KINDS) do
        table.insert(KIND_NAMES, kindName)
    end
    table.sort(KIND_NAMES)
    local function slotCounts()
        local counts = {}
        for _, kindName in ipairs(KIND_NAMES) do
            local most, byType = ClipSlots.count(kindName, function(typeName)
                return ctx[ITEM_KEYS[typeName]]
            end)
            counts[kindName] = { most = most, byType = byType }
        end
        return counts
    end
    local function countsKey(counts)
        local parts = {}
        for _, kindName in ipairs(KIND_NAMES) do
            for _, typeName in ipairs(ClipSlots.KINDS[kindName].types) do
                table.insert(parts, counts[kindName].byType[typeName] or 0)
            end
        end
        return table.concat(parts, ",")
    end
    -- nil for a row without a key; a state's or layer's row also needs a selected item
    -- with that place.
    local function rowApplies(row, ptm, activeTypes, counts)
        local propName = row:GetAttribute("PropKey")
        if not propName then
            local lbl = row:FindFirstChildWhichIsA("TextLabel")
            if lbl then
                propName = lbl.Text
            end
        end
        if not propName then
            return nil
        end
        local types = ptm[propName]
        local show = false
        if types then
            for _, t in ipairs(types) do
                if activeTypes[t] then
                    show = true
                    break
                end
            end
        end
        local slotKind = row:GetAttribute("SlotKind")
        if show and slotKind then
            local most = 0
            for _, t in ipairs(types) do
                if activeTypes[t] then
                    most = math.max(most, counts[slotKind].byType[t] or 0)
                end
            end
            show = (row:GetAttribute("SlotIndex") or 0) <= most
        end
        return show
    end
    -- A place's rows are made the first time a selection has it, and show while one does.
    local function filterTogglesBySelection(scrollFrame, ptm, groups, shifting, counts)
        if not scrollFrame then
            return
        end
        for kindName, count in pairs(counts) do
            ClipSlots.ensureGroups(groups, kindName, count.most, shifting, ptm)
        end
        local activeTypes = {}
        for typeName, key in pairs(ITEM_KEYS) do
            if ctx[key] and #ctx[key] > 0 then
                activeTypes[typeName] = true
            end
        end
        local anySelected = next(activeTypes) ~= nil
        for _, desc in ipairs(scrollFrame:GetDescendants()) do
            if desc:IsA("Frame") and desc:GetAttribute("PropRow") then
                local show = rowApplies(desc, ptm, activeTypes, counts)
                if show ~= nil then
                    desc.Visible = anySelected and show
                end
            end
        end
        if anySelected then
            local sectionHits = {}
            for _, desc in ipairs(scrollFrame:GetDescendants()) do
                if desc:IsA("Frame") and desc:GetAttribute("PropRow") and desc.Visible then
                    local cur = desc.Parent
                    while cur and cur ~= scrollFrame do
                        sectionHits[cur] = true
                        cur = cur.Parent
                    end
                end
            end
            for _, desc in ipairs(scrollFrame:GetDescendants()) do
                if desc:IsA("Frame") and (desc.Name:match("Section$") or desc.Name:match("Sub$")) then
                    desc.Visible = sectionHits[desc] or false
                end
            end
            for _, s in ipairs(scrollFrame:GetChildren()) do
                if s:IsA("Frame") then
                    s.Visible = sectionHits[s] or false
                end
            end
        else
            for _, desc in ipairs(scrollFrame:GetDescendants()) do
                if desc:IsA("Frame") and (desc.Name:match("Section$") or desc.Name:match("Sub$")) then
                    desc.Visible = false
                end
            end
            for _, s in ipairs(scrollFrame:GetChildren()) do
                if s:IsA("Frame") then
                    s.Visible = false
                end
            end
        end
    end
    local function reapplySearch(box)
        if not box or box.Text == "" then
            return
        end
        -- The filter changed visibility behind the search: its snapshot is dropped, then
        -- the text is set again so the search re-runs on the new visibility.
        TP.invalidateSearchSnapshot(box)
        local t = box.Text
        box.Text = ""
        box.Text = t
    end
    local lastCounts = nil
    result.refreshClipShifterFilter = function()
        local counts = slotCounts()
        lastCounts = countsKey(counts)
        filterTogglesBySelection(UI.ClipboardScroll, TP.propTypeMap, UI.ClipboardGroups, false, counts)
        filterTogglesBySelection(UI.ShifterScroll, TP.propTypeMapShifter, UI.ShifterGroups, true, counts)
        reapplySearch(UI.ClipSearch)
        reapplySearch(UI.ShiftSearch)
    end
    -- A state or layer added or removed without a selection change. Once a frame at most,
    -- and only when a count changed (a fill runs on every edit).
    local slotsPending = false
    ctx.refreshClipShifterSlots = function()
        if slotsPending then
            return
        end
        slotsPending = true
        task.defer(function()
            slotsPending = false
            if countsKey(slotCounts()) ~= lastCounts then
                result.refreshClipShifterFilter()
            end
        end)
    end
    -- Before the first selection event, so the lists never show every category.
    result.refreshClipShifterFilter()

    return result
end
