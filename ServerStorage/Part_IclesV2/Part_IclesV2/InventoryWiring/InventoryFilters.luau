--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The Inventory's Filters menu: the order row (InventoryOrder, saved in the "InventoryOrder"
    setting), All, a row per category of the active list, and in the local texture list a row per
    custom filter (Modules/LocalFilters) with rename and remove tools, then a New row.
    initFilters(ctx, active, getMode, refreshGrid, assetApi)
        -> { clear, close, rebuild, highlight, order, cycleOrder, toggle }
    `active` (option name -> true) is InventoryWiring's own table, read by its search: it is only
    changed in place, so both keep the one table.
]]

local InventoryOrder = require(script.Parent.InventoryOrder)
local LocalFilters = require(script.Parent.Parent.Modules.LocalFilters)
local EditMenu = require(script.Parent.Parent.Modules.UIBuilder.InventoryLayout.EditMenu)

-- Classic's menu is as wide as its button; custom filters need room for a name and two
-- tools.
local CLASSIC_WIDTH = 94
local CLASSIC_WIDTH_CUSTOM = 200
local CLASSIC_RIGHT_MARGIN = 8
-- How long a remove tool waits for its second click.
local CONFIRM_SECONDS = 3

return function(ctx, active, getMode, refreshGrid, assetApi)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder
    local InventoryData = ctx.InventoryData
    local LocalInventoryData = ctx.LocalInventoryData
    -- nil in Classic; otherwise the builder makes the options and paints their states.
    local skin = UI.InvSkin

    local _filterOpen, _filterBtns, _filterAllBtn = false, {}, nil
    -- Option name -> the text its row shows; the name itself when absent.
    local _labels = {}
    local orderMode = InventoryOrder.valid(ctx.plugin:GetSetting("InventoryOrder"))
    local buildFilterOptions

    local function clear()
        table.clear(active)
    end

    local function closeFilter()
        _filterOpen = false
        if UI.InvFilterDropdown then
            UI.InvFilterDropdown.Visible = false
        end
    end

    local function highlightFilters()
        local Th = UIBuilder.Theme
        local hasAny = next(active) ~= nil
        if skin then
            if _filterAllBtn then
                skin.setOptionActive(_filterAllBtn, "All", not hasAny)
            end
            for cat, btn in pairs(_filterBtns) do
                skin.setOptionActive(btn, _labels[cat] or cat, active[cat] == true)
            end
            return
        end
        if _filterAllBtn then
            local allOn = not hasAny
            _filterAllBtn.Text = allOn and "All  \u{2713}" or "All"
            _filterAllBtn.TextColor3 = allOn and Th.BrightGold or Th.MutedGold
            _filterAllBtn.BackgroundTransparency = allOn and 0.15 or Th.BlobAlpha
        end
        for cat, btn in pairs(_filterBtns) do
            local on = active[cat]
            local label = _labels[cat] or cat
            btn.Text = on and (label .. "  \u{2713}") or label
            btn.TextColor3 = on and Th.BrightGold or Th.MutedGold
            btn.BackgroundTransparency = on and 0.15 or Th.BlobAlpha
        end
    end

    local function _makeFilterOpt(dd, name, lo, Th)
        if skin then
            return skin.makeMenuOption(dd, name, lo)
        end
        local o = Instance.new("TextButton")
        o.Name = name
        o.BackgroundColor3 = Th.BlobBg
        o.BackgroundTransparency = Th.BlobAlpha
        o.Text = name
        o.TextColor3 = Th.MutedGold
        o.Font = Th.Font
        o.TextSize = 9
        o.Size = UDim2.new(1, 0, 0, 18)
        o.LayoutOrder = lo
        o.BorderSizePixel = 0
        o.ZIndex = 31
        o.Parent = dd
        Instance.new("UICorner", o).CornerRadius = UDim.new(0, 3)
        local themed = UIBuilder.getThemed and UIBuilder.getThemed()
        if themed then
            table.insert(themed.blobs, o)
        end
        return o
    end

    local function toggle(name)
        active[name] = (active[name] == nil) and true or nil
        highlightFilters()
        refreshGrid()
    end

    -- Shows `input` over its row with `text` in it; `commit(text)` runs when Enter ends
    -- the edit.
    local function wireInput(key, input, commit)
        Connections["InvFO_" .. key] = input.FocusLost:Connect(function(enterPressed)
            input.Visible = false
            if enterPressed then
                commit(input.Text)
            end
        end)
        return function(text)
            input.Text = text
            input.Visible = true
            input:CaptureFocus()
        end
    end

    -- Not a filter: never ticked.
    local orderRow = nil
    local function cycleOrder()
        orderMode = InventoryOrder.next(orderMode)
        ctx.plugin:SetSetting("InventoryOrder", orderMode)
        if orderRow and orderRow.Parent then
            orderRow.Text = InventoryOrder.label(orderMode)
        end
        refreshGrid()
    end
    local function addOrderRow(dd, Th)
        orderRow = _makeFilterOpt(dd, "Order", 0, Th)
        orderRow.Text = InventoryOrder.label(orderMode)
        Connections["InvFO_Order"] = orderRow.Activated:Connect(cycleOrder)
    end

    -- Removing a filter leaves its textures in the inventory.
    local function addCustomRow(dd, name, layoutOrder, Th)
        local row = _makeFilterOpt(dd, name, layoutOrder, Th)
        row.TextTruncate = Enum.TextTruncate.AtEnd
        _filterBtns[name] = row
        _labels[name] = name .. " (" .. LocalFilters.count(name) .. ")"
        Connections["InvFO_Custom" .. layoutOrder] = row.Activated:Connect(function()
            toggle(name)
        end)

        local renameTool, removeTool = EditMenu.addRowTools(row)
        local showInput = wireInput("Rename" .. layoutOrder, EditMenu.makeInput(row, "Filter name"), function(text)
            local renamed = LocalFilters.rename(name, text)
            if renamed and renamed ~= name then
                active[renamed] = active[name]
                active[name] = nil
            end
            buildFilterOptions()
            refreshGrid()
        end)
        Connections["InvFO_RenameTool" .. layoutOrder] = renameTool.Activated:Connect(function()
            showInput(name)
        end)

        local asked = false
        Connections["InvFO_RemoveTool" .. layoutOrder] = removeTool.Activated:Connect(function()
            if not asked then
                asked = true
                removeTool.Text = "Delete?"
                task.delay(CONFIRM_SECONDS, function()
                    if removeTool.Parent then
                        asked = false
                        removeTool.Text = "Delete"
                    end
                end)
                return
            end
            LocalFilters.remove(name)
            active[name] = nil
            buildFilterOptions()
            refreshGrid()
        end)
    end

    local function addNewRow(dd, layoutOrder, Th)
        local row = _makeFilterOpt(dd, "NewFilter", layoutOrder, Th)
        row.Text = "+ New filter"
        local showInput = wireInput("New", EditMenu.makeInput(row, "Filter name, then Enter"), function(text)
            if LocalFilters.create(text) then
                buildFilterOptions()
            else
                row.Text = "+ New filter (name taken or empty)"
            end
        end)
        Connections["InvFO_NewRow"] = row.Activated:Connect(function()
            showInput("")
        end)
    end

    function buildFilterOptions()
        local dd = UI.InvFilterDropdown
        if not dd then
            return
        end
        for _, ch in ipairs(dd:GetChildren()) do
            if ch:IsA("TextButton") then
                ch:Destroy()
            end
        end
        Connections:removePrefix("InvFO_")
        _filterBtns = {}
        _labels = {}
        _filterAllBtn = nil
        local Th = UIBuilder.Theme
        local mode = getMode()
        local hasCustom = mode == "local_textures"
        if not skin then
            local width = hasCustom and CLASSIC_WIDTH_CUSTOM or CLASSIC_WIDTH
            dd.Size = UDim2.new(0, width, 0, dd.Size.Y.Offset)
            dd.Position = UDim2.new(1, -(width + CLASSIC_RIGHT_MARGIN), 0, dd.Position.Y.Offset)
        end
        addOrderRow(dd, Th)
        _filterAllBtn = _makeFilterOpt(dd, "All", 1, Th)
        if not skin then
            _filterAllBtn.BackgroundTransparency = 0.15
            _filterAllBtn.TextColor3 = Th.BrightGold
        end
        Connections["InvFO_All"] = _filterAllBtn.Activated:Connect(function()
            clear()
            highlightFilters()
            refreshGrid()
        end)
        local useCategories = mode == "remote_textures"
        local cats = {}
        local isAsset = mode == "local_assets" or mode == "remote_assets"
        if useCategories then
            local groups = InventoryData.getGroupedCategories()
            for _, g in ipairs(groups) do
                for _, c in ipairs(g.children) do
                    cats[#cats + 1] = c
                end
            end
        elseif isAsset then
            local assets = mode == "local_assets" and LocalInventoryData.getAssets() or InventoryData.getAssetCache()
            cats = assetApi.getClassCategories(assets)
            cats[#cats + 1] = "Favourites"
        else
            cats = { "Favourites" }
        end
        for i, cat in ipairs(cats) do
            _filterBtns[cat] = _makeFilterOpt(dd, cat, i + 1, Th)
            Connections["InvFO_" .. i] = _filterBtns[cat].Activated:Connect(function()
                toggle(cat)
            end)
        end
        if hasCustom then
            local layoutOrder = #cats + 1
            for _, name in ipairs(LocalFilters.names()) do
                layoutOrder += 1
                addCustomRow(dd, name, layoutOrder, Th)
            end
            addNewRow(dd, layoutOrder + 1, Th)
        end
        highlightFilters()
    end

    -- Outside Classic the filter button is a drawn icon and carries no text.
    if UI.InvFilterBtn and not skin then
        UI.InvFilterBtn.Text = "Filters \u{25BC}"
    end
    if UI.InvFilterBtn then
        Connections["InvFilterToggle"] = UI.InvFilterBtn.Activated:Connect(function()
            _filterOpen = not _filterOpen
            if UI.InvFilterDropdown then
                UI.InvFilterDropdown.Visible = _filterOpen
            end
        end)
    end

    return {
        clear = clear,
        close = closeFilter,
        rebuild = buildFilterOptions,
        highlight = highlightFilters,
        order = function()
            return orderMode
        end,
        cycleOrder = cycleOrder,
        toggle = toggle
    }
end
