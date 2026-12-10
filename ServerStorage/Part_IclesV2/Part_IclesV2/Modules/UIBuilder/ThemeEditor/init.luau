--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeEditor  -  the Theme Editor's panel outside Classic: parts on the left, the chosen part's page
    on the right, a theme code row and Reset / Try on UI / Cancel / Apply. ThemeWiring fills the parts
    and pages (Rows) and drives it; Catalogue says what goes where. Its Preview is
    ThemeEditor/Showcase, built apart from the UI by ThemeWiring.
    Returns build(screenGui) -> refs (merged into the UI's refs, hence the Theme prefixes):
      ThemeEditor, ThemePreviewButton, ThemeInvertButton, ThemePickButton, ThemeCloseButton,
      ModeDropdown, ModeOnChanged, the Hue row (ThemeHueStrip, ThemeHueRamp, ThemeHueHandle,
      ThemeHueCatcher, ThemeHueBox, ThemeHueReset), ThemeBaseDropdown / ThemeBaseOnChanged ("Based
      on", in Custom), ThemePresetDropdown / ThemePresetOnChanged (other modes), TextSizeDropdown,
      TextSizeOnChanged, ThemeNameBox, ThemePartsList, ThemePage, ThemeCodeBox, CopyTheme,
      ImportTheme, ThemeNotice, ResetTheme, TryTheme, CancelTheme, ApplyTheme
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local ThemeModes = require(script.Parent.ThemeModes)
local ThemeSchema = require(script.Parent.ThemeSchema)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

-- Width of the code row's two buttons.
local CODE_BUTTON = 76

-- A scrolling column of rows, its scroll bar themed.
local function column(parent, name)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = name
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = T.ScrollBar
    scroll.Parent = parent
    table.insert(W.getThemed().scrollbars, scroll)
    W.addListLayout(scroll, 2)
    W.addPadding(scroll, 0, 8, 2, 8)
    return scroll
end

-- A header label in `frame` and the frame its control fills beside it.
local function labelledSlot(frame, labelText)
    local function labelWidth()
        return math.floor(PanelSizes.get().ThemeEditorLabel * 0.7)
    end
    W.makeRowLabel(frame, labelText, labelWidth)
    local slot = Instance.new("Frame")
    slot.Name = "Slot"
    slot.BackgroundTransparency = 1
    W.layProps(slot, function()
        local left = labelWidth() + LAYOUT.LabelGap
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 1, 0) }
    end)
    slot.Parent = frame
    return slot
end

-- Half a header row: a label and the frame its control fills.
local function half(row, side, labelText)
    local frame = Instance.new("Frame")
    frame.Name = labelText:gsub("%s+", "")
    frame.BackgroundTransparency = 1
    W.layProps(frame, function()
        return {
            Position = UDim2.new(side == 1 and 0 or 0.5, side == 1 and 0 or LAYOUT.LabelGap, 0, 0),
            Size = UDim2.new(0.5, -LAYOUT.LabelGap, 1, 0)
        }
    end)
    frame.Parent = row
    return labelledSlot(frame, labelText)
end

local function dropdownIn(slot, name, options, current)
    local label, wrap, onChanged = W.makeDropdown(name, slot, options, current)
    wrap.Position = UDim2.new(0, 0, 0, 0)
    wrap.Size = UDim2.new(1, 0, 1, 0)
    return label, onChanged
end

local function buildTitleBar(panel, refs)
    local bar = W.makeTitleBar(panel, "Theme Editor", 0)
    W.makeDraggable(panel, bar.dragHandle)
    refs.ThemeCloseButton = bar.close
    local tools = Instance.new("Frame")
    tools.Name = "Tools"
    tools.BackgroundTransparency = 1
    tools.AnchorPoint = Vector2.new(1, 0.5)
    W.layProps(tools, function()
        return {
            Position = UDim2.new(1, -(LAYOUT.IconSlot + LAYOUT.LabelGap), 0.5, 0),
            Size = UDim2.new(0, 0, 0, LAYOUT.Row - 6)
        }
    end)
    tools.AutomaticSize = Enum.AutomaticSize.X
    tools.ZIndex = 3
    tools.Parent = bar.header
    W.addListLayout(tools, "LabelGap", Enum.FillDirection.Horizontal)
    -- Preview Edits: a segment, lit while the Preview is open, so it reads as the
    -- editor's switch.
    local previewStrip = W.makeSegmentStrip(tools, "PreviewEdits")
    previewStrip.AutomaticSize = Enum.AutomaticSize.X
    previewStrip.Size = UDim2.fromScale(0, 1)
    previewStrip.LayoutOrder = 0
    refs.ThemePreviewButton = W.makeSegment(previewStrip, "Toggle", "Preview Edits", 1)
    refs.ThemeInvertButton = W.makeTextButton(tools, "Invert", "Invert", 1, "TextSecondary")
    refs.ThemePickButton = W.makeTextButton(tools, "Pick", "Pick", 2, "TextSecondary")
    bar.title.Size = UDim2.new(0.5, 0, 1, 0)
    bar.dragHandle.Size = UDim2.new(0.5, 0, 1, 0)
end

-- Mode and its second choice ("Based on" in Custom, else "Preset"), text size and name.
-- Both second choices are made and the mode shows one, so a mode change needs no rebuild.
local function buildHeader(panel, refs)
    local first = W.makeRowFrame(panel, "HeaderModes", 1)
    refs.ModeDropdown, refs.ModeOnChanged = dropdownIn(half(first, 1, "Mode"), "Mode", ThemeModes.ORDER, T.Mode)
    local baseSlot = half(first, 2, "Based on")
    refs.ThemeBaseDropdown, refs.ThemeBaseOnChanged =
        dropdownIn(baseSlot, "Base", ThemeSchema.BASES, C.MODE.Base or ThemeModes.DEFAULT)
    local presetNames = { "Custom" }
    for _, preset in ipairs(C.THEME_PRESETS) do
        table.insert(presetNames, preset.name)
    end
    local presetSlot = half(first, 2, "Preset")
    refs.ThemePresetDropdown, refs.ThemePresetOnChanged = dropdownIn(presetSlot, "Preset", presetNames, "Custom")
    W.layEach(first, function()
        local custom = C.MODE.Id == "Custom"
        baseSlot.Parent.Visible = custom
        presetSlot.Parent.Visible = not custom
    end)

    local second = W.makeRowFrame(panel, "HeaderNames", 2)
    local sizeNames = {}
    for _, size in ipairs(ThemeModes.TEXT_SIZES) do
        table.insert(sizeNames, tostring(size))
    end
    refs.TextSizeDropdown, refs.TextSizeOnChanged =
        dropdownIn(half(second, 1, "Text size"), "TextSize", sizeNames, tostring(T.TextSize))
    local nameBox, nameField = W.makeTextField(half(second, 2, "Name"), "Name", "", Enum.TextXAlignment.Left)
    nameField.Size = UDim2.new(1, 0, 1, 0)
    nameBox.PlaceholderText = "Untitled"
    TypeScale.style(nameBox, "Value")
    refs.ThemeNameBox = nameBox
end

-- The Hue row: a strip of the accent round the hue circle with a handle at the turn, the
-- turn in degrees, and 0° (as made). ThemeWiring paints the strip from Constants.HueBase
-- and drives the turn.
local function buildHue(panel, refs)
    local row = W.makeRowFrame(panel, "HeaderHue", 3)
    local slot = labelledSlot(row, "Hue")
    W.addListLayout(slot, "LabelGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center

    local strip = Instance.new("Frame")
    strip.Name = "HueStrip"
    strip.BackgroundColor3 = Color3.new(1, 1, 1)
    strip.BorderSizePixel = 0
    strip.LayoutOrder = 1
    strip:SetAttribute("_noColorRemap", true)
    W.lay(strip, "Size", function()
        return UDim2.new(0, 0, 0, LAYOUT.Row - 10)
    end)
    strip.Parent = slot
    W.addCorner(strip)
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = strip
    local ramp = Instance.new("UIGradient")
    ramp.Parent = strip
    local handle = W.makeMarker(strip, 10, 0, false)
    handle.Name = "Handle"
    handle.Size = UDim2.new(0, 10, 1, 8)
    handle.Position = UDim2.fromScale(0, 0.5)
    local catcher = Instance.new("TextButton")
    catcher.Name = "HueInput"
    catcher.BackgroundTransparency = 1
    catcher.Text = ""
    catcher.AutoButtonColor = false
    catcher.Size = UDim2.new(1, 0, 1, 8)
    catcher.Position = UDim2.fromOffset(0, -4)
    catcher.ZIndex = 6
    catcher.Parent = strip

    local box, field = W.makeTextField(slot, "HueDegrees", "0°", Enum.TextXAlignment.Right)
    field.LayoutOrder = 2
    W.lay(field, "Size", function()
        return UDim2.new(0, LAYOUT.Text * 4 + LAYOUT.FieldPad * 2, 1, -2)
    end)
    refs.ThemeHueReset = W.makeTextButton(slot, "HueReset", "0°", 3, "TextSecondary")
    refs.ThemeHueStrip = strip
    refs.ThemeHueRamp = ramp
    refs.ThemeHueHandle = handle
    refs.ThemeHueCatcher = catcher
    refs.ThemeHueBox = box
end

-- The parts column and the page column, side by side at a fixed height (by text size).
local function buildBody(panel, refs)
    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    W.lay(body, "Size", function()
        return UDim2.new(1, 0, 0, PanelSizes.get().ThemeEditorBody)
    end)
    body.LayoutOrder = 4
    body.Parent = panel
    local parts = column(body, "Parts")
    W.lay(parts, "Size", function()
        return UDim2.new(0, PanelSizes.get().ThemeEditorParts, 1, 0)
    end)
    local page = column(body, "Page")
    W.layProps(page, function()
        local left = PanelSizes.get().ThemeEditorParts + LAYOUT.LabelGap
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 1, 0) }
    end)
    W.lay(page:FindFirstChildOfClass("UIListLayout"), "Padding", function()
        return UDim.new(0, LAYOUT.RowGap)
    end)
    refs.ThemePartsList = parts
    refs.ThemePage = page
end

-- The theme code with Copy and Import, the notice under it, and Reset / Try on UI /
-- Cancel / Apply.
local function buildFooter(panel, refs)
    local codeRow = W.makeRowFrame(panel, "Code", 6)
    local codeBox, codeField = W.makeTextField(codeRow, "ThemeCode", "", Enum.TextXAlignment.Left)
    W.lay(codeField, "Size", function()
        return UDim2.new(1, -(CODE_BUTTON + LAYOUT.LabelGap) * 2, 1, 0)
    end)
    codeBox.PlaceholderText = "Paste a theme code, or Copy this theme's"
    codeBox.TextTruncate = Enum.TextTruncate.AtEnd
    TypeScale.style(codeBox, "Caption")
    refs.ThemeCodeBox = codeBox
    refs.CopyTheme = W.makeActionButton(codeRow, "Copy", "Copy")
    W.layProps(refs.CopyTheme, function()
        return {
            Size = UDim2.new(0, CODE_BUTTON, 1, 0),
            Position = UDim2.new(1, -(CODE_BUTTON * 2 + LAYOUT.LabelGap), 0, 0)
        }
    end)
    refs.ImportTheme = W.makeActionButton(codeRow, "Import", "Import")
    refs.ImportTheme.Size = UDim2.new(0, CODE_BUTTON, 1, 0)
    refs.ImportTheme.Position = UDim2.new(1, -CODE_BUTTON, 0, 0)

    local notice = Instance.new("TextLabel")
    notice.Name = "Notice"
    notice.BackgroundTransparency = 1
    notice.Text = ""
    notice.TextXAlignment = Enum.TextXAlignment.Left
    notice.TextWrapped = true
    notice.Size = UDim2.new(1, 0, 0, 0)
    notice.AutomaticSize = Enum.AutomaticSize.Y
    notice.LayoutOrder = 7
    notice.Visible = false
    TypeScale.style(notice, "Caption")
    W.paint(notice, "TextColor3", "Warning")
    notice.Parent = panel
    refs.ThemeNotice = notice

    local actions = W.makeButtonRow(panel, "Actions", {
        { name = "Reset", text = "Reset", role = "Danger" },
        { name = "Try", text = "Try on UI", role = "Accent" },
        { name = "Cancel", text = "Cancel", role = "TextSecondary" },
        { name = "Apply", text = "Apply", role = "Success" }
    }, 8)
    refs.ResetTheme = actions[1]
    refs.TryTheme = actions[2]
    refs.CancelTheme = actions[3]
    refs.ApplyTheme = actions[4]
end

return function(screenGui)
    local refs = {}
    local panel = W.makePanel(screenGui, "ThemeEditor", PanelSizes.of("ThemeEditor"))
    W.lay(panel, "Position", function()
        return UDim2.new(0.5, -PanelSizes.get().ThemeEditor / 2, 0, 24)
    end)
    panel.ZIndex = 5
    panel.Visible = false
    refs.ThemeEditor = panel
    buildTitleBar(panel, refs)
    buildHeader(panel, refs)
    buildHue(panel, refs)
    W.makeDivider(panel, 3)
    buildBody(panel, refs)
    W.makeDivider(panel, 5)
    buildFooter(panel, refs)
    return refs
end
