--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    UIWidgets
    Widget factories, the theme registries, dragging, the viewport clamp and edge resizing. The
    modules required at the end add their own functions to this table.
]]

local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local PropertyCatalog = require(script.Parent.Parent.PropertyCatalog)
local Skin = require(script.Parent.Skin)
local Motion = require(script.Parent.Motion)
local Relayout = require(script.Parent.Relayout)
local T = C.T
local LAYOUT = C.LAYOUT

local Widgets = {}

-- The theme registries, made anew on reset. axisColored: parts that follow the axis
-- colours. evenDots: painted by their `_even`. surfaces: { inst, surface } naming a
-- widget's Skin surface over its list's guess. overlayPanel: overlay -> panel (strong,
-- swept by ThemeApply).
local function newThemed()
    return {
        panels = {},
        strokes = {},
        fills = {},
        blobs = {},
        texts = {},
        scrollbars = {},
        toggles = {},
        axisButtons = {},
        axisColored = {},
        panelImages = {},
        evenDots = {},
        repaints = {},
        roles = {},
        surfaces = {},
        overlayPanel = {}
    }
end
local _themed = newThemed()
local _uisConnections = {}
local _allPanels = {}

-- Live layout (Relayout): a property worked out from the layout now and on every layout
-- change.
Widgets.lay = Relayout.set
Widgets.layProps = Relayout.props
Widgets.layEach = Relayout.each
Widgets.laidValue = Relayout.value
Widgets.layHold = Relayout.hold

function Widgets.reset()
    for _, conn in ipairs(_uisConnections) do
        conn:Disconnect()
    end
    _uisConnections = {}
    _themed = newThemed()
    Skin.reset()
    Relayout.reset()
    _allPanels = {}
    Widgets.clearRowHover()
    if Widgets.resetDragState then
        Widgets.resetDragState()
    end
end

function Widgets.getThemed()
    return _themed
end
function Widgets.getAllPanels()
    return _allPanels
end
function Widgets.getUISConnections()
    return _uisConnections
end

-- Runs build() with registries of its own, then puts the UI's back, so the UI never
-- repaints, relays or disconnects what it made. Returns build()'s result and the aside
-- for releaseAside.
function Widgets.buildAside(build)
    local themed, connections, panels = _themed, _uisConnections, _allPanels
    _themed, _uisConnections, _allPanels = newThemed(), {}, {}
    local slots = Relayout.swap(nil)
    local ok, result = pcall(build)
    local aside = { themed = _themed, connections = _uisConnections }
    Relayout.swap(slots)
    _themed, _uisConnections, _allPanels = themed, connections, panels
    if not ok then
        Widgets.releaseAside(aside)
        error(result, 0)
    end
    return result, aside
end

function Widgets.releaseAside(aside)
    for _, connection in ipairs(aside.connections) do
        connection:Disconnect()
    end
    aside.connections = {}
end

-- r: nil for the mode's corner, "Big" for a panel's (both follow the layout), or a fixed
-- UDim.
function Widgets.addCorner(p, r)
    local c = Instance.new("UICorner")
    if r == nil or r == "Big" then
        local key = r == "Big" and "BigCorner" or "Corner"
        Widgets.lay(c, "CornerRadius", function()
            return T[key]
        end)
    else
        c.CornerRadius = r
    end
    c.Parent = p
    return c
end
function Widgets.addStroke(p)
    local s = Instance.new("UIStroke")
    s.Color = T.Border
    s.Transparency = T.BorderAlpha
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = p
    table.insert(_themed.strokes, s)
    return s
end
-- A gap or padding side: a fixed number, or a LAYOUT key or function that follows the
-- layout.
local function measure(value, fallback)
    if type(value) == "string" then
        return C.LAYOUT[value]
    elseif type(value) == "function" then
        return value()
    end
    return value or fallback
end

Widgets.measure = measure

local function follows(...)
    for _, value in ipairs({ ... }) do
        if type(value) == "string" or type(value) == "function" then
            return true
        end
    end
    return false
end

function Widgets.addPadding(p, l, r, t, b)
    local pd = Instance.new("UIPadding")
    local function sides()
        return {
            PaddingLeft = UDim.new(0, measure(l, 6)),
            PaddingRight = UDim.new(0, measure(r, 6)),
            PaddingTop = UDim.new(0, measure(t, 6)),
            PaddingBottom = UDim.new(0, measure(b, 6))
        }
    end
    if follows(l, r, t, b) then
        Widgets.layProps(pd, sides)
    else
        for property, value in pairs(sides()) do
            pd[property] = value
        end
    end
    pd.Parent = p
    return pd
end

function Widgets.addListLayout(p, pad, dir, hA)
    local l = Instance.new("UIListLayout")
    if follows(pad) then
        Widgets.lay(l, "Padding", function()
            return UDim.new(0, measure(pad, 4))
        end)
    else
        l.Padding = UDim.new(0, pad or 4)
    end
    l.FillDirection = dir or Enum.FillDirection.Vertical
    l.HorizontalAlignment = hA or Enum.HorizontalAlignment.Left
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Parent = p
    return l
end

-- A full-bleed background image for a panel (T.BgImage). A sibling of the panel, never a
-- child: a list-laid panel would make it a row, and an AutomaticSize.Y panel would grow
-- with it every frame. It mirrors the panel's Position, Size and Visible. `shape`
-- (default the panel) is the frame it lies under, for a panel with a tab above its frame
-- (the graph window).
function Widgets.attachPanelBackground(panel, shape)
    shape = shape or panel
    local img = Instance.new("ImageLabel")
    img.Name = "PanelBackgroundImage"
    img.BackgroundTransparency = 1
    img.BorderSizePixel = 0
    img.ZIndex = 0
    img.AnchorPoint = Vector2.new(0, 0)
    img.Image = T.BgImage or ""
    img.ImageTransparency = T.BgImageTransparency or 1
    img.ScaleType = Enum.ScaleType.Stretch
    img.Visible = panel.Visible
    -- The panel's corner radius, else BigCorner, so no square corners show past it.
    local imgCorner = Instance.new("UICorner")
    Widgets.lay(imgCorner, "CornerRadius", function()
        local panelCorner = shape:FindFirstChildOfClass("UICorner")
        return panelCorner and panelCorner.CornerRadius or T.BigCorner
    end)
    imgCorner.Parent = img
    local function sync()
        if not panel.Parent then
            img.Visible = false
            return
        end
        local sg = panel:FindFirstAncestorOfClass("ScreenGui")
        if not sg then
            img.Visible = false
            return
        end
        if img.Parent ~= sg then
            img.Parent = sg
        end
        local us = sg:FindFirstChildOfClass("UIScale")
        local sc = (us and us.Scale ~= 0) and us.Scale or 1
        img.Position = UDim2.fromOffset(shape.AbsolutePosition.X / sc, shape.AbsolutePosition.Y / sc)
        img.Size = UDim2.fromOffset(shape.AbsoluteSize.X / sc, shape.AbsoluteSize.Y / sc)
        img.Visible = panel.Visible
    end
    img.Parent = panel:FindFirstAncestorOfClass("ScreenGui") or panel.Parent or panel
    sync()
    table.insert(_uisConnections, panel:GetPropertyChangedSignal("Parent"):Connect(sync))
    table.insert(_uisConnections, shape:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync))
    table.insert(_uisConnections, shape:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync))
    table.insert(_uisConnections, panel:GetPropertyChangedSignal("Visible"):Connect(sync))
    table.insert(_themed.panelImages, img)
    _themed.overlayPanel[img] = shape
    Skin.background(img, shape)
    -- PanelStack keeps the image one layer under its panel as panels come to the front.
    Widgets.linkPanelBackground(panel, img)
    return img
end
-- A second name for the same call.
Widgets.applyPanelBackground = Widgets.attachPanelBackground

local addCorner, addStroke, addListLayout = Widgets.addCorner, Widgets.addStroke, Widgets.addListLayout

-- Paints inst[prop] from a colour role, now and on every theme change.
function Widgets.paint(inst, prop, role)
    inst[prop] = T[role]
    table.insert(_themed.roles, { inst = inst, prop = prop, role = role })
end

-- Field surface: the filled box behind inputs, dropdowns and buttons.
function Widgets.makeBlob(name, parent, size)
    local blob = Instance.new("Frame")
    blob.Name = name
    blob.BackgroundColor3 = T.BlobBg
    blob.BackgroundTransparency = T.BlobAlpha
    blob.BorderSizePixel = 0
    blob.Size = size or UDim2.new(1, 0, 0, 28)
    if parent then
        blob.Parent = parent
    end
    addCorner(blob)
    addStroke(blob)
    table.insert(_themed.blobs, blob)
    return blob
end

function Widgets.makeLabel(name, parent, text, color, font, sz)
    local l = Instance.new("TextLabel")
    l.Name = name
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color or T.Gold
    l.Font = font or T.Font
    l.TextSize = sz or 11
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Size = UDim2.new(1, -6, 1, 0)
    l.Position = UDim2.new(0, 4, 0, 0)
    l.BorderSizePixel = 0
    l.TextTruncate = Enum.TextTruncate.AtEnd
    if parent then
        l.Parent = parent
    end
    return l
end

local function metric(key)
    return function()
        return LAYOUT[key]
    end
end

local function makeFieldBox(name, field, text, leftInset, rightInset)
    local box = Instance.new("TextBox")
    box.Name = name
    box.BackgroundTransparency = 1
    box.Text = text
    box.PlaceholderText = ""
    box.TextColor3 = T.BrightGold
    box.PlaceholderColor3 = T.DarkGold
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextTruncate = Enum.TextTruncate.AtEnd
    box.ClearTextOnFocus = false
    box.BorderSizePixel = 0
    Widgets.layProps(box, function()
        local left, right = leftInset(), rightInset()
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -(left + right), 1, 0) }
    end)
    TypeScale.style(box, "Number")
    box.Parent = field
    return box
end

-- A field one row tall beside a row's label (Widgets.makeRow places it).
local function rowField(name, parent)
    local field = Widgets.makeBlob(name, parent)
    Widgets.lay(field, "Size", function()
        return UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.Row)
    end)
    return field
end

function Widgets.makeInput(name, parent, defaultText, placeholder)
    local field = rowField(name .. "Wrap", parent)
    local box = makeFieldBox(name, field, defaultText or "0", metric("FieldPad"), metric("FieldPad"))
    box.PlaceholderText = placeholder or ""
    Widgets.wireFieldStates(field, box)
    return box, field
end

function Widgets.makeButton(name, parent, text, size, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.BackgroundColor3 = T.BlobBg
    b.BackgroundTransparency = T.BlobAlpha
    b.Text = text
    b.TextColor3 = color or T.Gold
    b.Font = T.Font
    b.TextSize = 11
    b.Size = size or UDim2.new(0, 50, 0, 28)
    b.BorderSizePixel = 0
    b.AutoButtonColor = true
    if parent then
        b.Parent = parent
    end
    addCorner(b)
    addStroke(b)
    table.insert(_themed.blobs, b)
    return b
end

-- The "more" button at the right end of a field, or at its left end with `leads`.
local function makeDotsButton(field, glyph, leads)
    local dots = Instance.new("TextButton")
    dots.Name = "DotsBtn"
    dots.BackgroundTransparency = 1
    dots.Text = glyph
    Widgets.layProps(dots, function()
        return {
            Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0),
            Position = leads and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -LAYOUT.IconSlot, 0, 0)
        }
    end)
    dots.ZIndex = 3
    TypeScale.style(dots, "Glyph")
    dots.Parent = field
    if C.MODE.Structure.Classic then
        dots.TextColor3 = T.BrightGold
        return dots
    end
    dots.TextColor3 = T.DarkGold
    dots.MouseEnter:Connect(function()
        if Widgets.pointerBlocked(dots) then
            return
        end
        dots.TextColor3 = T.BrightGold
    end)
    dots.MouseLeave:Connect(function()
        dots.TextColor3 = T.DarkGold
    end)
    return dots
end

function Widgets.makeSelectButton(name, parent, axisColor)
    local field = rowField(name .. "Select", parent)
    local label = Instance.new("TextLabel")
    label.Name = "SelectLabel"
    label.BackgroundTransparency = 1
    label.Text = "Edit"
    label.TextColor3 = axisColor or T.MutedGold
    label.TextXAlignment = Enum.TextXAlignment.Center
    Widgets.lay(label, "Size", function()
        return UDim2.new(1, -LAYOUT.IconSlot, 1, 0)
    end)
    TypeScale.style(label, "Value")
    label.Parent = field

    local click = Instance.new("TextButton")
    click.Name = "ClickArea"
    click.BackgroundTransparency = 1
    click.Text = ""
    Widgets.lay(click, "Size", function()
        return UDim2.new(1, -LAYOUT.IconSlot, 1, 0)
    end)
    click.Parent = field

    local dots = makeDotsButton(field, "\u{22EE}")
    Widgets.wireFieldStates(field)
    return click, field, label, dots
end

-- Graph row: [more] [value], for NumberSequence properties. The editor button leads, so a
-- narrow panel cuts the value short, never the button.
function Widgets.makeGraphRow(name, parent)
    local field = rowField(name .. "Graph", parent)
    local box = makeFieldBox(name .. "Input", field, "0", metric("IconSlot"), metric("FieldPad"))
    local dots = makeDotsButton(field, "\u{22EF}", true)
    Widgets.wireFieldStates(field, box)
    return { input = box, dotsBtn = dots, frame = field }
end

local SWATCH_INSET = 4
local SWATCH_GAP = 4

-- Colour row: [swatch] [value] [more], for ColorSequence properties.
function Widgets.makeColorRow(name, parent)
    local field = rowField(name .. "Color", parent)

    local swatch = Instance.new("Frame")
    swatch.Name = "Swatch"
    swatch.BackgroundColor3 = Color3.new(1, 1, 1)
    swatch.BorderSizePixel = 0
    swatch.AnchorPoint = Vector2.new(0, 0.5)
    Widgets.lay(swatch, "Size", function()
        return UDim2.new(0, LAYOUT.Swatch, 0, LAYOUT.Swatch)
    end)
    swatch.Position = UDim2.new(0, SWATCH_INSET, 0.5, 0)
    swatch.ZIndex = 2
    -- A user colour: the theme's colour-matching pass must not repaint it.
    swatch:SetAttribute("_noColorRemap", true)
    swatch.Parent = field
    addCorner(swatch, UDim.new(0, 3))
    if not C.MODE.Structure.Classic then
        -- Keeps a swatch visible on a field of its own colour.
        addStroke(swatch)
    end

    local swatchButton = Instance.new("TextButton")
    swatchButton.Name = "SwatchBtn"
    swatchButton.BackgroundTransparency = 1
    swatchButton.Text = ""
    swatchButton.AnchorPoint = swatch.AnchorPoint
    Widgets.lay(swatchButton, "Size", function()
        return swatch.Size
    end)
    swatchButton.Position = swatch.Position
    swatchButton.ZIndex = 3
    swatchButton.Parent = field

    local box = makeFieldBox(name .. "Input", field, "255, 255, 255", function()
        return SWATCH_INSET + LAYOUT.Swatch + SWATCH_GAP
    end, metric("IconSlot"))
    local dots = makeDotsButton(field, "\u{22EF}")
    Widgets.wireFieldStates(field, box)
    return { swatch = swatch, swatchBtn = swatchButton, input = box, dotsBtn = dots, frame = field }
end

function Widgets.registerPanel(panel)
    table.insert(_allPanels, panel)
end

local function _getScale(i)
    local sg = i:FindFirstAncestorOfClass("ScreenGui")
    if sg then
        local us = sg:FindFirstChildOfClass("UIScale")
        if us then
            return us.Scale
        end
    end
    return 1
end
-- The UI scale an instance is drawn at: screen pixels over it give the UI's own units.
Widgets._getScale = _getScale

-- Panels overlap freely; the only correction is this viewport clamp, which keeps a
-- dragged panel reachable (`_noSnap` does not exempt one). The Settings toggle drives
-- EdgeSnapEnabled (QOLWiring).
Widgets.EdgeSnapEnabled = true
function Widgets.resolveOverlap(panel, _depth, _vp)
    if Widgets.EdgeSnapEnabled == false then
        return
    end
    if not panel.Visible then
        return
    end
    -- Modules/Workspaces parks a panel off-screen on purpose; clamping would pull it
    -- back.
    if panel:GetAttribute("_workspaceParked") then
        return
    end
    local scale = _getScale(panel)
    local vp = _vp or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080))
    local pw, ph = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
    local vpS = vp / scale
    local aX, aY = panel.AbsolutePosition.X / scale, panel.AbsolutePosition.Y / scale
    local cX = math.clamp(aX, 0, math.max(vpS.X - pw / scale, 0))
    local cY = math.clamp(aY, 0, math.max(vpS.Y - ph / scale, 0))
    if math.abs(cX - aX) > 1 or math.abs(cY - aY) > 1 then
        local p = panel.Position
        panel.Position = UDim2.new(p.X.Scale, p.X.Offset + (cX - aX), p.Y.Scale, p.Y.Offset + (cY - aY))
    end
end

-- handle: one GuiObject, or a list of them that all move the frame. canStart (optional):
-- a press begins a drag only while it returns true.
function Widgets.makeDraggable(frame, handle, canStart)
    local isList = type(handle) == "table" and rawget(handle, 1) ~= nil
    local handles = isList and handle or { handle }
    local dragging = false
    local ds, sp, dragScale
    for _, grip in ipairs(handles) do
        grip.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                if canStart and not canStart() then
                    return
                end
                dragging = true
                ds = i.Position
                sp = frame.Position
                dragScale = _getScale(frame)
                Widgets.raisePanel(frame)
            end
        end)
        grip.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
                task.defer(function()
                    Widgets.resolveOverlap(frame)
                end)
            end
        end)
    end
    local c1 = UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            -- A panel moved by hand is the newcomer the panels under it give way to
            -- (PanelPush).
            Widgets.panelArrived(frame)
            local d = i.Position - ds
            frame.Position =
                UDim2.new(sp.X.Scale, sp.X.Offset + d.X / dragScale, sp.Y.Scale, sp.Y.Offset + d.Y / dragScale)
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            task.defer(function()
                Widgets.resolveOverlap(frame)
            end)
        end
    end)
    table.insert(_uisConnections, c1)
    table.insert(_uisConnections, c2)
end

local LABEL_MEASURE_BOUNDS = Vector2.new(10000, 100)

-- A row label too long for `width` drops to the small label size and wraps onto two
-- lines; Classic truncates it.
function Widgets.fitRowLabel(label, width)
    if C.MODE.Structure.Classic then
        return
    end
    local needed = TextService:GetTextSize(label.Text, LAYOUT.Text, Enum.Font.BuilderSansMedium, LABEL_MEASURE_BOUNDS).X
    if needed <= width then
        return
    end
    TypeScale.style(label, "LabelSmall")
    label.TextWrapped = true
    label.LineHeight = 0.9
end

-- A table's lines on a property row (RowGrid): under it and between name and value, on
-- the row's last pixel so stacked rows share one. Made and removed with the structure
-- (Relayout).
function Widgets.addRowGrid(row)
    local under, between = nil, nil
    Widgets.layEach(row, function()
        local on = C.MODE.Structure.RowGrid == true
        if on and not under then
            under = Instance.new("Frame")
            under.Name = "GridUnder"
            under.BorderSizePixel = 0
            under.AnchorPoint = Vector2.new(0, 1)
            under.Position = UDim2.new(0, 0, 1, 0)
            under.Size = UDim2.new(1, 0, 0, 1)
            Widgets.paint(under, "BackgroundColor3", "Divider")
            under.Parent = row
            between = Instance.new("Frame")
            between.Name = "GridBetween"
            between.BorderSizePixel = 0
            between.Size = UDim2.new(0, 1, 1, 0)
            Widgets.paint(between, "BackgroundColor3", "Divider")
            between.Parent = row
        elseif not on and under then
            under:Destroy()
            between:Destroy()
            under, between = nil, nil
        end
        if between then
            between.Position = UDim2.new(0, LAYOUT.ContentOffset - math.ceil(LAYOUT.LabelGap / 2), 0, 0)
        end
    end)
end

function Widgets.makeRow(parent, labelText, contentBuilder, order)
    local row = Instance.new("Frame")
    row.Name = labelText:gsub("%s+", "") .. "Row"
    row.BackgroundTransparency = 1
    Widgets.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row)
    end)
    row.LayoutOrder = order or 0
    row.Parent = parent

    -- Named LabelBlob in every mode (QOLSearch and the config cog look it up); boxed only
    -- in Classic.
    local label
    local classic = C.MODE.Structure.Classic
    if classic then
        local labelBlob = Widgets.makeBlob("LabelBlob", row, UDim2.new(0, LAYOUT.LabelWidth, 1, 0))
        label = Widgets.makeLabel("Label", labelBlob, labelText, T.MutedGold)
    else
        local labelHolder = Instance.new("Frame")
        labelHolder.Name = "LabelBlob"
        labelHolder.BackgroundTransparency = 1
        Widgets.layProps(labelHolder, function()
            return { Position = UDim2.new(0, LAYOUT.RowIndent, 0, 0), Size = UDim2.new(0, LAYOUT.LabelWidth, 1, 0) }
        end)
        labelHolder.Parent = row
        label = Widgets.makeLabel("Label", labelHolder, labelText, T.MutedGold)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.Size = UDim2.new(1, 0, 1, 0)
    end
    -- Whether the label fits is decided with each layout (less a config cog's
    -- `_labelInset`).
    Widgets.layEach(label, function(inst)
        inst.TextWrapped = false
        inst.LineHeight = 1
        TypeScale.style(inst, "Label")
        Widgets.fitRowLabel(inst, LAYOUT.LabelWidth - (inst:GetAttribute("_labelInset") or 0))
    end)
    if not classic then
        Widgets.wireRowHover(row, label)
        Widgets.addRowGrid(row)
    end

    local content = contentBuilder(row)
    if content and content:IsA("GuiObject") then
        Widgets.layProps(content, function()
            return {
                Position = UDim2.new(0, LAYOUT.ContentOffset, 0, 0),
                Size = UDim2.new(1, -LAYOUT.ContentOffset, 1, 0)
            }
        end)
    end
    return row, content
end

-- Collapsible list section: an "Add" button over a list a populate routine rebuilds per
-- selection (Blender states, Decal layers). Returns section, addBtn, list; SECTION_RANK
-- places it.
function Widgets.makeListBox(body, title, addLabel, btnName, listName)
    local section, sectionBody = Widgets.makeSection(body, title, PropertyCatalog.sectionRank(title), true)
    local addBtn = Widgets.makeButton(btnName, sectionBody, addLabel, UDim2.new(1, 0, 0, 20), T.MutedGold)
    addBtn.TextSize = 9
    addBtn.LayoutOrder = 0
    local sl = Instance.new("Frame")
    sl.Name = listName
    sl.BackgroundTransparency = 1
    sl.Size = UDim2.new(1, 0, 0, 0)
    sl.AutomaticSize = Enum.AutomaticSize.Y
    sl.LayoutOrder = 1
    sl.Parent = sectionBody
    Widgets.addListLayout(sl, 3)
    return section, addBtn, sl
end

function Widgets.makeBlenderBox(body, btnName, stateListName)
    return Widgets.makeListBox(body, "Blender", "+ Add State", btnName, stateListName)
end

-- panel -> { width, height }: how small a resize by hand may make it.
local resizeMinimums = setmetatable({}, { __mode = "k" })

-- Replaces a panel's resize minimum; a value may be a function asked when a resize
-- starts.
function Widgets.setResizeMinimum(panel, minW, minH)
    local minimum = resizeMinimums[panel]
    if not minimum then
        return
    end
    minimum.width = minW or minimum.width
    minimum.height = minH or minimum.height
end

-- panel -> "x" or "y": the axis of the edge a resize by hand is dragging; nothing when
-- none is.
local resizeAxis = setmetatable({}, { __mode = "k" })

-- PropertiesTabs/PanelFit asks: a height written during a width drag is not one the user
-- chose.
function Widgets.resizingAxis(panel)
    return resizeAxis[panel]
end

local function resolveMinimum(value)
    if type(value) == "function" then
        return value()
    end
    return value
end

-- A marker that reads on any colour: a white ring inside a dark one, filled with the
-- colour it marks (never remapped). The colour wheel's ring and thumbs, stop pins, the
-- hue handle.
function Widgets.makeMarker(parent, width, height, round)
    local marker = Instance.new("Frame")
    marker.Name = "Marker"
    marker.AnchorPoint = Vector2.new(0.5, 0.5)
    marker.Size = UDim2.fromOffset(width, height)
    marker.BorderSizePixel = 0
    marker.ZIndex = 4
    marker:SetAttribute("_noColorRemap", true)
    marker.Parent = parent
    addCorner(marker, round and UDim.new(0.5, 0) or UDim.new(0, 5))
    local white = Instance.new("UIStroke")
    white.Color = Color3.new(1, 1, 1)
    white.Thickness = 2.5
    white.Parent = marker
    local outer = Instance.new("Frame")
    outer.Name = "Outline"
    outer.BackgroundTransparency = 1
    outer.AnchorPoint = Vector2.new(0.5, 0.5)
    outer.Position = UDim2.fromScale(0.5, 0.5)
    outer.Size = UDim2.new(1, 6, 1, 6)
    outer.ZIndex = 3
    outer.Parent = marker
    addCorner(outer, round and UDim.new(0.5, 0) or UDim.new(0, 7))
    local dark = Instance.new("UIStroke")
    dark.Color = Color3.new(0, 0, 0)
    dark.Transparency = 0.35
    dark.Thickness = 1.5
    dark.Parent = outer
    return marker
end

-- A clear frame on the panel's ScreenGui that keeps to the panel's rectangle, visibility
-- and layer: it hosts the resize handles of a list-laid panel (the list would take them
-- in). Goes with the panel.
local function makeEdgeOverlay(panel)
    local overlay = Instance.new("Frame")
    overlay.Name = "PanelEdges"
    overlay.BackgroundTransparency = 1
    overlay.BorderSizePixel = 0
    local function sync()
        local screenGui = panel:FindFirstAncestorOfClass("ScreenGui")
        if not panel.Parent or not screenGui then
            overlay.Visible = false
            return
        end
        if overlay.Parent ~= screenGui then
            overlay.Parent = screenGui
        end
        local scale = _getScale(panel)
        overlay.Position = UDim2.fromOffset(panel.AbsolutePosition.X / scale, panel.AbsolutePosition.Y / scale)
        overlay.Size = UDim2.fromOffset(panel.AbsoluteSize.X / scale, panel.AbsoluteSize.Y / scale)
        overlay.Visible = panel.Visible
        overlay.ZIndex = panel.ZIndex + 1
    end
    sync()
    for _, property in ipairs({ "Parent", "AbsolutePosition", "AbsoluteSize", "Visible", "ZIndex" }) do
        table.insert(_uisConnections, panel:GetPropertyChangedSignal(property):Connect(sync))
    end
    panel.Destroying:Connect(function()
        overlay:Destroy()
    end)
    return overlay
end

-- Edge resize: hovering an edge lights a glow inside it, a drag resizes.
-- options.topInset: how far under the panel's top its visible frame starts (a tab above
-- it); the top and side handles follow the frame, not the panel's rectangle.
-- options.grabMoves: an edge pressed before its glow shows moves the panel instead.
-- options.widthOnly: only the side edges resize, for a panel whose height follows its
-- rows.
function Widgets.makeResizable(panel, minW, minH, options)
    minW = minW or 80
    minH = minH or 60
    resizeMinimums[panel] = { width = minW, height = minH }
    local topInset = options and options.topInset or 0
    local grabMoves = options ~= nil and options.grabMoves == true
    local EDGE_W = 12
    local HOVER_DELAY = 0.4
    local GLOW_W = 6
    local GLOW_ROTATION = { L = 0, R = 180, T = 90, B = 270 }
    -- Handles reach HW into the content area.
    local HW = EDGE_W / 2
    local function fadeIn()
        return Motion.info(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    local function fadeOut()
        return Motion.info(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end
    -- Handles sit inside the panel's UIPadding; with padding wider than half a handle
    -- they move out by the difference to the real edge. A list-laid panel's handles sit
    -- on an overlay (makeEdgeOverlay).
    local host = panel
    if panel:FindFirstChildOfClass("UIListLayout") then
        host = makeEdgeOverlay(panel)
    end
    local padding = host:FindFirstChildOfClass("UIPadding")
    local function reach(side)
        return math.max(0, (padding and padding["Padding" .. side].Offset or 0) - HW)
    end
    local edges = {
        {
            name = "R",
            size = UDim2.new(0, EDGE_W, 1, -topInset),
            pos = function()
                return UDim2.new(1, -HW + reach("Right"), 0, topInset)
            end,
            ax = "x",
            dir = 1
        },
        {
            name = "L",
            size = UDim2.new(0, EDGE_W, 1, -topInset),
            pos = function()
                return UDim2.new(0, -HW - reach("Left"), 0, topInset)
            end,
            ax = "x",
            dir = -1,
            moveAxis = true
        },
        {
            name = "B",
            size = UDim2.new(1, 0, 0, EDGE_W),
            pos = function()
                return UDim2.new(0, 0, 1, -HW + reach("Bottom"))
            end,
            ax = "y",
            dir = 1
        },
        {
            name = "T",
            size = UDim2.new(1, 0, 0, EDGE_W),
            pos = function()
                return UDim2.new(0, 0, 0, topInset - HW - reach("Top"))
            end,
            ax = "y",
            dir = -1,
            moveAxis = true
        }
    }
    if options and options.widthOnly then
        edges = { edges[1], edges[2] }
    end
    for _, edge in ipairs(edges) do
        local handle = Instance.new("TextButton")
        handle.Name = "Edge_" .. edge.name
        handle.BackgroundTransparency = 1
        handle.Text = ""
        handle.Size = edge.size
        Widgets.lay(handle, "Position", edge.pos)
        handle.ZIndex = 8
        handle.BorderSizePixel = 0
        handle.AutoButtonColor = false
        handle.Parent = host
        -- Inner glow along the hovered edge: inside the panel, inset by the corner
        -- radius, fading inward.
        local highlight = Instance.new("Frame")
        highlight.Name = "EHL_" .. edge.name
        highlight.BackgroundColor3 = T.Gold
        highlight.BackgroundTransparency = 1
        highlight.BorderSizePixel = 0
        highlight.Visible = false
        highlight.ZIndex = 50
        highlight.Parent = host
        local glow = Instance.new("UIGradient")
        glow.Rotation = GLOW_ROTATION[edge.name]
        glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
        glow.Parent = highlight

        local hoverTimer, activated, resizing = nil, false, false
        -- True while a press that moves the panel is held (options.grabMoves): no glow
        -- meanwhile.
        local moving = false
        local startMouse, startSize, startPos, scale, sizeScale

        -- Children sit inside the panel's UIPadding, so the glow backs out of it to reach
        -- the true edge.
        local function positionHighlight()
            if not panel.Parent then
                return
            end
            local pad = host:FindFirstChildOfClass("UIPadding")
            local padL = pad and pad.PaddingLeft.Offset or 0
            local padR = pad and pad.PaddingRight.Offset or 0
            local padT = pad and pad.PaddingTop.Offset or 0
            local padB = pad and pad.PaddingBottom.Offset or 0
            local CR = T.BigCorner.Offset
            highlight.BackgroundColor3 = T.Gold
            if edge.name == "R" then
                highlight.Position = UDim2.new(1, padR - GLOW_W, 0, topInset + CR - padT)
                highlight.Size = UDim2.new(0, GLOW_W, 1, padT + padB - CR * 2 - topInset)
            elseif edge.name == "L" then
                highlight.Position = UDim2.new(0, -padL, 0, topInset + CR - padT)
                highlight.Size = UDim2.new(0, GLOW_W, 1, padT + padB - CR * 2 - topInset)
            elseif edge.name == "B" then
                highlight.Position = UDim2.new(0, CR - padL, 1, padB - GLOW_W)
                highlight.Size = UDim2.new(1, padL + padR - CR * 2, 0, GLOW_W)
            elseif edge.name == "T" then
                highlight.Position = UDim2.new(0, CR - padL, 0, topInset - padT)
                highlight.Size = UDim2.new(1, padL + padR - CR * 2, 0, GLOW_W)
            end
        end

        local function armAfterHover()
            if hoverTimer then
                task.cancel(hoverTimer)
            end
            hoverTimer = task.delay(HOVER_DELAY, function()
                positionHighlight()
                highlight.Visible = true
                activated = true
                TweenService:Create(highlight, fadeIn(), { BackgroundTransparency = 0.2 }):Play()
            end)
        end
        local function pointerOnHandle()
            local mouse = UserInputService:GetMouseLocation()
            local origin, size = handle.AbsolutePosition, handle.AbsoluteSize
            return mouse.X >= origin.X
                and mouse.X <= origin.X + size.X
                and mouse.Y >= origin.Y
                and mouse.Y <= origin.Y + size.Y
        end
        handle.MouseEnter:Connect(function()
            if resizing or moving or Widgets.pointerBlocked(handle) then
                return
            end
            armAfterHover()
        end)
        handle.MouseLeave:Connect(function()
            if hoverTimer then
                task.cancel(hoverTimer)
                hoverTimer = nil
            end
            if not resizing then
                activated = false
                local tw = TweenService:Create(highlight, fadeOut(), { BackgroundTransparency = 1 })
                tw:Play()
                tw.Completed:Once(function()
                    if not activated then
                        highlight.Visible = false
                    end
                end)
            end
        end)
        handle.MouseButton1Down:Connect(function()
            if not activated then
                if grabMoves then
                    moving = true
                    if hoverTimer then
                        task.cancel(hoverTimer)
                        hoverTimer = nil
                    end
                end
                return
            end
            resizing = true
            scale = _getScale(panel)
            resizeAxis[panel] = edge.ax
            minW = resolveMinimum(resizeMinimums[panel].width)
            minH = resolveMinimum(resizeMinimums[panel].height)
            -- Size.Offset is rendered through the panel's own UIScale (if any);
            -- Position.Offset is not.
            local ownScale = panel:FindFirstChildOfClass("UIScale")
            sizeScale = scale * (ownScale and ownScale.Scale or 1)
            startMouse = UserInputService:GetMouseLocation()
            startSize = panel.Size
            startPos = panel.Position
            positionHighlight()
        end)
        local c1 = UserInputService.InputChanged:Connect(function(input)
            if not resizing or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            -- As with a drag: a panel resized by hand is the newcomer (PanelPush).
            Widgets.panelArrived(panel)
            local mouse = UserInputService:GetMouseLocation()
            local dx, dy = (mouse.X - startMouse.X) / sizeScale, (mouse.Y - startMouse.Y) / sizeScale
            local posRatio = sizeScale / scale
            local w, h, px, py = startSize.X.Offset, startSize.Y.Offset, startPos.X.Offset, startPos.Y.Offset
            if edge.ax == "x" then
                local nW = math.max(minW, w + dx * edge.dir)
                panel.Size = UDim2.new(0, nW, startSize.Y.Scale, h)
                if edge.moveAxis then
                    panel.Position = UDim2.new(startPos.X.Scale, px + (w - nW) * posRatio, startPos.Y.Scale, py)
                end
            else
                local nH = math.max(minH, h + dy * edge.dir)
                panel.Size = UDim2.new(startSize.X.Scale, w, 0, nH)
                if edge.moveAxis then
                    panel.Position = UDim2.new(startPos.X.Scale, px, startPos.Y.Scale, py + (h - nH) * posRatio)
                end
            end
            positionHighlight()
        end)
        local c2 = UserInputService.InputEnded:Connect(function(input)
            -- Let go after a move with the cursor still on the edge: the hover starts
            -- over.
            if input.UserInputType == Enum.UserInputType.MouseButton1 and moving then
                moving = false
                if pointerOnHandle() and not Widgets.pointerBlocked(handle) then
                    armAfterHover()
                end
            end
            if input.UserInputType == Enum.UserInputType.MouseButton1 and resizing then
                resizing = false
                activated = false
                resizeAxis[panel] = nil
                local tw = TweenService:Create(highlight, fadeOut(), { BackgroundTransparency = 1 })
                tw:Play()
                tw.Completed:Once(function()
                    highlight.Visible = false
                end)
                task.defer(function()
                    Widgets.resolveOverlap(panel)
                end)
                -- Modules/PanelPersistence sets this hook and saves the size along the
                -- dragged axis.
                if Widgets.onPanelResized then
                    Widgets.onPanelResized(panel, edge.ax)
                end
            end
        end)
        table.insert(_uisConnections, c1)
        table.insert(_uisConnections, c2)
        if grabMoves then
            Widgets.makeDraggable(panel, handle, function()
                return not activated
            end)
        end
    end
end

-- Mixins that add their functions to this table.
require(script.Parent.WidgetPointer)(Widgets)
require(script.Parent.WidgetHover)(Widgets)
require(script.Parent.WidgetToggle)(Widgets)
require(script.Parent.WidgetDropdown)(Widgets)
require(script.Parent.WidgetToast)(Widgets)
require(script.Parent.WidgetAxis)(Widgets)
require(script.Parent.WidgetSections)(Widgets)
require(script.Parent.WidgetRows)(Widgets)
require(script.Parent.WidgetPropToggles)(Widgets)
require(script.Parent.ToolShell)(Widgets)
require(script.Parent.WidgetDeck)(Widgets)
require(script.Parent.PanelChrome)(Widgets)
require(script.Parent.WidgetSegments)(Widgets)
require(script.Parent.PanelStack)(Widgets)
require(script.Parent.PanelPush)(Widgets)
return Widgets
