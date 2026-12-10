--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Multi-select in the Inventory grid (Shift+click, Shift+drag): tile marks and the strip
-- of actions (Edit, Export, Delete, Clear). hooks.edited(entries): the Edit menu changed
-- those textures' grid or filters.

local LocalMeshFrames = require(script.Parent.Parent.Modules.LocalMeshFrames)
local EditMenu = require(script.Parent.Parent.Modules.UIBuilder.InventoryLayout.EditMenu)
local initEdit = require(script.Parent.InventoryEdit)

-- Width of the Edit menu in Classic; the other modes take theirs from their metrics.
local CLASSIC_EDIT_MENU = 190

-- The only kind the Edit menu changes.
local function isLocalTexture(entry)
    return entry.isCustom == true and entry.id ~= nil and entry._type == nil
end

return function(ctx, refreshGrid, getResults, hooks)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder
    local LocalInventoryData = ctx.LocalInventoryData
    local UserInputService = ctx.UserInputService
    local util = ctx.util

    local _selected = {}
    local _count = 0
    local _estimatedSize = 0 -- the export JSON's size so far
    -- Set when an add would pass MAX_EXPORT, cleared by the next add or remove that
    -- succeeds: the (MAX) mark stays until room is made.
    local _atLimit = false
    local MAX_EXPORT = 190000 -- below the TextBox's 200K cap
    local _selWidgets = nil
    local _editApi = nil

    local function _entrySize(entry)
        if not entry then
            return 0
        end
        if entry._type == "asset" then
            return #(entry.data or "") + #(entry.name or "") + #(entry.className or "") + 60
        elseif entry._type == "meshframes" then
            return #(entry.data or "") + #(entry.name or "") + 40
        elseif entry._type == "meshflipbook" then
            local s = #(entry.name or "") + 40
            if entry.textures then
                for _, t in ipairs(entry.textures) do
                    s = s + #tostring(t) + 3
                end
            end
            return s
        else
            return #(entry.id or "") + #(entry.name or "") + 30
        end
    end

    local isShiftDown = util.isShiftHeld

    local function toggle(entry)
        if not entry then
            return
        end
        if _selected[entry] then
            local sz = _entrySize(entry)
            _selected[entry] = nil
            _count = _count - 1
            _estimatedSize = _estimatedSize - sz
            _atLimit = false
        else
            local sz = _entrySize(entry)
            if _estimatedSize + sz > MAX_EXPORT then
                _atLimit = true
                return
            end
            _selected[entry] = true
            _count = _count + 1
            _estimatedSize = _estimatedSize + sz
            _atLimit = false
        end
    end

    local function isSelected(entry)
        return _selected[entry] == true
    end

    local function getSelectedArray()
        local arr = {}
        for e in pairs(_selected) do
            arr[#arr + 1] = e
        end
        return arr
    end

    local function clearAll()
        _selected = {}
        _count = 0
        _estimatedSize = 0
        _atLimit = false
        if _selWidgets then
            _selWidgets.frame.Visible = false
        end
        if _editApi then
            _editApi.close()
        end
    end

    local function getSelectedTextures()
        local list = {}
        for entry in pairs(_selected) do
            if isLocalTexture(entry) then
                list[#list + 1] = entry
            end
        end
        return list
    end

    local function getCount()
        return _count
    end

    -- Shift + drag paints the selection on or off.

    local _dragActive = false
    local _dragMode = nil -- "select" or "deselect"
    local _dragProcessed = {} -- entries already toggled in this drag

    local function startDrag(entry)
        if not entry then
            return
        end
        _dragActive = true
        _dragProcessed = {}
        if isSelected(entry) then
            _dragMode = "deselect"
        else
            _dragMode = "select"
        end
        local sz = _entrySize(entry)
        if _dragMode == "select" and not isSelected(entry) then
            if _estimatedSize + sz > MAX_EXPORT then
                _atLimit = true
            else
                _selected[entry] = true
                _count = _count + 1
                _estimatedSize = _estimatedSize + sz
                _atLimit = false
            end
        elseif _dragMode == "deselect" and isSelected(entry) then
            _selected[entry] = nil
            _count = _count - 1
            _estimatedSize = _estimatedSize - sz
            _atLimit = false
        end
        _dragProcessed[entry] = true
    end

    local function dragOver(entry)
        if not _dragActive or not entry or _dragProcessed[entry] then
            return
        end
        _dragProcessed[entry] = true
        local sz = _entrySize(entry)
        if _dragMode == "select" and not isSelected(entry) then
            if _estimatedSize + sz > MAX_EXPORT then
                _atLimit = true
                return
            end
            _selected[entry] = true
            _count = _count + 1
            _estimatedSize = _estimatedSize + sz
            _atLimit = false
        elseif _dragMode == "deselect" and isSelected(entry) then
            _selected[entry] = nil
            _count = _count - 1
            _estimatedSize = _estimatedSize - sz
            _atLimit = false
        end
    end

    local function stopDrag()
        _dragActive = false
        _dragMode = nil
        _dragProcessed = {}
    end
    local function isDragging()
        return _dragActive
    end

    Connections["InvSelDragEnd"] = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and _dragActive then
            stopDrag()
        end
    end)

    local function updateCheckmark(pool)
        if not pool or not pool._entry then
            if pool and pool.checkmark then
                pool.checkmark.Visible = false
            end
            if pool and pool.selStroke then
                pool.selStroke.Visible = false
            end
            return
        end
        local sel = isSelected(pool._entry)
        local Th = UIBuilder.Theme
        if sel and not pool.checkmark then
            local cm = Instance.new("TextLabel")
            cm.Name = "CM"
            cm.BackgroundColor3 = Th.Gold
            cm.BackgroundTransparency = 0.15
            cm.Text = "\u{2713}"
            cm.TextColor3 = Color3.new(1, 1, 1)
            -- White on a coloured fill is not a theme text colour: ThemeApply's colour
            -- walk skips it.
            cm:SetAttribute("_noColorRemap", true)
            cm.Font = Enum.Font.GothamBold
            cm.TextSize = 10
            cm.ZIndex = 7
            cm.Size = UDim2.new(0, 16, 0, 16)
            cm.Position = UDim2.new(1, -18, 0, 2)
            cm.Parent = pool.img
            pool.checkmark = cm
            Instance.new("UICorner", cm).CornerRadius = UDim.new(1, 0)
        end
        if pool.checkmark then
            pool.checkmark.Visible = sel
        end
        -- Around the image only, not the name.
        if sel and not pool.selStroke then
            local sf = Instance.new("Frame")
            sf.Name = "SelHL"
            sf.BackgroundTransparency = 1
            -- Outside Classic the tile's size and corner come from
            -- InventoryLayout/Metrics.
            local skin = UI.InvSkin
            local tile = skin and skin.metrics.Tile or 68
            sf.Size = UDim2.new(0, tile, 0, tile)
            sf.ZIndex = 6
            sf.Parent = pool.wrapper
            Instance.new("UICorner", sf).CornerRadius = UDim.new(0, skin and skin.metrics.TileCorner or 4)
            local s = Instance.new("UIStroke")
            s.Color = Th.Gold
            s.Thickness = 2
            s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            s.Transparency = 0.15
            s.Parent = sf
            local themed = UIBuilder.getThemed and UIBuilder.getThemed()
            if themed then
                table.insert(themed.strokes, s)
            end
            pool.selStroke = sf
        end
        if pool.selStroke then
            pool.selStroke.Visible = sel
        end
    end

    -- Classic's strip, at the right of the toolbar row. The other modes dock theirs under
    -- the grid (UI.InvSkin.selection, InventoryLayout/Bars) with the same parts.
    local function makeClassicStrip()
        local toolbar = UI.InvToolbar
        if not toolbar then
            return nil
        end
        local panel = toolbar.Parent
        if not panel then
            return nil
        end
        local Th = UIBuilder.Theme
        local rightFrame = Instance.new("Frame")
        rightFrame.Name = "SelActions"
        rightFrame.BackgroundTransparency = 1
        rightFrame.Size = UDim2.new(0, 0, 0, 24)
        rightFrame.AutomaticSize = Enum.AutomaticSize.X
        rightFrame.AnchorPoint = Vector2.new(1, 0)
        rightFrame.ZIndex = 10
        rightFrame.Visible = false
        rightFrame.Parent = panel
        local function positionSelActions()
            local panelW = panel.Size.X.Offset
            local stripY = toolbar.Position.Y.Offset
            -- With the toolbar hidden (remote lists), level with the tab row.
            if not toolbar.Visible then
                local tabFrame = UI.TabStatic and UI.TabStatic.Parent
                if tabFrame then
                    stripY = tabFrame.Position.Y.Offset
                end
            end
            rightFrame.Position = UDim2.new(0, panelW - 10, 0, stripY)
        end
        positionSelActions()
        Connections["InvSelPos"] = panel:GetPropertyChangedSignal("Size"):Connect(positionSelActions)
        Connections["InvSelToolbar"] = toolbar:GetPropertyChangedSignal("Position"):Connect(positionSelActions)
        Connections["InvSelToolbarVis"] = toolbar:GetPropertyChangedSignal("Visible"):Connect(positionSelActions)
        local rly = Instance.new("UIListLayout")
        rly.FillDirection = Enum.FillDirection.Horizontal
        rly.Padding = UDim.new(0, 4)
        rly.SortOrder = Enum.SortOrder.LayoutOrder
        rly.VerticalAlignment = Enum.VerticalAlignment.Center
        rly.Parent = rightFrame
        local themed = UIBuilder.getThemed and UIBuilder.getThemed()
        local function makeBtn(name, text, color, lo)
            local b = Instance.new("TextButton")
            b.Name = name
            b.BackgroundColor3 = Th.BlobBg
            b.BackgroundTransparency = Th.BlobAlpha
            b.Text = text
            b.TextColor3 = color
            b.Font = Th.Font
            b.TextSize = 10
            b.AutomaticSize = Enum.AutomaticSize.X
            b.Size = UDim2.new(0, 0, 1, 0)
            b.LayoutOrder = lo
            b.BorderSizePixel = 0
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
            local bp = Instance.new("UIPadding")
            bp.PaddingLeft = UDim.new(0, 6)
            bp.PaddingRight = UDim.new(0, 6)
            bp.Parent = b
            if themed then
                table.insert(themed.blobs, b)
            end
            b.Parent = rightFrame
            return b
        end
        local countLbl = Instance.new("TextLabel")
        countLbl.Name = "SelCount"
        countLbl.BackgroundTransparency = 1
        countLbl.TextColor3 = Th.Gold
        countLbl.Font = Th.Font
        countLbl.TextSize = 10
        countLbl.AutomaticSize = Enum.AutomaticSize.X
        countLbl.Size = UDim2.new(0, 0, 1, 0)
        countLbl.LayoutOrder = 0
        countLbl.Parent = rightFrame
        local editBtn = makeBtn("SelEdit", "Edit", Th.Gold, 1)
        local exportBtn = makeBtn("SelExport", "Export", Th.Gold, 2)
        local dissectBtn = makeBtn("SelDissect", "Dissect", Th.Gold, 3)
        local deleteBtn = makeBtn("SelDelete", "Delete", Color3.new(1, 0.3, 0.3), 4)
        local clearBtn = makeBtn("SelClear", "Clear", Th.MutedGold, 5)
        return {
            frame = rightFrame,
            countLbl = countLbl,
            editBtn = editBtn,
            edit = EditMenu.build(editBtn, panel, CLASSIC_EDIT_MENU, false),
            exportBtn = exportBtn,
            dissectBtn = dissectBtn,
            deleteBtn = deleteBtn,
            clearBtn = clearBtn
        }
    end

    local function ensureSelWidgets()
        if _selWidgets then
            return
        end
        local strip = UI.InvSkin and UI.InvSkin.selection or makeClassicStrip()
        if not strip then
            return
        end
        local exportBtn, dissectBtn, deleteBtn, clearBtn =
            strip.exportBtn, strip.dissectBtn, strip.deleteBtn, strip.clearBtn
        _editApi = initEdit(ctx, strip.editBtn, strip.edit, {
            textures = getSelectedTextures,
            changed = function(entries)
                refreshGrid()
                if hooks and hooks.edited then
                    hooks.edited(entries)
                end
            end
        })
        Connections["InvSelExport"] = exportBtn.Activated:Connect(function()
            local json = LocalInventoryData.exportSelectedJSON(getSelectedArray())
            local maxTB = LocalInventoryData.getMaxTextbox()
            local status = "Exported " .. _count .. " selected"
            if #json <= maxTB then
                UI.InvImportTextBox.Text = json
            else
                local compressed = LocalInventoryData.compressExport(json)
                if #compressed <= maxTB then
                    UI.InvImportTextBox.Text = compressed
                    status = status .. " (compressed)"
                else
                    status = "Export too large even compressed. Deselect some items."
                end
            end
            if UI.InvImportDialog then
                UI.InvImportDialog.Visible = true
            end
            if UI.InvImportBackdrop then
                UI.InvImportBackdrop.Visible = true
            end
            -- Export only: Import and Export hide.
            if UI.InvExportBtn then
                UI.InvExportBtn.Visible = false
            end
            if UI.InvImportBtn then
                UI.InvImportBtn.Visible = false
            end
            if UI.InvImportStatus then
                UI.InvImportStatus.Text = status .. "  -  Select All + Copy"
            end
        end)
        Connections["InvSelDelete"] = deleteBtn.Activated:Connect(function()
            for entry in pairs(_selected) do
                if entry._type == "asset" then
                    LocalInventoryData.removeAsset(entry.name)
                elseif entry._type == "meshflipbook" then
                    LocalInventoryData.removeFlipbook(entry.name)
                elseif entry._type == "meshframes" then
                    LocalMeshFrames.remove(entry.name)
                elseif entry.id then
                    LocalInventoryData.removeTexture(entry.id)
                end
            end
            clearAll()
            if UI.InvDetail then
                UI.InvDetail.Visible = false
            end
            if UI.InvDetailPreview then
                UI.InvDetailPreview.Visible = true
            end
            if UI.InvAssetViewport then
                UI.InvAssetViewport.Visible = false
            end
            refreshGrid()
        end)
        Connections["InvSelClear"] = clearBtn.Activated:Connect(function()
            clearAll()
            refreshGrid()
        end)
        Connections["InvSelDissect"] = dissectBtn.Activated:Connect(function()
            local ids = {}
            for entry in pairs(_selected) do
                if entry.id and not entry._type then
                    table.insert(ids, tostring(entry.id))
                end
            end
            if #ids == 0 then
                return
            end
            if UI.DissectIDBox then
                UI.DissectIDBox.Text = table.concat(ids, "\n")
            end
            if UI.DissectDialog then
                UI.DissectDialog.Visible = true
            end
            if UI.DissectBackdrop then
                UI.DissectBackdrop.Visible = true
            end
            if UI.InvGrid then
                UI.InvGrid.Active = false
                UI.InvGrid.ScrollingEnabled = false
            end
        end)
        _selWidgets =
            { frame = strip.frame, countLbl = strip.countLbl, dissectBtn = dissectBtn, editBtn = strip.editBtn }
    end

    local function updateStatusStrip()
        ensureSelWidgets()
        if not _selWidgets then
            return
        end
        local show = _count > 0
        _selWidgets.frame.Visible = show
        if show then
            local text = _count .. " selected"
            if _atLimit then
                text = text .. " (MAX)"
            end
            _selWidgets.countLbl.Text = text
            -- Dissect needs at least one plain texture.
            local hasTexture = false
            for entry in pairs(_selected) do
                if entry.id and not entry._type then
                    hasTexture = true
                    break
                end
            end
            if _selWidgets.dissectBtn then
                _selWidgets.dissectBtn.Visible = hasTexture
            end
            local canEdit = #getSelectedTextures() > 0
            _selWidgets.editBtn.Visible = canEdit
            if not canEdit then
                _editApi.close()
            else
                _editApi.refresh()
            end
        elseif _editApi then
            _editApi.close()
        end
    end

    return {
        isShiftDown = isShiftDown,
        toggle = toggle,
        isSelected = isSelected,
        getSelectedArray = getSelectedArray,
        clearAll = clearAll,
        getCount = getCount,
        updateCheckmark = updateCheckmark,
        updateStatusStrip = updateStatusStrip,
        startDrag = startDrag,
        dragOver = dragOver,
        stopDrag = stopDrag,
        isDragging = isDragging,
        -- InventoryEdit's api, made with the strip on the first selection.
        getEdit = function()
            return _editApi
        end
    }
end
