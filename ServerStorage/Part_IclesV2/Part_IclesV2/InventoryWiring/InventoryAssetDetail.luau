--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The details panel, the tiles' 3D previews and the insert of a saved asset entry.
-- Returns { showAssetDetail, insertAssetEntry, cancelInsertPrompt, closeDetail,
-- getCurrentEntry, setupCellViewport, clearCellViewport, startCellRotation,
-- stopCellRotation, clearAllCellViewports, clearCache, getClassCategories,
-- showViewportPreview, clearViewport }. viewOptions = { cacheKey, firstOnly }: other
-- entry kinds (InventoryMeshFramesDetail) preview through the same cache with a prefixed
-- key and only their first instance.

local EventsSchema = require(script.Parent.Parent.Modules.Part.EventsSchema)
local Log = require(script.Parent.Parent.Modules.Part.Log)
local Selection = game:GetService("Selection")

return function(ctx, refreshGrid, clearSelection)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UIBuilder = ctx.UIBuilder
    local LocalInventoryData = ctx.LocalInventoryData
    local InventoryData = ctx.InventoryData
    local RunService = game:GetService("RunService")

    local _currentEntry = nil
    local _detailConn = nil

    local _previewCache = {} -- [entryName] = {Instance array}
    local _cacheOrder = {} -- least recent first
    local MAX_CACHE = 20

    local function _evictOldest()
        while #_cacheOrder > MAX_CACHE do
            local oldest = table.remove(_cacheOrder, 1)
            if _previewCache[oldest] then
                for _, inst in ipairs(_previewCache[oldest]) do
                    pcall(inst.Destroy, inst)
                end
                _previewCache[oldest] = nil
            end
        end
    end

    local function getCachedPreview(entry, cacheKey)
        cacheKey = cacheKey or entry.name
        if _previewCache[cacheKey] then
            for i, n in ipairs(_cacheOrder) do
                if n == cacheKey then
                    table.remove(_cacheOrder, i)
                    break
                end
            end
            _cacheOrder[#_cacheOrder + 1] = cacheKey
            return _previewCache[cacheKey]
        end
        local ok, instances = pcall(LocalInventoryData.deserializeAsset, entry.data)
        if ok and instances then
            _previewCache[cacheKey] = instances
            _cacheOrder[#_cacheOrder + 1] = cacheKey
            _evictOldest()
            return instances
        end
        return nil
    end

    local function clearCache()
        for _, v in pairs(_previewCache) do
            for _, inst in ipairs(v) do
                pcall(inst.Destroy, inst)
            end
        end
        _previewCache = {}
        _cacheOrder = {}
    end

    local function clearViewportContent(vpf)
        for _, ch in ipairs(vpf:GetChildren()) do
            if not ch:IsA("Camera") then
                ch:Destroy()
            end
        end
    end

    local function ensureCamera(vpf)
        local cam = vpf:FindFirstChildOfClass("Camera")
        if not cam then
            cam = Instance.new("Camera")
            cam.FieldOfView = 40
            cam.Parent = vpf
        end
        vpf.CurrentCamera = cam
        return cam
    end

    local function populateViewport(vpf, sourceInstances, firstOnly)
        clearViewportContent(vpf)
        local cam = ensureCamera(vpf)
        local wm = Instance.new("WorldModel")
        wm.Parent = vpf
        local lastIndex = firstOnly and math.min(1, #sourceInstances) or #sourceInstances
        for i = 1, lastIndex do
            local inst = sourceInstances[i]
            local ok, clone = pcall(inst.Clone, inst)
            if ok and clone then
                clone.Parent = wm
            end
        end
        local center, dist = Vector3.new(), 5
        local parts = {}
        for _, desc in ipairs(wm:GetDescendants()) do
            if desc:IsA("BasePart") then
                parts[#parts + 1] = desc
            end
        end
        if #parts > 0 then
            local minV = Vector3.new(math.huge, math.huge, math.huge)
            local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
            for _, p in ipairs(parts) do
                local pos, hs = p.Position, p.Size * 0.5
                minV = Vector3.new(
                    math.min(minV.X, pos.X - hs.X),
                    math.min(minV.Y, pos.Y - hs.Y),
                    math.min(minV.Z, pos.Z - hs.Z)
                )
                maxV = Vector3.new(
                    math.max(maxV.X, pos.X + hs.X),
                    math.max(maxV.Y, pos.Y + hs.Y),
                    math.max(maxV.Z, pos.Z + hs.Z)
                )
            end
            center = (minV + maxV) * 0.5
            dist = (maxV - minV).Magnitude * 1.5
            if dist < 3 then
                dist = 3
            end
        end
        cam.CFrame = CFrame.lookAt(center + Vector3.new(dist * 1.0, dist * 0.6, dist * 1.0), center)
        return cam, center, dist
    end

    local function startRotation(cam, center, dist)
        local angle = 0
        return RunService.Heartbeat:Connect(function(dt)
            angle = angle + dt * 0.8
            local x = math.cos(angle) * dist * 1.2
            local z = math.sin(angle) * dist * 1.2
            cam.CFrame = CFrame.lookAt(center + Vector3.new(x, dist * 0.6, z), center)
        end)
    end

    -- Fills vpf from the cache and returns the rotation connection, or nil when the entry
    -- cannot be decoded.
    local function showViewportPreview(vpf, entry, viewOptions)
        viewOptions = viewOptions or {}
        local instances = getCachedPreview(entry, viewOptions.cacheKey)
        if not instances then
            return nil
        end
        local cam, center, dist = populateViewport(vpf, instances, viewOptions.firstOnly)
        return startRotation(cam, center, dist)
    end

    -- Tile previews

    local _cellRotations = {} -- [pool] = { conn, angle, center, dist }
    local _deserializeQueue = {}
    local _deserializing = 0
    -- Decoding an asset blocks; two at a time keeps scrolling smooth without starving the
    -- queue.
    local MAX_CONCURRENT = 2
    local _generation = 0 -- bumped by clearAll, so tasks in flight drop their result

    local function processQueue()
        while #_deserializeQueue > 0 and _deserializing < MAX_CONCURRENT do
            _deserializing = _deserializing + 1
            local item = table.remove(_deserializeQueue, 1)
            local gen = _generation
            local expectedName = item.entry.name
            -- A tile reused or hidden before its turn skips the decode. Compared by entry
            -- table, since two assets can share a name.
            if not (item.pool.viewport and item.pool.viewport.Visible and item.pool._entry == item.entry) then
                -- A loop, not recursion: thousands of stale entries would overflow the
                -- stack.
                _deserializing = _deserializing - 1
                continue
            end
            task.spawn(function()
                if gen ~= _generation then
                    _deserializing = _deserializing - 1
                    return
                end
                local viewOptions = item.viewOptions
                local cached = getCachedPreview(item.entry, viewOptions.cacheKey)
                -- The tile may have been reused during the decode.
                if cached and item.pool.viewport and item.pool.viewport.Visible and item.pool._entry == item.entry then
                    local cam, center, dist = populateViewport(item.pool.viewport, cached, viewOptions.firstOnly)
                    _cellRotations[item.pool] = _cellRotations[item.pool] or {}
                    _cellRotations[item.pool].center = center
                    _cellRotations[item.pool].dist = dist
                end
                _deserializing = _deserializing - 1
                if gen == _generation then
                    processQueue()
                end
            end)
        end
    end

    local function stopCellRotation(pool)
        local state = _cellRotations[pool]
        if state and state.conn then
            state.conn:Disconnect()
            state.conn = nil
        end
    end

    local function setupCellViewport(pool, entry, viewOptions)
        if not pool or not entry or not entry.data then
            return
        end
        viewOptions = viewOptions or {}
        -- Behind the ImageButton, which still takes input.
        if not pool.viewport then
            local Th = UIBuilder.Theme
            local vp = Instance.new("ViewportFrame")
            vp.Name = "VP"
            -- Outside Classic the tile's size, corner and backing are the builder's
            -- (InventoryLayout).
            local skin = UI.InvSkin
            local tile = skin and skin.metrics.Tile or 68
            vp.BackgroundColor3 = Th.BlobBg
            vp.Size = UDim2.new(0, tile, 0, tile)
            vp.BorderSizePixel = 0
            vp.Ambient = Color3.new(0.5, 0.5, 0.5)
            vp.LightColor = Color3.new(1, 1, 1)
            vp.LightDirection = Vector3.new(-1, -1, -1)
            vp.Visible = false
            vp.ZIndex = 0
            Instance.new("UICorner", vp).CornerRadius = UDim.new(0, skin and skin.metrics.TileCorner or 4)
            vp.Parent = pool.wrapper
            pool.viewport = vp
            if skin then
                vp.BackgroundTransparency = 1
            else
                local themed = UIBuilder.getThemed and UIBuilder.getThemed()
                if themed then
                    table.insert(themed.blobs, vp)
                end
            end
        end
        stopCellRotation(pool)
        clearViewportContent(pool.viewport)
        -- The image stays, transparent, to take hover and clicks.
        pool.img.Image = ""
        pool.img.BackgroundTransparency = 1
        pool.viewport.Visible = true
        local cached = _previewCache[viewOptions.cacheKey or entry.name]
        if cached then
            local cam, center, dist = populateViewport(pool.viewport, cached, viewOptions.firstOnly)
            _cellRotations[pool] = { angle = 0, center = center, dist = dist }
        else
            _cellRotations[pool] = { angle = 0 }
            table.insert(_deserializeQueue, { pool = pool, entry = entry, viewOptions = viewOptions })
            processQueue()
        end
    end

    local function clearCellViewport(pool)
        if not pool then
            return
        end
        stopCellRotation(pool)
        if pool.viewport then
            clearViewportContent(pool.viewport)
            pool.viewport.Visible = false
        end
        if pool.img then
            pool.img.BackgroundTransparency = 1
        end
        _cellRotations[pool] = nil
    end

    local function startCellRotation(pool)
        if not pool or not pool.viewport or not pool.viewport.Visible then
            return
        end
        stopCellRotation(pool)
        local cam = pool.viewport:FindFirstChildOfClass("Camera")
        if not cam then
            return
        end
        local state = _cellRotations[pool] or {}
        _cellRotations[pool] = state
        if not state.center or not state.dist then
            return
        end
        local angle = state.angle or 0
        state.conn = RunService.Heartbeat:Connect(function(dt)
            angle = angle + dt * 0.8
            state.angle = angle
            local x = math.cos(angle) * state.dist * 1.2
            local z = math.sin(angle) * state.dist * 1.2
            cam.CFrame = CFrame.lookAt(state.center + Vector3.new(x, state.dist * 0.6, z), state.center)
        end)
    end

    local function clearAllCellViewports()
        for pool in pairs(_cellRotations) do
            clearCellViewport(pool)
        end
        _cellRotations = {}
        _deserializeQueue = {}
        _generation = _generation + 1
    end

    -- Details panel

    local function positionDetailPanel()
        ctx.util.positionPanelBeside(UI.InventoryPanel, UI.InvDetail, 4)
    end

    local function stopDetailPreview()
        if _detailConn then
            _detailConn:Disconnect()
            _detailConn = nil
        end
        if UI.InvAssetViewport then
            clearViewportContent(UI.InvAssetViewport)
        end
    end
    -- A hidden details panel stops spinning its preview.
    Connections["InvAssetPreviewStop"] = UI.InvDetail:GetPropertyChangedSignal("Visible"):Connect(function()
        if not UI.InvDetail.Visible then
            stopDetailPreview()
        end
    end)

    local function showAssetDetail(entry)
        stopDetailPreview()
        _currentEntry = entry
        UI.InvDetailName.Text = entry.name or ""
        UI.InvDetailName.TextEditable = entry.isCustom == true
        if UI.InvDetailEditIcon then
            UI.InvDetailEditIcon.Visible = entry.isCustom == true
        end
        if UI.InvDetailIDLabel then
            UI.InvDetailIDLabel.Text = "Class"
        end
        UI.InvDetailID.Text = entry.className or "Instance"
        if UI.InvDetailKeywordsLabel then
            UI.InvDetailKeywordsLabel.Text = "Location"
        end
        if entry.parentPath then
            UI.InvDetailKeywords.Text = "Path: " .. entry.parentPath
        elseif entry.paths then
            local unique = {}
            for _, p in ipairs(entry.paths) do
                unique[p] = true
            end
            local count = 0
            for _ in pairs(unique) do
                count = count + 1
            end
            UI.InvDetailKeywords.Text = count .. " path(s)"
        else
            local dataLen = entry.data and #entry.data or 0
            UI.InvDetailKeywords.Text = string.format("%.1f KB compressed", dataLen / 1024)
        end
        local infoText = (entry.className or "Instance") .. " asset"
        if entry.itemCount then
            infoText = infoText .. " (" .. entry.itemCount .. " items)"
        end
        UI.InvDetailInfo.Text = infoText
        if UI.InvDetailGrid then
            UI.InvDetailGrid.Visible = false
        end
        if UI.InvDetailGridLabel then
            UI.InvDetailGridLabel.Visible = false
        end
        if UI.InvDetailPreview then
            UI.InvDetailPreview.Visible = false
        end
        local vpf = UI.InvAssetViewport
        if vpf then
            vpf.Visible = true
            _detailConn = showViewportPreview(vpf, entry)
        end
        local isFav = InventoryData.isFavourite(entry.name)
        UI.InvFavBtn.Text = isFav and "Favourited!" or "Favourite"
        UI.InvFavBtn.TextColor3 = isFav and UIBuilder.Theme.Gold or UIBuilder.Theme.MutedGold
        if UI.InvFavBtn then
            UI.InvFavBtn.Visible = true
        end
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = entry.isCustom == true
        end
        -- Events inside an imported asset are untrusted. Trust acts on the selected
        -- items, which after an insert are the inserted ones.
        if UI.InvTrustBtn then
            UI.InvTrustBtn.Visible = true
        end
        positionDetailPanel()
        UI.InvDetail.Visible = true
    end

    local cancelInsertPromptFwd
    local function closeDetail()
        stopDetailPreview()
        UI.InvDetail.Visible = false
        _currentEntry = nil
        if UI.InvDetailPreview then
            UI.InvDetailPreview.Visible = true
        end
        if UI.InvAssetViewport then
            UI.InvAssetViewport.Visible = false
        end
        if clearSelection then
            clearSelection()
        end
        if cancelInsertPromptFwd then
            cancelInsertPromptFwd()
        end
    end

    -- Insert paths

    local function resolvePath(pathStr)
        if not pathStr or pathStr == "" then
            return workspace
        end
        local segments = string.split(pathStr, ".")
        local current = game
        for i, name in ipairs(segments) do
            local child = current:FindFirstChild(name)
            if not child then
                local parentName = current == game and "game" or current.Name
                return nil, pathStr, name, parentName
            end
            current = child
        end
        return current
    end

    local function createPathFolders(pathStr)
        local segments = string.split(pathStr, ".")
        local current = game
        for _, name in ipairs(segments) do
            local child = current:FindFirstChild(name)
            if not child then
                child = Instance.new("Folder")
                child.Name = name
                child.Parent = current
            end
            current = child
        end
        return current
    end

    -- -> resolvedParents, errors
    local function validatePaths(entry, instances)
        local resolvedParents, errors = {}, {}
        if entry.paths then
            for i, inst in ipairs(instances) do
                local path = entry.paths[i]
                if path then
                    local parent, fullPath, missingName, missingAt = resolvePath(path)
                    if parent then
                        resolvedParents[i] = parent
                    else
                        errors[#errors + 1] =
                            { name = inst.Name, path = fullPath, missing = missingName, at = missingAt }
                    end
                else
                    resolvedParents[i] = workspace
                end
            end
        elseif entry.parentPath then
            local parent, fullPath, missingName, missingAt = resolvePath(entry.parentPath)
            if parent then
                for i in ipairs(instances) do
                    resolvedParents[i] = parent
                end
            else
                errors[#errors + 1] = { name = entry.name, path = fullPath, missing = missingName, at = missingAt }
            end
        else
            for i in ipairs(instances) do
                resolvedParents[i] = workspace
            end
        end
        return resolvedParents, errors
    end

    -- Every parent is already checked.
    local function doInsert(instances, resolvedParents, entryName)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Insert Asset")
        for i, inst in ipairs(instances) do
            inst.Parent = resolvedParents[i]
        end
        ChangeHistoryService:SetWaypoint("Part-Icles: Insert Asset")
        ctx.Selection:Set(instances)
        InventoryData.addRecent(entryName)
    end

    local _errorFrame = nil
    local _pendingInsertInstances = nil
    local function dismissErrorFrame()
        if _errorFrame then
            pcall(_errorFrame.Destroy, _errorFrame)
            _errorFrame = nil
        end
    end
    -- Also destroys instances decoded but never inserted.
    local function cancelInsertPrompt()
        dismissErrorFrame()
        if _pendingInsertInstances then
            for _, inst in ipairs(_pendingInsertInstances) do
                pcall(function()
                    if inst and not inst.Parent then
                        inst:Destroy()
                    end
                end)
            end
            _pendingInsertInstances = nil
        end
    end
    cancelInsertPromptFwd = cancelInsertPrompt

    local function showInsertPrompt(errors, instances, entry)
        local sg = UI.InventoryPanel and UI.InventoryPanel:FindFirstAncestorOfClass("ScreenGui")
        if not sg then
            for _, err in ipairs(errors) do
                Log.warn("Part-Icles: missing path " .. err.path)
            end
            return
        end
        dismissErrorFrame()
        local Th = UIBuilder.Theme
        local frame = Instance.new("Frame")
        frame.Name = "InsertErrors"
        frame.BackgroundColor3 = Color3.new(0.15, 0.05, 0.05)
        frame.BackgroundTransparency = 0.1
        frame.Size = UDim2.new(0, 420, 0, 0)
        frame.AutomaticSize = Enum.AutomaticSize.Y
        frame.AnchorPoint = Vector2.new(0.5, 0)
        frame.Position = UDim2.new(0.5, 0, 0, 8)
        frame.BorderSizePixel = 0
        frame.ZIndex = 100
        frame.Parent = sg
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
        local s = Instance.new("UIStroke")
        s.Color = Color3.new(0.8, 0.2, 0.2)
        s.Thickness = 1
        s.Parent = frame
        local ly = Instance.new("UIListLayout")
        ly.Padding = UDim.new(0, 2)
        ly.SortOrder = Enum.SortOrder.LayoutOrder
        ly.Parent = frame
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.Parent = frame
        local header = Instance.new("TextLabel")
        header.BackgroundTransparency = 1
        header.Text = "Insert failed \u{2014} missing directories:"
        header.TextColor3 = Color3.new(1, 0.3, 0.3)
        header.Font = Th.Font
        header.TextSize = 11
        header.Size = UDim2.new(1, 0, 0, 14)
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.LayoutOrder = 0
        header.Parent = frame
        for i, err in ipairs(errors) do
            local lbl = Instance.new("TextLabel")
            lbl.BackgroundTransparency = 1
            lbl.Text = "\u{2717} '"
                .. err.name
                .. "' \u{2014} '"
                .. err.path
                .. "' (missing: '"
                .. err.missing
                .. "' in "
                .. err.at
                .. ")"
            lbl.TextColor3 = Color3.new(1, 0.6, 0.6)
            lbl.Font = Th.Font
            lbl.TextSize = 10
            lbl.Size = UDim2.new(1, 0, 0, 13)
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextWrapped = true
            lbl.AutomaticSize = Enum.AutomaticSize.Y
            lbl.LayoutOrder = i
            lbl.Parent = frame
        end
        local promptLbl = Instance.new("TextLabel")
        promptLbl.BackgroundTransparency = 1
        promptLbl.Text = "Create missing folders and insert?"
        promptLbl.TextColor3 = Color3.new(1, 0.85, 0.5)
        promptLbl.Font = Th.Font
        promptLbl.TextSize = 10
        promptLbl.Size = UDim2.new(1, 0, 0, 16)
        promptLbl.TextXAlignment = Enum.TextXAlignment.Left
        promptLbl.LayoutOrder = 100
        promptLbl.Parent = frame
        local btnRow = Instance.new("Frame")
        btnRow.BackgroundTransparency = 1
        btnRow.Size = UDim2.new(1, 0, 0, 22)
        btnRow.LayoutOrder = 101
        btnRow.Parent = frame
        local bly = Instance.new("UIListLayout")
        bly.FillDirection = Enum.FillDirection.Horizontal
        bly.Padding = UDim.new(0, 6)
        bly.SortOrder = Enum.SortOrder.LayoutOrder
        bly.Parent = btnRow
        local function makeActionBtn(text, color, lo)
            local b = Instance.new("TextButton")
            b.BackgroundColor3 = color
            b.BackgroundTransparency = 0.3
            b.Text = text
            b.TextColor3 = Color3.new(1, 1, 1)
            b.Font = Th.Font
            b.TextSize = 10
            -- White on a coloured fill is not a theme text colour: ThemeApply's colour
            -- walk skips it.
            b:SetAttribute("_noColorRemap", true)
            b.AutomaticSize = Enum.AutomaticSize.X
            b.Size = UDim2.new(0, 0, 1, 0)
            b.LayoutOrder = lo
            b.BorderSizePixel = 0
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
            local bp = Instance.new("UIPadding")
            bp.PaddingLeft = UDim.new(0, 8)
            bp.PaddingRight = UDim.new(0, 8)
            bp.Parent = b
            b.Parent = btnRow
            return b
        end
        local createBtn = makeActionBtn("Create & Insert", Color3.new(0.2, 0.6, 0.3), 0)
        local cancelBtn = makeActionBtn("Cancel", Color3.new(0.4, 0.2, 0.2), 1)
        _errorFrame = frame
        _pendingInsertInstances = instances
        createBtn.Activated:Connect(function()
            dismissErrorFrame()
            _pendingInsertInstances = nil
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Create Dirs")
            local pathsToCreate = {}
            if entry.paths then
                for _, p in ipairs(entry.paths) do
                    if p then
                        pathsToCreate[p] = true
                    end
                end
            elseif entry.parentPath then
                pathsToCreate[entry.parentPath] = true
            end
            for path in pairs(pathsToCreate) do
                createPathFolders(path)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Create Dirs")
            local resolvedParents, reErrors = validatePaths(entry, instances)
            if #reErrors > 0 then
                for _, inst in ipairs(instances) do
                    inst:Destroy()
                end
                Log.warn("Part-Icles: Still missing paths after creation")
                return
            end
            doInsert(instances, resolvedParents, entry.name)
        end)
        cancelBtn.Activated:Connect(function()
            dismissErrorFrame()
            _pendingInsertInstances = nil
            for _, inst in ipairs(instances) do
                inst:Destroy()
            end
        end)
    end

    -- All or nothing: one missing path asks before anything is inserted.

    local function insertAssetEntry(entry)
        if not entry or not entry.data then
            return
        end
        local ok, instances = pcall(LocalInventoryData.deserializeAsset, entry.data)
        if not ok or not instances or #instances == 0 then
            Log.warn("Part-Icles: Failed to deserialize asset")
            return
        end

        local resolvedParents, errors = validatePaths(entry, instances)

        if #errors > 0 then
            showInsertPrompt(errors, instances, entry)
            return
        end

        doInsert(instances, resolvedParents, entry.name)
    end

    if UI.InvDeleteBtn then
        Connections["InvAssetDelete"] = UI.InvDeleteBtn.Activated:Connect(function()
            if not _currentEntry or _currentEntry._type ~= "asset" then
                return
            end
            LocalInventoryData.removeAsset(_currentEntry.name)
            closeDetail()
            refreshGrid()
        end)
    end

    -- Trusts every event of the selected transformed items and their descendants.
    if UI.InvTrustBtn then
        Connections["InvAssetTrust"] = UI.InvTrustBtn.Activated:Connect(function()
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Trust Asset")
            local trusted = 0
            local function visit(inst)
                if inst:GetAttribute("Transformed") then
                    if EventsSchema.trustAllEvents(inst) then
                        trusted += 1
                    end
                end
                for _, child in ipairs(inst:GetChildren()) do
                    visit(child)
                end
            end
            for _, root in ipairs(Selection:Get()) do
                visit(root)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Trust Asset")
            UI.InvTrustBtn.Text = trusted > 0 and ("Trusted " .. trusted) or "Nothing to trust"
            task.delay(1.2, function()
                if UI.InvTrustBtn then
                    UI.InvTrustBtn.Text = "Trust Asset"
                end
            end)
        end)
    end

    local function getClassCategories(assets)
        local seen, cats = {}, {}
        for _, a in ipairs(assets) do
            local cn = a.className or "Instance"
            if not seen[cn] then
                seen[cn] = true
                cats[#cats + 1] = cn
            end
        end
        table.sort(cats)
        return cats
    end

    return {
        showAssetDetail = showAssetDetail,
        insertAssetEntry = insertAssetEntry,
        closeDetail = closeDetail,
        getCurrentEntry = function()
            return _currentEntry
        end,
        setupCellViewport = setupCellViewport,
        clearCellViewport = clearCellViewport,
        startCellRotation = startCellRotation,
        stopCellRotation = stopCellRotation,
        clearAllCellViewports = clearAllCellViewports,
        clearCache = clearCache,
        getClassCategories = getClassCategories,
        cancelInsertPrompt = cancelInsertPrompt,
        showViewportPreview = showViewportPreview,
        clearViewport = clearViewportContent
    }
end
