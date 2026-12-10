--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryLayout/Bars  -  what docks between the grid and the bottom row of the Inventory outside Classic.
      Bars.buildSelection(content, metrics) -> { frame, countLbl, editBtn, edit, exportBtn, dissectBtn,
        deleteBtn, clearBtn }: the multi-select strip, wired and shown by InventorySelect
      Bars.selectionHeight() -> its height
      Bars.buildDetail(content, refs, metrics) -> card: the selected tile's preview, name, facts and
        actions, under the Classic details panel's ref names so InventoryWiring fills it unchanged
      Bars.detailHeight(metrics) -> its height
    InventoryLayout stacks them and shortens the grid by what is showing.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local EditMenu = require(script.Parent.EditMenu)
local T = C.T
local LAYOUT = C.LAYOUT

-- Padding inside the details card, also the gap between its two parts.
local DETAIL_PAD = 8
local COLUMN_GAP = 12
local ACTION_GAP = 4
-- Extra height of the name line over a fact line, and the air under it.
local NAME_EXTRA = 4
local NAME_GAP = 2
local EDIT_ICON = 16

-- Air between the strip's top rule and its buttons.
local STRIP_TOP = 8

local Bars = {}

function Bars.selectionHeight()
    return LAYOUT.Row + STRIP_TOP
end

function Bars.buildSelection(content, metrics)
    local strip = Instance.new("Frame")
    strip.Name = "SelActions"
    strip.BackgroundTransparency = 1
    strip.AnchorPoint = Vector2.new(0, 1)
    strip.Position = UDim2.new(0, 0, 1, 0)
    W.lay(strip, "Size", function()
        return UDim2.new(1, 0, 0, Bars.selectionHeight())
    end)
    -- Its Edit menu opens upward over the grid; the bottom row's menus (ZIndex 10) open
    -- over it.
    strip.ZIndex = 5
    strip.Visible = false
    strip.Parent = content

    local rule = Instance.new("Frame")
    rule.Name = "Rule"
    rule.BorderSizePixel = 0
    rule.Size = UDim2.new(1, 0, 0, 1)
    W.paint(rule, "BackgroundColor3", "Divider")
    rule.Parent = strip

    -- The count takes the width the buttons leave.
    local row = Instance.new("Frame")
    row.Name = "Row"
    row.BackgroundTransparency = 1
    row.Position = UDim2.new(0, 0, 0, STRIP_TOP)
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row)
    end)
    row.Parent = strip
    W.addListLayout(row, 4, Enum.FillDirection.Horizontal)

    local count = Instance.new("TextLabel")
    count.Name = "SelCount"
    count.BackgroundTransparency = 1
    count.Text = ""
    count.TextXAlignment = Enum.TextXAlignment.Left
    count.TextTruncate = Enum.TextTruncate.AtEnd
    count.Size = UDim2.new(0, 40, 1, 0)
    count.LayoutOrder = 0
    TypeScale.style(count, "Group")
    W.paint(count, "TextColor3", "TextPrimary")
    count.Parent = row
    local flex = Instance.new("UIFlexItem")
    flex.FlexMode = Enum.UIFlexMode.Fill
    flex.Parent = count

    local editBtn = W.makeTextButton(row, "SelEdit", "Edit", 1)
    return {
        frame = strip,
        countLbl = count,
        editBtn = editBtn,
        edit = EditMenu.build(editBtn, strip, function()
            return metrics.MoreMenu
        end, true),
        exportBtn = W.makeTextButton(row, "SelExport", "Export", 2),
        dissectBtn = W.makeTextButton(row, "SelDissect", "Dissect", 3),
        deleteBtn = W.makeTextButton(row, "SelDelete", "Delete", 4, "Red"),
        clearBtn = W.makeTextButton(row, "SelClear", "Clear", 5, "TextSecondary")
    }
end

function Bars.detailHeight(metrics)
    return metrics.Preview + metrics.ActionRow + DETAIL_PAD * 3
end

-- One "label value" facts line: valueClass TextLabel, or TextBox for selectable text;
-- rightInset keeps room for a control at its end.
local function makeFact(facts, metrics, order, labelText, valueClass, rightInset)
    local row = Instance.new("Frame")
    row.Name = labelText .. "Row"
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, metrics.FactRow)
    row.LayoutOrder = order
    row.Parent = facts
    -- The keywords line sizes itself (buildFacts): its height is laid there.
    if labelText ~= "Keywords" then
        W.lay(row, "Size", function()
            return UDim2.new(1, 0, 0, metrics.FactRow)
        end)
    end

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.TextTruncate = Enum.TextTruncate.AtEnd
    W.lay(label, "Size", function()
        return UDim2.new(0, metrics.FactLabel, 0, metrics.FactRow)
    end)
    TypeScale.style(label, "Label")
    W.paint(label, "TextColor3", "TextSecondary")
    label.Parent = row

    local value = Instance.new(valueClass)
    value.Name = "Value"
    value.BackgroundTransparency = 1
    value.BorderSizePixel = 0
    value.Text = ""
    value.TextXAlignment = Enum.TextXAlignment.Left
    value.TextYAlignment = Enum.TextYAlignment.Top
    value.TextTruncate = Enum.TextTruncate.AtEnd
    W.layProps(value, function()
        return {
            Position = UDim2.new(0, metrics.FactLabel, 0, 0),
            Size = UDim2.new(1, -(W.measure(rightInset) + metrics.FactLabel), 1, 0)
        }
    end)
    TypeScale.style(value, "Value")
    W.paint(value, "TextColor3", "TextLabel")
    if valueClass == "TextBox" then
        value.TextEditable = false
        value.ClearTextOnFocus = false
    end
    value.Parent = row
    return value, label, row
end

-- The tile's image, or the 3D view InventoryWiring fills for assets and mesh frames.
local function buildPreview(inner, refs, metrics)
    local corner = UDim.new(0, metrics.TileCorner)

    local slot = Instance.new("Frame")
    slot.Name = "PreviewSlot"
    slot.BorderSizePixel = 0
    W.lay(slot, "Size", function()
        return UDim2.new(0, metrics.Preview, 0, metrics.Preview)
    end)
    W.paint(slot, "BackgroundColor3", "Sunken")
    slot.Parent = inner
    W.addCorner(slot, corner)
    W.addStroke(slot)

    local image = Instance.new("ImageLabel")
    image.Name = "Preview"
    image.BackgroundTransparency = 1
    image.BorderSizePixel = 0
    image.Size = UDim2.new(1, 0, 1, 0)
    image.ScaleType = Enum.ScaleType.Fit
    image.Parent = slot
    W.addCorner(image, corner)
    refs.InvDetailPreview = image

    local viewport = Instance.new("ViewportFrame")
    viewport.Name = "AssetViewport"
    viewport.BackgroundTransparency = 1
    viewport.BorderSizePixel = 0
    viewport.Size = UDim2.new(1, 0, 1, 0)
    viewport.Ambient = Color3.new(0.5, 0.5, 0.5)
    viewport.LightColor = Color3.new(1, 1, 1)
    viewport.LightDirection = Vector3.new(-1, -1, -1)
    viewport.Visible = false
    viewport.Parent = slot
    W.addCorner(viewport, corner)
    refs.InvAssetViewport = viewport
end

-- Name on top (a text box: local entries rename in place), then the facts; the wiring
-- relabels lines.
local function buildFacts(inner, refs, metrics)
    local function nameHeight()
        return metrics.FactRow + NAME_EXTRA
    end
    local function closeRoom()
        return LAYOUT.IconSlot + 4
    end

    local column = Instance.new("Frame")
    column.Name = "Facts"
    column.BackgroundTransparency = 1
    W.layProps(column, function()
        local left = metrics.Preview + COLUMN_GAP
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 0, metrics.Preview) }
    end)
    column.Parent = inner

    local name = Instance.new("TextBox")
    name.Name = "Name"
    name.BackgroundTransparency = 1
    name.BorderSizePixel = 0
    name.Text = ""
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.TextEditable = false
    name.ClearTextOnFocus = false
    W.lay(name, "Size", function()
        return UDim2.new(1, -(EDIT_ICON + 4 + closeRoom()), 0, nameHeight())
    end)
    TypeScale.style(name, "Group")
    W.paint(name, "TextColor3", "TextPrimary")
    name.Parent = column
    refs.InvDetailName = name

    local editIcon = Instance.new("TextLabel")
    editIcon.Name = "EditIcon"
    editIcon.BackgroundTransparency = 1
    editIcon.Text = "\u{270F}"
    editIcon.AnchorPoint = Vector2.new(1, 0)
    W.layProps(editIcon, function()
        return { Position = UDim2.new(1, -closeRoom(), 0, 0), Size = UDim2.new(0, EDIT_ICON, 0, nameHeight()) }
    end)
    editIcon.Visible = false
    TypeScale.style(editIcon, "Caption")
    W.paint(editIcon, "TextColor3", "TextSecondary")
    editIcon.Parent = column
    refs.InvDetailEditIcon = editIcon

    local close = Instance.new("TextButton")
    close.Name = "DetailClose"
    close.BackgroundTransparency = 1
    close.Text = "\u{00D7}"
    close.AnchorPoint = Vector2.new(1, 0)
    close.Position = UDim2.new(1, 0, 0, 0)
    W.lay(close, "Size", function()
        return UDim2.new(0, LAYOUT.IconSlot, 0, nameHeight())
    end)
    TypeScale.style(close, "Glyph")
    W.paint(close, "TextColor3", "TextSecondary")
    close.Parent = column
    refs.InvDetailClose = close

    local facts = Instance.new("Frame")
    facts.Name = "List"
    facts.BackgroundTransparency = 1
    W.layProps(facts, function()
        local top = nameHeight() + NAME_GAP
        return { Position = UDim2.new(0, 0, 0, top), Size = UDim2.new(1, 0, 1, -top) }
    end)
    facts.Parent = column
    W.addListLayout(facts, 0)

    local idRow
    refs.InvDetailID, refs.InvDetailIDLabel, idRow = makeFact(facts, metrics, 1, "ID", "TextBox", function()
        return metrics.Copy + 4
    end)
    local copy = W.makeActionButton(idRow, "CopyID", "Copy", 0)
    copy.AnchorPoint = Vector2.new(1, 0)
    copy.Position = UDim2.new(1, 0, 0, 0)
    W.lay(copy, "Size", function()
        return UDim2.new(0, metrics.Copy, 1, 0)
    end)
    TypeScale.style(copy, "Caption")
    refs.InvCopyIdBtn = copy

    refs.InvDetailInfo = makeFact(facts, metrics, 2, "Info", "TextLabel", 0)
    local gridRow
    refs.InvDetailGrid, refs.InvDetailGridLabel, gridRow = makeFact(facts, metrics, 3, "Grid", "TextBox", 0)
    refs.InvDetailGrid.PlaceholderText = "e.g. 8 or 3x2"
    refs.InvDetailGrid.PlaceholderColor3 = T.DarkGold

    -- Keywords last: when the wiring hides the grid line (textures only), this one wraps
    -- into its room.
    local keywordsRow
    refs.InvDetailKeywords, refs.InvDetailKeywordsLabel, keywordsRow =
        makeFact(facts, metrics, 4, "Keywords", "TextLabel", 0)
    refs.InvDetailKeywords.TextWrapped = true
    local function fitKeywords()
        local gridShown = refs.InvDetailGrid.Visible
        gridRow.Visible = gridShown
        keywordsRow.Size = UDim2.new(1, 0, 0, metrics.FactRow * (gridShown and 1 or 2))
    end
    refs.InvDetailGrid:GetPropertyChangedSignal("Visible"):Connect(fitKeywords)
    W.layEach(keywordsRow, fitKeywords)
end

-- Favourite, Trust Asset and Delete when shown, then Insert in the rest of the width.
local function buildActions(inner, refs, metrics)
    local row = Instance.new("Frame")
    row.Name = "Actions"
    row.BackgroundTransparency = 1
    row.AnchorPoint = Vector2.new(0, 1)
    row.Position = UDim2.new(0, 0, 1, 0)
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, metrics.ActionRow)
    end)
    row.Parent = inner
    W.addListLayout(row, ACTION_GAP, Enum.FillDirection.Horizontal)

    -- A fixed width: its text changes between Favourite and Favourited! and Insert should
    -- not move.
    refs.InvFavBtn = W.makeActionButton(row, "Favourite", "Favourite", 1, "TextLabel")
    W.lay(refs.InvFavBtn, "Size", function()
        return UDim2.new(0, metrics.Favourite, 1, 0)
    end)
    refs.InvTrustBtn = W.makeTextButton(row, "TrustAsset", "Trust Asset", 2, "TextHeading")
    refs.InvTrustBtn.Visible = false
    refs.InvDeleteBtn = W.makeTextButton(row, "Delete", "Delete", 3, "Red")
    refs.InvDeleteBtn.Visible = false

    local insert = Instance.new("TextButton")
    insert.Name = "Insert"
    insert.BorderSizePixel = 0
    insert.Text = "Insert"
    insert.Size = UDim2.new(0, 40, 1, 0)
    insert.LayoutOrder = 4
    TypeScale.style(insert, "Group")
    W.paint(insert, "BackgroundColor3", "Green")
    insert.Parent = row
    W.addCorner(insert)
    local flex = Instance.new("UIFlexItem")
    flex.FlexMode = Enum.UIFlexMode.Fill
    flex.Parent = insert
    refs.InvInsertBtn = insert

    -- Dark text on a light green, white on a dark one.
    local function paintInsertText()
        local green = T.Green
        local brightness = green.R * 0.299 + green.G * 0.587 + green.B * 0.114
        insert.TextColor3 = brightness > 0.45 and Color3.fromRGB(18, 24, 10) or Color3.new(1, 1, 1)
    end
    paintInsertText()
    table.insert(W.getThemed().repaints, paintInsertText)
end

function Bars.buildDetail(content, refs, metrics)
    local card = Instance.new("Frame")
    card.Name = "InvDetailPanel"
    card.BorderSizePixel = 0
    card.AnchorPoint = Vector2.new(0, 1)
    W.lay(card, "Size", function()
        return UDim2.new(1, 0, 0, Bars.detailHeight(metrics))
    end)
    card.Visible = false
    W.paint(card, "BackgroundColor3", "Header")
    card.Parent = content
    W.addCorner(card)
    W.addStroke(card)
    refs.InvDetail = card

    local inner = Instance.new("Frame")
    inner.Name = "Inner"
    inner.BackgroundTransparency = 1
    inner.Position = UDim2.new(0, DETAIL_PAD, 0, DETAIL_PAD)
    inner.Size = UDim2.new(1, -DETAIL_PAD * 2, 1, -DETAIL_PAD * 2)
    inner.Parent = card

    buildPreview(inner, refs, metrics)
    buildFacts(inner, refs, metrics)
    buildActions(inner, refs, metrics)
    return card
end

return Bars
