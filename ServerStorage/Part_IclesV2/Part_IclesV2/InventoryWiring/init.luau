--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The Inventory panel: modes, tabs, search, layout, toolbar, import and export. The grid
-- is in Grid, the Filters menu in InventoryFilters, the multi-select strip in
-- InventorySelect.
local initDetailWiring = require(script.InventoryDetailWiring)
local initFlipbookDetail = require(script.InventoryFlipbookDetail)
local initMeshFramesDetail = require(script.InventoryMeshFramesDetail)
local initAssetDetail = require(script.InventoryAssetDetail)
local initSelect = require(script.InventorySelect)
local initSidebar = require(script.InventorySidebar)
local initFilters = require(script.InventoryFilters)
local initUpload = require(script.InventoryUpload)
local initGrid = require(script.Grid)
local InventoryOrder = require(script.InventoryOrder)
local GridText = require(script.GridText)
local LocalFilters = require(script.Parent.Modules.LocalFilters)
local MiniSlider = require(script.Parent.Modules.UIBuilder.MiniSlider)
local Log = require(script.Parent.Modules.Part.Log)
local LocalMeshFrames = require(script.Parent.Modules.LocalMeshFrames)
return function(ctx)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder
    local pluginn = ctx.plugin
    local InventoryData = ctx.InventoryData
    local LocalInventoryData = ctx.LocalInventoryData
    if not UI.InventoryPanel or not InventoryData then
        return
    end
    -- nil in Classic. Otherwise the builder (UIBuilder/InventoryLayout) owns tile, list
    -- and menu geometry, and the Classic numbers in this folder are Classic's alone.
    local skin = UI.InvSkin
    local THUMB_SIZE = 68
    local THUMB_PAD = 8
    local NAME_H = 14
    if skin then
        THUMB_SIZE = skin.metrics.Tile
        THUMB_PAD = skin.metrics.TileGap
        NAME_H = skin.metrics.TileName
    end
    local CELL_W = THUMB_SIZE + THUMB_PAD
    local CELL_H = (THUMB_SIZE + NAME_H) + THUMB_PAD

    -- Shared with Grid.
    local shared = {
        THUMB_SIZE = THUMB_SIZE,
        THUMB_PAD = THUMB_PAD,
        CELL_W = CELL_W,
        CELL_H = CELL_H,
        thumbPool = {},
        poolSize = 0,
        animEntries = {},
        currentResults = {},
        selectedResultIdx = nil,
        detailApi = nil,
        flipbookApi = nil,
        meshFramesApi = nil,
        assetApi = nil,
        selectApi = nil
    }

    local _activeMode = "remote_textures"
    local _activeTab = "All"
    -- Shared with InventoryFilters, which only ever empties it in place.
    local _activeFilters = {}
    local _searchDebounce = nil
    local refreshGrid, sidebar, filters
    local closeImportDrop, updateImportLabel
    local _groupMode, _dirsMode = false, false
    local _onInvHide = nil

    local Grid = initGrid(ctx, shared)

    -- Every UIScale from the panel up to the ScreenGui, so cell maths stay in logical
    -- pixels.
    local function getScale()
        local scale = 1
        local node = UI.InventoryPanel
        while node and node:IsA("GuiBase2d") do
            local us = node:FindFirstChildOfClass("UIScale")
            if us then
                scale = scale * us.Scale
            end
            node = node.Parent
        end
        return math.max(scale, 0.01)
    end
    local function getCols()
        local w = UI.InvGrid.AbsoluteSize.X / getScale()
        return math.max(math.floor((w + THUMB_PAD) / CELL_W), 1)
    end
    shared.getScale = getScale
    shared.getCols = getCols

    -- Previews while dragging; on release scales the panel and its detail popup together.
    -- Saved per user.
    local scaleSlider = UI.InvScaleSlider
    if scaleSlider and UI.InvScale then
        local function applyScale(value)
            UI.InvScale.Scale = value
            if UI.InvDetailScale then
                UI.InvDetailScale.Scale = value
            end
        end
        local saved = tonumber(pluginn:GetSetting("InventoryScale"))
        scaleSlider.set(saved and math.clamp(saved, 0.3, 1.5) or 1, true)
        applyScale(scaleSlider.get())
        MiniSlider.bindPanelScale(scaleSlider, UI.InventoryPanel, UIBuilder.Theme, function(value)
            applyScale(value)
            pluginn:SetSetting("InventoryScale", value)
            Grid.updateVisibleThumbs()
        end)
    end

    local _invToggle = UI.Toggles and UI.Toggles.inventoryToggle
    local function setInvVisible(vis)
        ctx.inventoryToggleEnabled = vis
        pluginn:SetSetting("ShowInventory", vis)
        if not vis and _onInvHide then
            _onInvHide()
        end
        UI.InventoryPanel.Visible = vis
        if not vis and UI.InvDetail then
            UI.InvDetail.Visible = false
        end
    end
    -- The ToggleInventory shortcut takes the same path. The toolbar toggle lights from
    -- the panel's Visible by itself (UIBuilder followPanel).
    ctx.setInventoryVisible = setInvVisible
    if _invToggle then
        if pluginn:GetSetting("ShowInventory") ~= true then
            ctx.inventoryToggleEnabled = false
        end
        setInvVisible(ctx.inventoryToggleEnabled)
        -- The panel can also be hidden by the tray or Reset Layout.
        Connections["InvToggle"] = _invToggle.Activated:Connect(function()
            setInvVisible(not UI.InventoryPanel.Visible)
        end)
    end
    if UI.InventoryClose then
        Connections["InvClose"] = UI.InventoryClose.Activated:Connect(function()
            setInvVisible(false)
        end)
    end

    local _allTabs = { "Static", "Flipbook", "Favourites", "Recents" }
    local _tabRefs =
        { Static = UI.TabStatic, Flipbook = UI.TabFlipbook, Favourites = UI.TabFavourites, Recents = UI.TabRecents }
    -- Classic has no All tab; elsewhere it is the way back from a tab.
    if UI.TabAll then
        UI.TabAll.Visible = skin ~= nil
    end
    local function selectTab(tab)
        _activeTab = tab
        local Th = UIBuilder.Theme
        if skin then
            skin.setActiveTab(_tabRefs[tab] or UI.TabAll)
            refreshGrid(true)
            return
        end
        for _, name in ipairs(_allTabs) do
            local ref = _tabRefs[name]
            if ref then
                ref.TextColor3 = (tab == name) and Th.Gold or Th.MutedGold
            end
        end
        refreshGrid(true)
    end
    for _, name in ipairs(_allTabs) do
        local ref = _tabRefs[name]
        if ref then
            Connections["InvTab_" .. name] = ref.Activated:Connect(function()
                selectTab(name)
            end)
        end
    end
    if skin and UI.TabAll then
        Connections["InvTab_All"] = UI.TabAll.Activated:Connect(function()
            selectTab("All")
        end)
    end
    local _texOnlyTabs = { Static = true, Flipbook = true }
    local function setTabsForMode(mode)
        local showAll = mode == "remote_textures"
        local showFavRec = mode == "remote_flipbooks"
        for _, name in ipairs(_allTabs) do
            local ref = _tabRefs[name]
            if ref then
                ref.Visible = showAll or (showFavRec and not _texOnlyTabs[name])
            end
        end
    end

    Connections["InvSearch"] = UI.InvSearch:GetPropertyChangedSignal("Text"):Connect(function()
        if _searchDebounce then
            task.cancel(_searchDebounce)
        end
        _searchDebounce = task.delay(0.2, function()
            _searchDebounce = nil
            refreshGrid()
        end)
    end)

    local detailApi = initDetailWiring(ctx, function()
        refreshGrid()
    end, Grid.clearSelection)
    local flipbookApi = initFlipbookDetail(ctx, function()
        refreshGrid()
    end, Grid.clearSelection)
    shared.assetApi = initAssetDetail(ctx, function()
        refreshGrid()
    end, Grid.clearSelection)
    local meshFramesApi = initMeshFramesDetail(ctx, function()
        refreshGrid()
    end, Grid.clearSelection, shared.assetApi)
    shared.meshFramesApi = meshFramesApi
    shared.selectApi = initSelect(ctx, function()
        refreshGrid()
    end, function()
        return shared.currentResults
    end, {
        -- The Edit menu changed these textures: the Filters menu counts them again, and
        -- open details show the new grid.
        edited = function(entries)
            filters.rebuild()
            local open = detailApi.getDetailEntry()
            if open and UI.InvDetail.Visible and table.find(entries, open) then
                detailApi.showDetail(open)
            end
        end
    })
    shared.detailApi = detailApi
    shared.flipbookApi = flipbookApi
    local assetApi = shared.assetApi
    local selectApi = shared.selectApi
    local showDetail = detailApi.showDetail
    if UI.InvInsertBtn then
        Connections["InvInsert"] = UI.InvInsertBtn.Activated:Connect(function()
            local e = detailApi.getDetailEntry()
                or flipbookApi.getCurrentEntry()
                or assetApi.getCurrentEntry()
                or meshFramesApi.getCurrentEntry()
            if not e then
                return
            end
            if e._type == "meshflipbook" then
                flipbookApi.insertFlipbookEntry(e)
            elseif e._type == "asset" then
                assetApi.insertAssetEntry(e)
            elseif e._type == "meshframes" then
                meshFramesApi.insertMeshFramesEntry(e)
            else
                detailApi.insertEntry(e)
            end
            local oc = UI.InvInsertBtn.BackgroundColor3
            UI.InvInsertBtn.BackgroundColor3 = UIBuilder.Theme.Green
            UI.InvInsertBtn.Text = "Inserted!"
            task.delay(1.2, function()
                if UI.InvInsertBtn then
                    UI.InvInsertBtn.BackgroundColor3 = oc
                    UI.InvInsertBtn.Text = "Insert"
                end
            end)
        end)
    end
    if UI.InvFavBtn then
        Connections["InvFav"] = UI.InvFavBtn.Activated:Connect(function()
            local e = detailApi.getDetailEntry()
                or flipbookApi.getCurrentEntry()
                or assetApi.getCurrentEntry()
                or meshFramesApi.getCurrentEntry()
            if not e then
                return
            end
            local fid = e.id or e.name
            InventoryData.toggleFavourite(fid)
            local isFav = InventoryData.isFavourite(fid)
            UI.InvFavBtn.Text = isFav and "Favourited!" or "Favourite"
            UI.InvFavBtn.TextColor3 = isFav and UIBuilder.Theme.Gold or UIBuilder.Theme.MutedGold
            refreshGrid()
        end)
    end
    if UI.InvDetailName then
        Connections["InvDetailRename"] = UI.InvDetailName.FocusLost:Connect(function()
            local e = detailApi.getDetailEntry()
                or flipbookApi.getCurrentEntry()
                or assetApi.getCurrentEntry()
                or meshFramesApi.getCurrentEntry()
            if not e then
                return
            end
            local newName = UI.InvDetailName.Text
            if newName == "" then
                UI.InvDetailName.Text = e.name
                return
            end
            if newName == e.name then
                return
            end
            if e._type == "meshflipbook" then
                LocalInventoryData.renameFlipbook(e.name, newName)
            elseif e._type == "asset" then
                LocalInventoryData.renameAsset(e.name, newName)
            elseif e._type == "meshframes" then
                LocalMeshFrames.rename(e.name, newName)
            elseif e.isCustom then
                LocalInventoryData.renameTexture(e.id, newName)
            else
                return
            end
            e.name = newName
            refreshGrid()
        end)
    end
    -- Local textures only.
    if UI.InvDetailGrid then
        Connections["InvDetailGrid"] = UI.InvDetailGrid.FocusLost:Connect(function()
            local e = detailApi.getDetailEntry()
            if not e then
                return
            end
            local hadColumns, hadRows = GridText.of(e)
            if not e.isCustom then
                UI.InvDetailGrid.Text = GridText.format(hadColumns, hadRows)
                return
            end
            -- The same reading as the Edit menu's Grid field.
            local valid, columns, rows = GridText.parse(UI.InvDetailGrid.Text)
            if not valid or (columns == hadColumns and rows == hadRows) then
                UI.InvDetailGrid.Text = GridText.format(hadColumns, hadRows)
                return
            end
            LocalInventoryData.setTextureGrid(e.id, columns, rows)
            detailApi.showDetail(e)
            refreshGrid()
        end)
    end

    -- Search and a filter click can ask in quick succession: a call during a refresh is
    -- queued, and queued calls collapse into one.
    local _refreshing = false
    local _refreshPending = false
    function refreshGrid(resetScroll)
        if _refreshing then
            _refreshPending = true
            return
        end
        _refreshing = true
        shared.selectedResultIdx = nil
        local query = UI.InvSearch and UI.InvSearch.Text or ""
        if _activeMode == "remote_textures" then
            if _activeTab == "Recents" then
                shared.currentResults = InventoryData.getRecents()
            else
                shared.currentResults = InventoryData.search(query, _activeFilters, _activeTab)
            end
        elseif _activeMode == "remote_flipbooks" then
            shared.currentResults = InventoryData.searchFlipbooks(query)
            if _activeTab == "Favourites" then
                local f = {}
                for _, e in ipairs(shared.currentResults) do
                    if InventoryData.isFavourite(e.name) then
                        f[#f + 1] = e
                    end
                end
                shared.currentResults = f
            end
        elseif _activeMode == "local_textures" then
            shared.currentResults = LocalInventoryData.searchTextures(query)
        elseif _activeMode == "local_flipbooks" then
            shared.currentResults = LocalInventoryData.searchFlipbooks(query)
        elseif _activeMode == "local_meshframes" then
            shared.currentResults = LocalMeshFrames.search(query)
        elseif _activeMode == "local_assets" then
            shared.currentResults = LocalInventoryData.searchAssets(query)
        elseif _activeMode == "remote_assets" then
            shared.currentResults = InventoryData.searchAssets(query)
        else
            shared.currentResults = {}
        end
        if _activeFilters["Favourites"] and _activeMode ~= "remote_textures" then
            local f = {}
            for _, e in ipairs(shared.currentResults) do
                if InventoryData.isFavourite(e.id or e.name) then
                    f[#f + 1] = e
                end
            end
            shared.currentResults = f
        end
        if _activeMode == "local_textures" then
            local kept = {}
            for _, entry in ipairs(shared.currentResults) do
                if LocalFilters.passes(_activeFilters, entry.id) then
                    kept[#kept + 1] = entry
                end
            end
            shared.currentResults = kept
        end
        local isAssetMode = _activeMode == "local_assets" or _activeMode == "remote_assets"
        if isAssetMode and next(_activeFilters) then
            local classFilters = {}
            local hasClass = false
            for k in pairs(_activeFilters) do
                if k ~= "Favourites" then
                    classFilters[k] = true
                    hasClass = true
                end
            end
            if hasClass then
                local f = {}
                for _, e in ipairs(shared.currentResults) do
                    if classFilters[e.className] then
                        f[#f + 1] = e
                    end
                end
                shared.currentResults = f
            end
        end
        -- Recents keep their own order, newest first. Sorting works on a copy: the
        -- results may be the stored inventory itself.
        if not (_activeMode == "remote_textures" and _activeTab == "Recents") then
            shared.currentResults = InventoryOrder.sorted(shared.currentResults, filters.order())
        end
        if UI.InvLoadingFrame then
            local st, le = InventoryData.getLoadStatus()
            local isR = _activeMode == "remote_textures"
            if isR and st == "loading" then
                UI.InvLoadingFrame.Visible = true
                UI.InvLoadingLabel.Text = "Loading..."
                UI.InvErrorLabel.Visible = false
                UI.InvRetryBtn.Visible = false
            elseif isR and st == "error" then
                UI.InvLoadingFrame.Visible = true
                UI.InvLoadingLabel.Text = "Failed to load"
                UI.InvErrorLabel.Text = le or ""
                UI.InvErrorLabel.Visible = true
                UI.InvRetryBtn.Visible = true
            else
                UI.InvLoadingFrame.Visible = #shared.currentResults == 0
                UI.InvLoadingLabel.Text = #shared.currentResults == 0 and "No items" or ""
                UI.InvErrorLabel.Visible = false
                UI.InvRetryBtn.Visible = false
            end
        end
        if UI.InvResultCount then
            UI.InvResultCount.Text = #shared.currentResults > 0 and (#shared.currentResults .. " items") or ""
        end
        local cols = getCols()
        local totalRows = math.ceil(#shared.currentResults / cols)
        UI.InvGrid.CanvasSize = UDim2.new(0, 0, 0, totalRows * CELL_H)
        if resetScroll then
            UI.InvGrid.CanvasPosition = Vector2.new(0, 0)
        end
        Grid.updateVisibleThumbs()
        _refreshing = false
        if _refreshPending then
            _refreshPending = false
            refreshGrid(resetScroll)
        end
    end

    local _scrollDebounce = nil
    Connections["InvScroll"] = UI.InvGrid:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if _scrollDebounce then
            task.cancel(_scrollDebounce)
        end
        _scrollDebounce = task.delay(0.03, function()
            _scrollDebounce = nil
            Grid.updateVisibleThumbs()
        end)
    end)
    if skin then
        -- The grid resizes with the bars docked under it; more rows may come into view.
        Connections["InvGridResize"] = UI.InvGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if _scrollDebounce then
                task.cancel(_scrollDebounce)
            end
            _scrollDebounce = task.delay(0.03, function()
                _scrollDebounce = nil
                Grid.updateVisibleThumbs()
            end)
        end)
    end
    local _activeThreads = {}
    local function trackSpawn(fn)
        local t = task.spawn(fn)
        table.insert(_activeThreads, t)
        return t
    end
    _onInvHide = function()
        Grid.releaseImages()
        if assetApi then
            assetApi.clearAllCellViewports()
            if assetApi.cancelInsertPrompt then
                assetApi.cancelInsertPrompt()
            end
        end
        if _searchDebounce then
            task.cancel(_searchDebounce)
            _searchDebounce = nil
        end
        if _scrollDebounce then
            task.cancel(_scrollDebounce)
            _scrollDebounce = nil
        end
        for _, t in ipairs(_activeThreads) do
            pcall(task.cancel, t)
        end
        _activeThreads = {}
        if ctx._closeInvImportDialog then
            ctx._closeInvImportDialog()
        end
    end
    -- Heartbeat connections outlive ScreenGui:Destroy.
    ctx._inventoryCleanup = _onInvHide
    -- Every way the panel leaves the screen stops its animations: close, minimize, Reset,
    -- and parking on another workspace.
    Connections["InvPanelShown"] = UI.InventoryPanel:GetPropertyChangedSignal("Visible"):Connect(function()
        if UI.InventoryPanel.Visible then
            Grid.updateVisibleThumbs()
            return
        end
        _onInvHide()
        if UI.InvDetail then
            UI.InvDetail.Visible = false
        end
    end)
    Connections["InvPanelParked"] = UI.InventoryPanel:GetAttributeChangedSignal("_workspaceParked"):Connect(function()
        if UI.InventoryPanel:GetAttribute("_workspaceParked") then
            Grid.stopAnimations()
        elseif UI.InventoryPanel.Visible then
            Grid.updateVisibleThumbs()
        end
    end)

    local LY_CONTENT_Y = 28
    local LY_SEARCH_H = 26
    local LY_TAB_H = 24
    local LY_TOOL_H = 24
    local LY_GAP = 4
    local LY_SIDEBAR_W = 110
    local function updateLayout()
        local pSize = UI.InventoryPanel.Size
        local panelW = pSize.X.Offset
        local panelH = pSize.Y.Offset
        local isLocal = _activeMode == "local_textures"
            or _activeMode == "local_flipbooks"
            or _activeMode == "local_assets"
            or _activeMode == "local_meshframes"
        for _, k in ipairs({ "InvToolbar", "InvToolImport" }) do
            if UI[k] then
                UI[k].Visible = isLocal
            end
        end
        if UI.InvToolUpload then
            UI.InvToolUpload.Visible = isLocal and _activeMode ~= "local_assets" and _activeMode ~= "local_meshframes"
        end
        if UI.InvToolDissect then
            UI.InvToolDissect.Visible = _activeMode == "local_flipbooks"
        end
        if UI.InvImportArrow then
            UI.InvImportArrow.Visible = _activeMode == "local_assets"
        end
        if UI.InvImportDropdown then
            UI.InvImportDropdown.Visible = false
        end
        if UI.InvFilterBtn then
            UI.InvFilterBtn.Visible = true
        end
        if UI.InvFilterDropdown then
            UI.InvFilterDropdown.Visible = false
        end
        local y = LY_CONTENT_Y + LY_SEARCH_H + LY_GAP
        local hasTabs = _activeMode == "remote_textures" or _activeMode == "remote_flipbooks"
        -- Outside Classic the builder lays the panel out; only what shows is decided
        -- here.
        if skin then
            skin.layout(hasTabs)
            return
        end
        if hasTabs then
            y = y + LY_TAB_H + LY_GAP
        end
        if UI.InvToolbar then
            UI.InvToolbar.Size = UDim2.new(0, panelW - LY_SIDEBAR_W - 20, 0, LY_TOOL_H)
            UI.InvToolbar.Position = UDim2.new(0, LY_SIDEBAR_W + 8, 0, y)
            if UI.InvToolbar.Visible then
                y = y + LY_TOOL_H + LY_GAP
            end
        end
        if UI.InvGrid then
            UI.InvGrid.Position = UDim2.new(0, LY_SIDEBAR_W + 8, 0, y)
            UI.InvGrid.Size = UDim2.new(0, panelW - LY_SIDEBAR_W - 20, 0, panelH - y - 8)
        end
        if UI.InvSidebar then
            UI.InvSidebar.Size = UDim2.new(0, LY_SIDEBAR_W, 0, panelH - LY_CONTENT_Y - 32)
        end
        local FILTER_W = 68
        local contentX = LY_SIDEBAR_W + 8
        local searchW = panelW - LY_SIDEBAR_W - 20 - FILTER_W - 4
        if UI.InvSearch and UI.InvSearch.Parent then
            UI.InvSearch.Parent.Size = UDim2.new(0, searchW, 0, LY_SEARCH_H)
        end
        if UI.InvFilterBtn then
            UI.InvFilterBtn.Position = UDim2.new(0, contentX + searchW + 4, 0, LY_CONTENT_Y)
        end
        if UI.TabStatic and UI.TabStatic.Parent then
            UI.TabStatic.Parent.Size = UDim2.new(0, panelW - LY_SIDEBAR_W - 20, 0, LY_TAB_H)
        end
    end
    Connections["InvPanelResize"] = UI.InventoryPanel:GetPropertyChangedSignal("Size"):Connect(function()
        updateLayout()
        Grid.updateVisibleThumbs()
    end)

    filters = initFilters(ctx, _activeFilters, function()
        return _activeMode
    end, function()
        refreshGrid(true)
    end, assetApi)
    local closeFilter, buildFilterOptions, highlightFilters = filters.close, filters.rebuild, filters.highlight

    sidebar = initSidebar(ctx, {
        onModeChange = function(mode)
            -- Viewport modes share assetApi's decode cache and cell viewports, dropped on
            -- leaving them.
            local wasAsset = _activeMode == "remote_assets"
                or _activeMode == "local_assets"
                or _activeMode == "local_meshframes"
            local isAsset = mode == "remote_assets" or mode == "local_assets" or mode == "local_meshframes"
            _activeMode = mode
            filters.clear()
            _groupMode = false
            _dirsMode = false
            -- With the All tab shown, a list opens on it.
            if skin then
                _activeTab = "All"
                skin.setActiveTab(UI.TabAll)
            end
            closeImportDrop()
            updateImportLabel()
            if detailApi then
                detailApi.closeDetail()
            end
            if flipbookApi then
                flipbookApi.closeDetail()
            end
            if meshFramesApi then
                meshFramesApi.closeDetail()
            end
            if assetApi then
                if assetApi.closeDetail then
                    assetApi.closeDetail()
                end
                if wasAsset and not isAsset then
                    assetApi.clearCache()
                    assetApi.clearAllCellViewports()
                end
            end
            if selectApi then
                selectApi.clearAll()
            end
            closeFilter()
            buildFilterOptions()
            highlightFilters()
            setTabsForMode(mode)
            updateLayout()
            refreshGrid(true)
        end,
        onCategorySelect = function()
            filters.clear()
            closeFilter()
            highlightFilters()
            refreshGrid(true)
        end
    })

    -- Every descendant with a non-empty Texture (Decal, Beam, Trail, ImageLabel, PE ...),
    -- so a Folder or Model adds everything inside.
    local function _collectTexturedFromSelection(rootArray)
        local out, seen = {}, {}
        for _, obj in ipairs(rootArray) do
            local okT, tex = pcall(function()
                return obj.Texture
            end)
            if okT and tex and typeof(tex) == "string" and tex ~= "" and not seen[obj] then
                seen[obj] = true
                out[#out + 1] = obj
            end
            for _, desc in ipairs(obj:GetDescendants()) do
                local okD, texD = pcall(function()
                    return desc.Texture
                end)
                if okD and texD and typeof(texD) == "string" and texD ~= "" and not seen[desc] then
                    seen[desc] = true
                    out[#out + 1] = desc
                end
            end
        end
        return out
    end
    if UI.InvToolImport then
        Connections["InvToolImport"] = UI.InvToolImport.Activated:Connect(function()
            local sel = ctx.Selection:Get()
            if _activeMode == "local_textures" then
                local imported = 0
                local candidates = _collectTexturedFromSelection(sel)
                -- One save for the batch; the pcall keeps the batch flag from sticking if
                -- one add fails.
                LocalInventoryData.beginBatch()
                local ok, err = pcall(function()
                    for _, obj in ipairs(candidates) do
                        local id = obj.Texture:match("%d+")
                        if id and LocalInventoryData.addTexture(id, obj.Name) then
                            imported = imported + 1
                        end
                    end
                end)
                LocalInventoryData.endBatch()
                if not ok then
                    Log.warn("[Part-Icles] local texture import error: " .. tostring(err))
                end
                if UI.InvImportStatus then
                    UI.InvImportStatus.Text = "Imported " .. imported .. " textures"
                end
            elseif _activeMode == "local_assets" then
                trackSpawn(function()
                    local result = _groupMode and LocalInventoryData.importAssetGroupFromSelection(sel, _dirsMode)
                        or LocalInventoryData.importAssetFromSelection(sel, _dirsMode)
                    if UI.InvImportStatus then
                        UI.InvImportStatus.Text = "Imported " .. result.imported .. ", skipped " .. result.skipped
                    end
                    sidebar.rebuild()
                    refreshGrid()
                end)
                return
            elseif _activeMode == "local_meshframes" then
                trackSpawn(function()
                    local result = LocalMeshFrames.importFromSelection(sel)
                    if UI.InvImportStatus then
                        UI.InvImportStatus.Text = "Imported "
                            .. result.imported
                            .. ", skipped "
                            .. result.skipped
                            .. (result.note or "")
                    end
                    sidebar.rebuild()
                    refreshGrid()
                end)
                return
            else
                local result = LocalInventoryData.importFromSelection(sel)
                if UI.InvImportStatus then
                    UI.InvImportStatus.Text = "Imported " .. result.imported .. ", skipped " .. result.skipped
                end
            end
            sidebar.rebuild()
            refreshGrid()
        end)
    end
    local _importDropOpen = false
    function closeImportDrop()
        _importDropOpen = false
        if UI.InvImportDropdown then
            UI.InvImportDropdown.Visible = false
        end
        if UI.InvGrid then
            UI.InvGrid.ScrollingEnabled = true
        end
    end
    function updateImportLabel()
        if not UI.InvToolImport then
            return
        end
        local text = "Import Selected"
        if _groupMode and _dirsMode then
            text = "Import Bundle + Paths"
        elseif _groupMode then
            text = "Import Bundle"
        elseif _dirsMode then
            text = "Import + Paths"
        end
        UI.InvToolImport.Text = text
    end
    local function updateOptCheckmarks()
        if UI.InvOptBundle then
            UI.InvOptBundle.Text = (_groupMode and "\u{2611}" or "\u{2610}") .. " Bundle (import as one)"
        end
        if UI.InvOptPaths then
            UI.InvOptPaths.Text = (_dirsMode and "\u{2611}" or "\u{2610}") .. " Paths (save locations)"
        end
    end
    if UI.InvImportArrow then
        Connections["InvImportArrow"] = UI.InvImportArrow.Activated:Connect(function()
            _importDropOpen = not _importDropOpen
            if UI.InvImportDropdown then
                -- Outside Classic the menu hangs from its button.
                if UI.InvToolbar and not skin then
                    local tp = UI.InvToolbar.Position
                    local ts = UI.InvToolbar.Size
                    UI.InvImportDropdown.Position = UDim2.new(0, tp.X.Offset, 0, tp.Y.Offset + ts.Y.Offset + 2)
                end
                UI.InvImportDropdown.Visible = _importDropOpen
                if UI.InvGrid then
                    UI.InvGrid.ScrollingEnabled = not _importDropOpen
                end
            end
            updateOptCheckmarks()
        end)
    end
    if UI.InvOptBundle then
        Connections["InvOptBundle"] = UI.InvOptBundle.Activated:Connect(function()
            _groupMode = not _groupMode
            updateOptCheckmarks()
            updateImportLabel()
        end)
    end
    if UI.InvOptPaths then
        Connections["InvOptPaths"] = UI.InvOptPaths.Activated:Connect(function()
            _dirsMode = not _dirsMode
            updateOptCheckmarks()
            updateImportLabel()
        end)
    end
    local function closeImportDialog()
        if UI.InvImportDialog then
            UI.InvImportDialog.Visible = false
        end
        if UI.InvImportBackdrop then
            UI.InvImportBackdrop.Visible = false
        end
    end
    ctx._closeInvImportDialog = closeImportDialog
    if UI.InvExportImportBtn then
        Connections["InvExportImport"] = UI.InvExportImportBtn.Activated:Connect(function()
            if UI.InvImportDialog then
                UI.InvImportDialog.Visible = true
            end
            if UI.InvImportBackdrop then
                UI.InvImportBackdrop.Visible = true
            end
            if UI.InvExportBtn then
                UI.InvExportBtn.Visible = true
            end
            if UI.InvImportBtn then
                UI.InvImportBtn.Visible = true
            end
            if UI.InvImportStatus then
                UI.InvImportStatus.Text = ""
            end
        end)
    end
    if UI.InvImportBackdrop then
        Connections["InvImportBackdrop"] = UI.InvImportBackdrop.Activated:Connect(closeImportDialog)
    end
    initUpload(ctx, function()
        return _activeMode
    end, function()
        sidebar.rebuild()
        refreshGrid()
    end, function()
        refreshGrid()
    end)
    if UI.InvExportBtn then
        Connections["InvExport"] = UI.InvExportBtn.Activated:Connect(function()
            local json = LocalInventoryData.exportJSON()
            local maxTB = LocalInventoryData.getMaxTextbox()
            if #json <= maxTB then
                UI.InvImportTextBox.Text = json
                if UI.InvImportStatus then
                    UI.InvImportStatus.Text = "Exported"
                end
            else
                local compressed = LocalInventoryData.compressExport(json)
                if #compressed <= maxTB then
                    UI.InvImportTextBox.Text = compressed
                    if UI.InvImportStatus then
                        UI.InvImportStatus.Text = "Exported (compressed)"
                    end
                else
                    if UI.InvImportStatus then
                        UI.InvImportStatus.Text = "Export too large. Use Shift+Click to export subsets."
                    end
                end
            end
        end)
    end
    if UI.InvImportBtn then
        Connections["InvImport"] = UI.InvImportBtn.Activated:Connect(function()
            local text = UI.InvImportTextBox.Text
            local sourceScript = nil
            if not text or text == "" then
                local ok, uid = pcall(function()
                    return game:GetService("StudioService"):GetUserId()
                end)
                local usedKey = "UsedBy_" .. tostring(ok and uid or 0)
                for _, desc in ipairs(game:GetDescendants()) do
                    if
                        desc:GetAttribute("ExportPart_Icle")
                        and desc:IsA("LuaSourceContainer")
                        and not desc:GetAttribute(usedKey)
                    then
                        text = desc.Source
                        sourceScript = desc
                        break
                    end
                end
            end
            local decOk, json = pcall(LocalInventoryData.decompressImport, text or "")
            if not decOk then
                if UI.InvImportStatus then
                    UI.InvImportStatus.Text = "Import failed: malformed compressed data"
                end
                return
            end
            local result = LocalInventoryData.importJSON(json)
            if sourceScript and result.imported > 0 then
                local ok2, uid2 = pcall(function()
                    return game:GetService("StudioService"):GetUserId()
                end)
                sourceScript:SetAttribute("UsedBy_" .. tostring(ok2 and uid2 or 0), true)
            end
            if UI.InvImportStatus then
                UI.InvImportStatus.Text = "Imported " .. result.imported .. " items"
            end
            sidebar.rebuild()
            refreshGrid()
        end)
    end
    if UI.InvImportClose then
        Connections["InvImportClose"] = UI.InvImportClose.Activated:Connect(closeImportDialog)
    end

    if UI.InvRetryBtn then
        Connections["InvRetry"] = UI.InvRetryBtn.Activated:Connect(function()
            UI.InvRetryBtn.Visible = false
            UI.InvLoadingLabel.Text = "Retrying..."
            UI.InvErrorLabel.Visible = false
            trackSpawn(function()
                InventoryData.reload()
                sidebar.rebuild()
                buildFilterOptions()
                refreshGrid(true)
            end)
        end)
    end
    trackSpawn(function()
        -- After the UI has mounted: the fetch and JSON parse are heavy.
        task.wait(2)
        InventoryData.load()
        InventoryData.loadFlipbooks()
        InventoryData.loadAssets()
        sidebar.build()
        buildFilterOptions()
        updateLayout()
        refreshGrid(true)
    end)
    -- Theme updates: active filters override BlobAlpha.
    ctx._refreshFilterHighlights = highlightFilters
    -- What a click does, by name: other modules and the Studio checks call these, as a
    -- click cannot be simulated in edit mode.
    ctx._inventory = {
        select = selectApi,
        filters = filters,
        refresh = refreshGrid,
        showDetail = showDetail,
        pickList = sidebar.pick,
        insert = detailApi.insertEntry,
        insertFlipbook = flipbookApi.insertFlipbookEntry
    }
end
