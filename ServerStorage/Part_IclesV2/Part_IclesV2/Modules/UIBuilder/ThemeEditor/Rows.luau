--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Rows  -  the Theme Editor's rows: a part in the parts list, a section of a page (a layer with its
    tick, open or closed) and a setting by its ThemeSchema kind, bound to the editor's draft.
      Rows.part(list, part, selected, order) -> button (a locked part is a greyed label: nil)
      Rows.pageHeading(page, title, note)
      Rows.section(page, section, order, opened, ticked, onTick, onOpen) -> body
      Rows.setting(body, entry, order, binding)
    binding: { get() -> the stored value or nil, shown() -> what shows while nothing is stored,
               set(value) (nil clears a setting whose default is the mode's), pickColor(color, onPicked) }
    A short list of choices is a segment strip, a long one a dropdown; a font or a sound is a
    dropdown of names beside a box for an asset id.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local PanelSizes = require(script.Parent.Parent.PanelSizes)
local ThemeSchema = require(script.Parent.Parent.ThemeSchema)
local Catalogue = require(script.Parent.Catalogue)
local LAYOUT = C.LAYOUT

local Rows = {}

local SWATCH = 20
-- Width of a section's chevron, as the Properties panel's sections draw it.
local CHEVRON = 14
-- A choice list this short, of words this short, is a segment strip.
local SEGMENT_CHOICES, SEGMENT_LETTERS = 5, 9
-- A part's text inset in the parts list (a segment's own padding), and the extra for
-- grouped parts.
local PART_INSET, GROUP_INDENT = 6, 14
-- What an unset setting shows: the dropdown entry that clears a font or sound, an
-- optional colour's placeholder.
local UNSET = "(none)"

-- Where a row's value starts, past its label (it follows the layout, as everything placed
-- from it).
local function valueOffset()
    return PanelSizes.get().ThemeEditorLabel + LAYOUT.LabelGap
end

local function labelled(body, entry, order)
    local row = W.makeRowFrame(body, entry.path, order)
    W.makeRowLabel(row, Catalogue.label(entry), PanelSizes.of("ThemeEditorLabel"))
    return row
end

local function fillFrom(control, from)
    W.layProps(control, function()
        local left = from()
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 1, 0) }
    end)
end

local function fieldIn(row, name, text, alignment, from)
    local box, field = W.makeTextField(row, name, text, alignment)
    fillFrom(field, from)
    return box, field
end

function Rows.part(list, part, selected, order)
    if part.locked then
        local label = Instance.new("TextLabel")
        label.Name = "Locked"
        label.BackgroundTransparency = 1
        label.Text = part.label
        label.TextXAlignment = Enum.TextXAlignment.Left
        W.lay(label, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)
        label.LayoutOrder = order
        TypeScale.style(label, "Label")
        W.paint(label, "TextColor3", "TextDisabled")
        label.Parent = list
        W.addPadding(label, PART_INSET + (part.group and GROUP_INDENT or 0), PART_INSET, 0, 0)
        return nil
    end
    local button = W.makeSegment(list, "Part" .. order, part.label, order)
    button.AutomaticSize = Enum.AutomaticSize.None
    W.lay(button, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row)
    end)
    button.TextXAlignment = Enum.TextXAlignment.Left
    -- The segment's own padding moves in: a second UIPadding on one object is ignored.
    if part.group then
        button:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, PART_INSET + GROUP_INDENT)
    end
    W.paintSegment(button, selected)
    return button
end

-- A group heading in the parts list: a caption and a rule to the edge, so it reads as a
-- heading.
function Rows.group(list, text, order)
    local row = Instance.new("Frame")
    row.Name = "Group"
    row.BackgroundTransparency = 1
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row - 6)
    end)
    row.LayoutOrder = order
    row.Parent = list
    W.addPadding(row, PART_INSET, PART_INSET, 0, 0)
    local layout = W.addListLayout(row, "LabelGap", Enum.FillDirection.Horizontal)
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    local label = Instance.new("TextLabel")
    label.Name = "Title"
    label.BackgroundTransparency = 1
    label.Text = text
    label.AutomaticSize = Enum.AutomaticSize.X
    label.Size = UDim2.new(0, 0, 1, 0)
    label.LayoutOrder = 1
    TypeScale.style(label, "Caption")
    W.paint(label, "TextColor3", "TextSecondary")
    label.Parent = row
    local rule = Instance.new("Frame")
    rule.Name = "Rule"
    rule.BorderSizePixel = 0
    rule.Size = UDim2.new(0, 0, 0, 1)
    rule.LayoutOrder = 2
    W.paint(rule, "BackgroundColor3", "Divider")
    rule.Parent = row
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = rule
end

function Rows.pageHeading(page, title, note)
    local row = W.makeRowFrame(page, "Heading", 0)
    local heading = Instance.new("TextLabel")
    heading.Name = "Title"
    heading.BackgroundTransparency = 1
    heading.Text = title
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.Size = UDim2.new(0.5, 0, 1, 0)
    TypeScale.style(heading, "Type")
    W.paint(heading, "TextColor3", "TextHeading")
    heading.Parent = row
    local hint = Instance.new("TextLabel")
    hint.Name = "Note"
    hint.BackgroundTransparency = 1
    hint.Text = note or ""
    hint.TextXAlignment = Enum.TextXAlignment.Right
    hint.TextTruncate = Enum.TextTruncate.AtEnd
    hint.AnchorPoint = Vector2.new(1, 0)
    hint.Position = UDim2.new(1, 0, 0, 0)
    hint.Size = UDim2.new(0.5, 0, 1, 0)
    TypeScale.style(hint, "Caption")
    W.paint(hint, "TextColor3", "TextSecondary")
    hint.Parent = row
end

-- A section: its tick (a layer that can be off), title and opening chevron; returns its
-- body.
function Rows.section(page, section, order, opened, ticked, onTick, onOpen)
    local header = W.makeRowFrame(page, "Section_" .. section.key, order)
    local tick = nil
    if section.toggle then
        tick = W.makeToggle("Tick", header, false)
        tick.AnchorPoint = Vector2.new(0, 0.5)
        tick.Position = UDim2.new(0, 0, 0.5, 0)
        tick:SetAttribute("IsOn", ticked == true)
        tick:GetAttributeChangedSignal("IsOn"):Connect(function()
            onTick(tick:GetAttribute("IsOn") == true)
        end)
    end
    local opener = Instance.new("TextButton")
    opener.Name = "Opener"
    opener.BackgroundTransparency = 1
    opener.AutoButtonColor = false
    opener.Text = section.title
    opener.TextXAlignment = Enum.TextXAlignment.Left
    fillFrom(opener, function()
        return tick and tick.Size.X.Offset + LAYOUT.LabelGap or 0
    end)
    TypeScale.style(opener, "Group")
    W.paint(opener, "TextColor3", (section.toggle and not ticked) and "TextSecondary" or "TextHeading")
    opener.Parent = header
    W.addPadding(opener, CHEVRON + 4, 0, 0, 0)
    opener.Activated:Connect(onOpen)
    -- The arrow keeps "▼" / "▶" as its state; attachChevron draws the line chevron over
    -- it.
    local arrow = Instance.new("TextLabel")
    arrow.Name = "Arrow"
    arrow.BackgroundTransparency = 1
    arrow.Text = opened and "▼" or "▶"
    arrow.Position = UDim2.new(0, -(CHEVRON + 4), 0, 0)
    arrow.Size = UDim2.new(0, CHEVRON, 1, 0)
    TypeScale.style(arrow, "Chevron")
    arrow.Parent = opener
    W.attachChevron(arrow)

    local body = Instance.new("Frame")
    body.Name = "Body_" .. section.key
    body.BackgroundTransparency = 1
    body.Size = UDim2.new(1, 0, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.LayoutOrder = order + 0.5
    body.Visible = opened
    body.Parent = page
    W.addListLayout(body, "RowGap")
    W.addPadding(body, 12, 0, 0, 6)
    return body
end

local function colorRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local stored = binding.get()
    -- An optional colour left unset (an image's text colour) shows as none, not as white.
    local shownHex = stored or binding.shown()
    local swatch = Instance.new("TextButton")
    swatch.Name = "Swatch"
    swatch.Text = ""
    swatch.AutoButtonColor = false
    swatch.BorderSizePixel = 0
    swatch.BackgroundColor3 = C.hexToColor3(shownHex or "#FFFFFF") or Color3.new(1, 1, 1)
    swatch.BackgroundTransparency = shownHex and 0 or 1
    swatch.AnchorPoint = Vector2.new(0, 0.5)
    W.lay(swatch, "Position", function()
        return UDim2.new(0, valueOffset(), 0.5, 0)
    end)
    swatch.Size = UDim2.new(0, SWATCH, 0, SWATCH)
    -- A user colour: the theme's colour-matching pass must not repaint it.
    swatch:SetAttribute("_noColorRemap", true)
    swatch.Parent = row
    W.addCorner(swatch)
    W.addStroke(swatch)
    local box = fieldIn(row, "Hex", stored or "", Enum.TextXAlignment.Left, function()
        return valueOffset() + SWATCH + LAYOUT.LabelGap
    end)
    box.PlaceholderText = stored and "" or (shownHex or UNSET)
    local function commit(hex)
        binding.set(hex)
        local now = hex or binding.shown()
        box.Text = hex or ""
        box.PlaceholderText = hex and "" or (now or UNSET)
        swatch.BackgroundColor3 = C.hexToColor3(now or "#FFFFFF") or swatch.BackgroundColor3
        swatch.BackgroundTransparency = now and 0 or 1
    end
    box.FocusLost:Connect(function()
        local text = string.upper((box.Text:gsub("%s", "")))
        if text == "" and entry.default == nil then
            commit(nil)
            return
        end
        if string.sub(text, 1, 1) ~= "#" then
            text = "#" .. text
        end
        if C.hexToColor3(text) then
            commit(text)
        else
            box.Text = binding.get() or ""
        end
    end)
    swatch.Activated:Connect(function()
        binding.pickColor(swatch.BackgroundColor3, function(color)
            commit(C.color3ToHex(color))
        end)
    end)
end

local function numberRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local stored = binding.get()
    local box = fieldIn(row, "Number", stored ~= nil and tostring(stored) or "", Enum.TextXAlignment.Right, valueOffset)
    box.PlaceholderText = stored == nil and tostring(binding.shown() or "") or ""
    box.FocusLost:Connect(function()
        local number = tonumber(box.Text)
        if box.Text == "" and entry.default == nil then
            binding.set(nil)
        elseif number then
            binding.set(number)
        end
        local now = binding.get()
        box.Text = now ~= nil and tostring(now) or ""
    end)
end

local function choiceRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local names = {}
    local longest = 0
    for _, choice in ipairs(entry.choices) do
        table.insert(names, tostring(choice))
        longest = math.max(longest, #tostring(choice))
    end
    local current = binding.get()
    if current == nil then
        current = binding.shown()
    end
    local function pick(name)
        for _, choice in ipairs(entry.choices) do
            if tostring(choice) == name then
                binding.set(choice)
            end
        end
    end
    if #names <= SEGMENT_CHOICES and longest <= SEGMENT_LETTERS then
        local strip = W.makeSegmentStrip(row, "Choices")
        fillFrom(strip, valueOffset)
        local segments = {}
        for index, name in ipairs(names) do
            local segment = W.makeSegment(strip, name, name, index, { fill = true })
            segments[name] = segment
            W.paintSegment(segment, name == tostring(current))
            segment.Activated:Connect(function()
                for other, button in pairs(segments) do
                    W.paintSegment(button, other == name)
                end
                pick(name)
            end)
        end
        return
    end
    local _, wrap, onChanged = W.makeDropdown("Choice", row, names, tostring(current or ""))
    fillFrom(wrap, valueOffset)
    onChanged(pick)
end

local function toggleRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local toggle = W.makeToggle("Toggle", row, true)
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, 0, 0.5, 0)
    local current = binding.get()
    if current == nil then
        current = binding.shown()
    end
    toggle:SetAttribute("IsOn", current == true)
    toggle:GetAttributeChangedSignal("IsOn"):Connect(function()
        binding.set(toggle:GetAttribute("IsOn") == true)
    end)
end

local function textRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local stored = binding.get()
    local text = stored
    if entry.kind == "assets" then
        text = table.concat(stored or {}, ", ")
    end
    local box = fieldIn(row, "Text", text or "", Enum.TextXAlignment.Left, valueOffset)
    box.TextTruncate = Enum.TextTruncate.AtEnd
    box.PlaceholderText = entry.kind == "text" and "" or "rbxassetid://..."
    box.FocusLost:Connect(function()
        if entry.kind == "assets" then
            local ids = {}
            for piece in string.gmatch(box.Text, "[^,%s]+") do
                table.insert(ids, piece)
            end
            binding.set(#ids > 0 and ids or nil)
            box.Text = table.concat(binding.get() or {}, ", ")
            return
        end
        binding.set(box.Text)
        box.Text = binding.get() or ""
    end)
end

local function listedRow(body, entry, order, binding)
    local row = labelled(body, entry, order)
    local names = { UNSET }
    for _, name in ipairs(ThemeSchema.offered(entry.kind)) do
        table.insert(names, name)
    end
    local stored = binding.get()
    local isId = type(stored) == "string" and string.find(stored, "^rbxassetid://") ~= nil
    local shown = stored
    if shown == nil or shown == "" then
        shown = UNSET
    end
    -- Three fifths of the value column for the names, the rest for an id.
    local _, wrap, onChanged = W.makeDropdown("Name", row, names, isId and UNSET or shown)
    W.layProps(wrap, function()
        local from = valueOffset()
        return { Position = UDim2.new(0, from, 0, 0), Size = UDim2.new(0.6, -from * 0.6 - LAYOUT.LabelGap / 2, 1, 0) }
    end)
    local box, field = W.makeTextField(row, "Id", isId and string.match(stored, "%d+") or "", Enum.TextXAlignment.Left)
    W.layProps(field, function()
        local from = valueOffset()
        return {
            Position = UDim2.new(0.6, from * 0.4 + LAYOUT.LabelGap / 2, 0, 0),
            Size = UDim2.new(0.4, -from * 0.4 - LAYOUT.LabelGap / 2, 1, 0)
        }
    end)
    box.PlaceholderText = "or an id"
    onChanged(function(name)
        box.Text = ""
        if name == UNSET then
            binding.set(entry.kind == "sound" and "" or nil)
        else
            binding.set(name)
        end
    end)
    box.FocusLost:Connect(function()
        local digits = string.match(box.Text, "%d+")
        if digits then
            binding.set("rbxassetid://" .. digits)
        end
    end)
end

local BUILDERS = {
    color = colorRow,
    number = numberRow,
    choice = choiceRow,
    toggle = toggleRow,
    text = textRow,
    asset = textRow,
    assets = textRow,
    font = listedRow,
    sound = listedRow
}

function Rows.setting(body, entry, order, binding)
    local build = BUILDERS[entry.kind]
    if build then
        build(body, entry, order, binding)
    end
end

return Rows
