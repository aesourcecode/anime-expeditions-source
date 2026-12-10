--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- InventoryWiring/Grid: the virtualized grid, its pool of tiles and their animations.

local SheetFrame = require(script.Parent.Parent.Modules.UIBuilder.SheetFrame)
local Preload = require(script.Parent.Parent.Modules.Part.Preload)
local GridText = require(script.Parent.GridText)

-- A local texture's tile shows the image itself: the thumbnail link of an image that is
-- not public answers with a "no image" card that reports as loaded.
local function tileImage(entry)
    local id = entry.id or "0"
    if entry.isCustom then
        return "rbxassetid://" .. id
    end
    return "rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150"
end

return function(ctx, shared)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder
    local InventoryData = ctx.InventoryData
    local RunService = game:GetService("RunService")
    local THUMB_SIZE = shared.THUMB_SIZE
    local THUMB_PAD = shared.THUMB_PAD
    local CELL_W = shared.CELL_W
    local CELL_H = shared.CELL_H
    -- nil in Classic; otherwise the builder makes the tiles (InventoryLayout/Skin).
    local skin = UI.InvSkin
    local TOOLTIP_LIFT = skin and skin.metrics.TooltipLift or 16

    local PRELOAD_BATCH = 6 -- URLs per PreloadAsync call, to avoid frame spikes

    local M = {}

    function M.stopAnimations()
        Connections:remove("InvAnim")
        shared.animEntries = {}
    end

    function M.startAnimationLoop()
        if Connections["InvAnim"] or #shared.animEntries == 0 then
            return
        end
        Connections["InvAnim"] = RunService.Heartbeat:Connect(function(dt)
            for _, e in ipairs(shared.animEntries) do
                e.acc = e.acc + dt
                if e.acc >= 1 / e.fps then
                    e.acc = e.acc % (1 / e.fps)
                    e.frame = (e.frame + 1) % e.totalFrames
                    if e._thumbUrls then
                        e.thumb.Image = e._thumbUrls[e.frame + 1]
                    elseif e.sheet then
                        e.sheet.setFrame(e.frame)
                    end
                end
            end
        end)
    end

    -- The frame view of a pooled tile, made the first time the tile shows a spritesheet.
    local function sheetOf(cell)
        if not cell.sheet then
            cell.sheet = SheetFrame.new(cell.img)
        end
        return cell.sheet
    end

    -- Lets go of every pooled tile's image, so a hidden panel keeps no texture loaded.
    function M.releaseImages()
        M.stopAnimations()
        for index = 1, shared.poolSize do
            local cell = shared.thumbPool[index]
            if cell then
                cell.img.Image = ""
                if cell.sheet then
                    cell.sheet.hide()
                end
            end
        end
    end

    function M.clearSelection()
        shared.selectedResultIdx = nil
        for i = 1, shared.poolSize do
            if shared.thumbPool[i] then
                shared.thumbPool[i].highlight.Visible = false
            end
        end
    end

    -- Classic's tile; skin.makeCell returns the same parts for the other modes.
    local function makeClassicCell(index)
        local Th = UIBuilder.Theme
        local wrapper = Instance.new("Frame")
        wrapper.Name = "TW" .. index
        wrapper.BackgroundTransparency = 1
        wrapper.Size = UDim2.new(0, CELL_W, 0, CELL_H)
        wrapper.Parent = UI.InvGrid
        local btn = Instance.new("ImageButton")
        btn.Name = "Thumb"
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Size = UDim2.new(0, THUMB_SIZE, 0, THUMB_SIZE)
        btn.ScaleType = Enum.ScaleType.Fit
        btn.Parent = wrapper
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
        local hl = Instance.new("Frame")
        hl.Name = "HL"
        hl.BackgroundColor3 = Th.Border
        hl.BackgroundTransparency = 1
        hl.Size = UDim2.new(1, 0, 1, 0)
        hl.ZIndex = 2
        hl.Visible = false
        hl.Parent = btn
        Instance.new("UICorner", hl).CornerRadius = UDim.new(0, 4)
        local hls = Instance.new("UIStroke")
        hls.Color = Th.Gold
        hls.Thickness = 2
        hls.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        hls.Transparency = 0.2
        hls.Parent = hl
        local fav = Instance.new("TextLabel")
        fav.Name = "Fav"
        fav.BackgroundTransparency = 1
        fav.Text = "\u{2605}"
        fav.TextColor3 = Th.Gold
        fav.Font = Th.Font
        fav.TextSize = 12
        fav.Size = UDim2.new(0, 14, 0, 14)
        fav.Position = UDim2.new(0, 2, 0, 1)
        fav.ZIndex = 3
        fav.Visible = false
        fav.Parent = btn
        local qi = Instance.new("TextButton")
        qi.Name = "QI"
        qi.BackgroundColor3 = Th.BlobBg
        qi.BackgroundTransparency = 0.15
        qi.Text = "+"
        qi.TextColor3 = Th.Gold
        qi.Font = Th.Font
        qi.TextSize = 11
        qi.BorderSizePixel = 0
        qi.Size = UDim2.new(0, 18, 0, 18)
        qi.Position = UDim2.new(1, -20, 1, -20)
        qi.ZIndex = 3
        qi.Visible = false
        qi.Parent = btn
        Instance.new("UICorner", qi).CornerRadius = UDim.new(1, 0)
        local qis = Instance.new("UIStroke")
        qis.Color = Th.Border
        qis.Transparency = Th.BorderAlpha
        qis.Thickness = 1
        qis.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        qis.Parent = qi
        local themed = UIBuilder.getThemed and UIBuilder.getThemed()
        if themed then
            table.insert(themed.blobs, qi)
            table.insert(themed.strokes, qis)
            table.insert(themed.strokes, hls)
        end
        local nl = Instance.new("TextLabel")
        nl.Name = "Name"
        nl.BackgroundTransparency = 1
        nl.Text = ""
        nl.TextColor3 = Th.MutedGold
        nl.Font = Th.BodyFont
        nl:SetAttribute("_noFontOverride", true)
        nl.TextSize = 8
        nl.TextTruncate = Enum.TextTruncate.AtEnd
        nl.TextXAlignment = Enum.TextXAlignment.Center
        nl.Size = UDim2.new(1, 0, 0, 12)
        nl.Position = UDim2.new(0, 0, 0, THUMB_SIZE + 1)
        nl.Parent = wrapper
        local badge = Instance.new("TextLabel")
        badge.Name = "TypeBadge"
        badge.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        badge.BackgroundTransparency = 0.25
        badge.TextColor3 = Th.MutedGold
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 7
        badge.Text = ""
        badge.BorderSizePixel = 0
        badge.Size = UDim2.new(0, 12, 0, 10)
        badge.Position = UDim2.new(0, 2, 1, -12)
        badge.ZIndex = 3
        badge.Visible = false
        badge.Parent = btn
        Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 3)
        return {
            wrapper = wrapper,
            img = btn,
            nameLabel = nl,
            highlight = hl,
            quickInsert = qi,
            favStar = fav,
            typeBadge = badge
        }
    end

    local function createThumb(index)
        local Th = UIBuilder.Theme
        local cell = skin and skin.makeCell(UI.InvGrid, index) or makeClassicCell(index)
        local wrapper, btn, qi = cell.wrapper, cell.img, cell.quickInsert
        btn.MouseButton1Down:Connect(function()
            local pe = shared.thumbPool[index]
            local selectApi = shared.selectApi
            if pe and pe._entry and selectApi and selectApi.isShiftDown() then
                selectApi.startDrag(pe._entry)
                M.updateVisibleThumbs()
                selectApi.updateStatusStrip()
            end
        end)
        btn.MouseEnter:Connect(function()
            -- Covered by another panel or a popup of this one.
            if UIBuilder.pointerBlocked and UIBuilder.pointerBlocked(btn) then
                return
            end
            if
                (UI.InvImportDropdown and UI.InvImportDropdown.Visible)
                or (UI.InvImportDialog and UI.InvImportDialog.Visible)
                or (UI.DissectDialog and UI.DissectDialog.Visible)
                or (UI.FBNameDialog and UI.FBNameDialog.Visible)
            then
                return
            end
            local pe = shared.thumbPool[index]
            local selectApi = shared.selectApi
            local assetApi = shared.assetApi
            if pe and pe._entry and selectApi and selectApi.isDragging() then
                selectApi.dragOver(pe._entry)
                M.updateVisibleThumbs()
                selectApi.updateStatusStrip()
                return
            end
            if skin then
                skin.setCellHover(cell, true)
            else
                btn.BackgroundColor3 = Th.BlobBg
                btn.BackgroundTransparency = 0.5
            end
            qi.Visible = true
            if UI.InvTooltip then
                local nl = wrapper:FindFirstChild("Name")
                local tipText = nl and nl.Text or ""
                local tipColumns, tipRows = nil, nil
                if pe and pe._entry then
                    tipColumns, tipRows = GridText.of(pe._entry)
                end
                if tipColumns then
                    tipText = tipText .. " (" .. GridText.label(tipColumns, tipRows) .. ")"
                end
                UI.InvTooltip.Text = tipText
                local a = btn.AbsolutePosition
                local p = UI.InventoryPanel.AbsolutePosition
                -- Screen pixels to the panel's units.
                local tipScale = shared.getScale()
                UI.InvTooltip.Position = UDim2.new(0, (a.X - p.X) / tipScale, 0, (a.Y - p.Y) / tipScale - TOOLTIP_LIFT)
                UI.InvTooltip.Visible = true
            end
            local entryType = pe and pe._entry and pe._entry._type
            if (entryType == "asset" or entryType == "meshframes") and assetApi then
                assetApi.startCellRotation(pe)
            end
        end)
        btn.MouseLeave:Connect(function()
            if skin then
                skin.setCellHover(cell, false)
            else
                btn.BackgroundTransparency = 1
            end
            qi.Visible = false
            if qi:GetAttribute("_ins") then
                qi:SetAttribute("_ins", nil)
                qi.Text = "+"
                qi.BackgroundColor3 = Th.BlobBg
            end
            if UI.InvTooltip then
                UI.InvTooltip.Visible = false
            end
            local pe = shared.thumbPool[index]
            local assetApi = shared.assetApi
            if pe and assetApi then
                assetApi.stopCellRotation(pe)
            end
        end)
        shared.thumbPool[index] = cell
    end

    -- Outside Classic the details bar docks under the grid and would cover a tile in the
    -- last row.
    function M.revealResult(resultIndex)
        local scale = shared.getScale()
        local row = math.floor((resultIndex - 1) / shared.getCols())
        local bottom = (row + 1) * CELL_H
        local viewHeight = UI.InvGrid.AbsoluteSize.Y / scale
        local scrollY = UI.InvGrid.CanvasPosition.Y / scale
        if bottom > scrollY + viewHeight then
            UI.InvGrid.CanvasPosition = Vector2.new(0, (bottom - viewHeight) * scale)
        end
    end

    local function ensurePool(c)
        for i = shared.poolSize + 1, c do
            createThumb(i)
        end
        if c > shared.poolSize then
            shared.poolSize = c
        end
    end

    function M.updateVisibleThumbs()
        -- A tile reused while scrolling resumes its animation frame, kept by result
        -- index.
        local _savedAnim = {}
        for _, ae in ipairs(shared.animEntries) do
            if ae._ri then
                _savedAnim[ae._ri] = { frame = ae.frame, acc = ae.acc }
            end
        end
        M.stopAnimations()
        Connections:removePrefix("InvThumb_")
        Connections:removePrefix("InvQI_")
        local results = shared.currentResults
        local cols = shared.getCols()
        local scale = shared.getScale()
        local gridH = UI.InvGrid.AbsoluteSize.Y / scale
        local scrollY = UI.InvGrid.CanvasPosition.Y / scale
        local visRows = math.ceil(gridH / CELL_H) + 6
        local startRow = math.max(math.floor(scrollY / CELL_H) - 3, 0)
        local startIdx = startRow * cols + 1
        local endIdx = math.min((startRow + visRows) * cols, #results)
        local needed = math.max(endIdx - startIdx + 1, 0)
        ensurePool(needed)
        local poolIdx = 0
        local assetApi = shared.assetApi
        local selectApi = shared.selectApi
        local detailApi = shared.detailApi
        local flipbookApi = shared.flipbookApi
        local meshFramesApi = shared.meshFramesApi
        for ri = startIdx, endIdx do
            poolIdx = poolIdx + 1
            local entry = results[ri]
            local p = shared.thumbPool[poolIdx]
            p.wrapper.Visible = true
            p._entry = entry
            local gc = (ri - 1) % cols
            local gr = math.floor((ri - 1) / cols)
            p.wrapper.Position = UDim2.new(0, gc * CELL_W, 0, gr * CELL_H)
            local sheetColumns, sheetRows = nil, nil
            if entry._type == nil then
                sheetColumns, sheetRows = GridText.of(entry)
            end
            local isSheet = sheetColumns ~= nil
            if p.sheet and not isSheet then
                p.sheet.hide()
            end
            if entry._type == "asset" then
                assetApi.setupCellViewport(p, entry)
                local label = entry.itemCount
                        and ("Group: " .. (entry.name or "") .. " (" .. entry.itemCount .. " items)")
                    or ((entry.className or "?") .. ": " .. (entry.name or ""))
                p.nameLabel.Text = label
                p.favStar.Visible = InventoryData.isFavourite(entry.name)
                if p.typeBadge then
                    p.typeBadge.Text = "A"
                    p.typeBadge.Visible = true
                end
            elseif entry._type == "meshflipbook" and entry.textures and entry.textures[1] then
                if p.viewport then
                    assetApi.clearCellViewport(p)
                end
                local fid = tostring(entry.textures[1]):match("%d+") or "0"
                p.img.Image = "rbxthumb://type=Asset&id=" .. fid .. "&w=150&h=150"
                p.nameLabel.Text = entry.name .. " (" .. #entry.textures .. "f)"
                p.favStar.Visible = InventoryData.isFavourite(entry.name)
                if p.typeBadge then
                    p.typeBadge.Text = "F"
                    p.typeBadge.Visible = true
                end
                if #entry.textures > 1 then
                    local sa = _savedAnim[ri]
                    local urls = {}
                    for _, t in ipairs(entry.textures) do
                        local tid = tostring(t):match("%d+") or "0"
                        urls[#urls + 1] = "rbxthumb://type=Asset&id=" .. tid .. "&w=150&h=150"
                    end
                    table.insert(shared.animEntries, {
                        thumb = p.img,
                        _thumbUrls = urls,
                        totalFrames = #entry.textures,
                        fps = 24,
                        acc = sa and sa.acc or 0,
                        frame = sa and sa.frame or 0,
                        _ri = ri
                    })
                end
            elseif entry._type == "meshframes" then
                assetApi.setupCellViewport(p, entry, meshFramesApi.viewOptionsFor(entry))
                p.nameLabel.Text = (entry.name or "") .. " (" .. (entry.frameCount or 0) .. "f)"
                p.favStar.Visible = InventoryData.isFavourite(entry.name)
                if p.typeBadge then
                    p.typeBadge.Text = "M"
                    p.typeBadge.Visible = true
                end
            else
                if p.viewport then
                    assetApi.clearCellViewport(p)
                end
                if p.typeBadge then
                    p.typeBadge.Visible = false
                end
                p.nameLabel.Text = entry.name or ""
                p.favStar.Visible = InventoryData.isFavourite(entry.id or "")
                if isSheet then
                    local saved = _savedAnim[ri]
                    local frame = saved and saved.frame or 0
                    local sheet = sheetOf(p)
                    sheet.show("rbxassetid://" .. (entry.id or "0"), sheetColumns, sheetRows)
                    sheet.setFrame(frame)
                    table.insert(shared.animEntries, {
                        sheet = sheet,
                        totalFrames = sheetColumns * sheetRows,
                        fps = entry.fps or 24,
                        acc = saved and saved.acc or 0,
                        frame = frame,
                        _ri = ri
                    })
                else
                    p.img.Image = tileImage(entry)
                end
            end
            if skin then
                skin.setCellBadge(p, entry)
            end
            p.highlight.Visible = (shared.selectedResultIdx == ri)
            if selectApi then
                selectApi.updateCheckmark(p)
            end
            local resultIdx = ri
            Connections["InvThumb_" .. poolIdx] = p.img.Activated:Connect(function()
                if selectApi and (selectApi.isShiftDown() or selectApi.isDragging()) then
                    M.updateVisibleThumbs()
                    selectApi.updateStatusStrip()
                    return
                end
                if shared.selectedResultIdx == resultIdx and UI.InvDetail and UI.InvDetail.Visible then
                    shared.selectedResultIdx = nil
                    M.updateVisibleThumbs()
                    if entry._type == "asset" then
                        assetApi.closeDetail()
                    elseif entry._type == "meshflipbook" then
                        flipbookApi.closeDetail()
                    elseif entry._type == "meshframes" then
                        meshFramesApi.closeDetail()
                    else
                        detailApi.closeDetail()
                    end
                    return
                end
                shared.selectedResultIdx = resultIdx
                M.updateVisibleThumbs()
                if entry._type == "asset" then
                    assetApi.showAssetDetail(entry)
                elseif entry._type == "meshflipbook" then
                    flipbookApi.showFlipbookDetail(entry)
                elseif entry._type == "meshframes" then
                    meshFramesApi.showMeshFramesDetail(entry)
                else
                    detailApi.showDetail(entry)
                end
                if skin then
                    -- After the bar has docked and the grid has its new height.
                    task.delay(0.05, M.revealResult, resultIdx)
                end
            end)
            Connections["InvQI_" .. poolIdx] = p.quickInsert.Activated:Connect(function()
                if entry._type == "asset" then
                    assetApi.insertAssetEntry(entry)
                elseif entry._type == "meshflipbook" then
                    flipbookApi.insertFlipbookEntry(entry)
                elseif entry._type == "meshframes" then
                    meshFramesApi.insertMeshFramesEntry(entry)
                else
                    detailApi.insertEntry(entry)
                end
                local qb = p.quickInsert
                if qb then
                    qb:SetAttribute("_ins", true)
                    qb.Text = "\u{2713}"
                    qb.BackgroundColor3 = UIBuilder.Theme.Green
                end
            end)
        end
        for i = poolIdx + 1, shared.poolSize do
            if shared.thumbPool[i] then
                shared.thumbPool[i].wrapper.Visible = false
                assetApi.clearCellViewport(shared.thumbPool[i])
            end
        end
        local maxPool = needed + 30
        if shared.poolSize > maxPool then
            for i = maxPool + 1, shared.poolSize do
                if shared.thumbPool[i] then
                    shared.thumbPool[i].wrapper:Destroy()
                    shared.thumbPool[i] = nil
                end
            end
            shared.poolSize = maxPool
        end
        if #shared.animEntries > 0 then
            task.spawn(function()
                local urls = {}
                for _, e in ipairs(shared.animEntries) do
                    if e._thumbUrls then
                        for _, u in ipairs(e._thumbUrls) do
                            urls[#urls + 1] = u
                        end
                    end
                end
                for i = 1, #urls, PRELOAD_BATCH do
                    local batch = {}
                    for j = i, math.min(i + PRELOAD_BATCH - 1, #urls) do
                        batch[#batch + 1] = urls[j]
                    end
                    Preload.wait(batch)
                end
            end)
        end
        M.startAnimationLoop()
    end

    return M
end
