--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Panels  -  the Tools menu, Hue, Emit Code and the issues banner laid out for the theme modes
    other than Classic. Each returns the refs its Classic counterpart in ToolPanels returns.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local ToolPanels = require(script.Parent.Parent.ToolPanels)
local CodeScroll = require(script.Parent.Parent.CodeScroll)
local PanelSizes = require(script.Parent.Parent.PanelSizes)
local TypeScale = require(script.Parent.Parent.TypeScale)
local LAYOUT = C.LAYOUT

-- Between the three value fields of the Hue panel.
local READOUT_GAP = 4

local Panels = {}

-- Tools menu entries in order: the ref name wiring looks up, and the button text.
local TOOL_BUTTONS = {
    { ref = "ReSizeTime", text = "Re: Size/Time" },
    { ref = "Hue", text = "Hue" },
    { ref = "PropertyTools", text = "PropertyTools" },
    { ref = "Randomize", text = "Randomize" },
    { ref = "Scan", text = "Scan All" },
    { ref = "Insert", text = "Insert Module" },
    { ref = "EmitCode", text = "Emit Code" },
    { ref = "ForgeConvert", text = "Convert from Forge" }
}

function Panels.buildQMenu(sg)
    local rowCount = #TOOL_BUTTONS + 1
    local function height()
        return LAYOUT.TitleBar + LAYOUT.PanelPad * 2 + rowCount * LAYOUT.Row + (rowCount - 1) * LAYOUT.RowGap
    end

    local panel, bar = W.makeTitledPanel(sg, "QMenu", "Tools")
    -- Bottom-right, left of the Settings panel so both can be open at their default
    -- places.
    panel.AnchorPoint = Vector2.new(1, 1)
    W.layProps(panel, function()
        local sizes = PanelSizes.get()
        return {
            Position = UDim2.new(1, -(sizes.Settings + 32), 1, -(PanelSizes.bottomBarTop() + 6)),
            Size = UDim2.new(0, sizes.Tools, 0, height())
        }
    end)

    -- The panel is as tall as its list, so the list needs no scrolling.
    local list = Instance.new("Frame")
    list.Name = "Content"
    list.BackgroundTransparency = 1
    W.layProps(list, function()
        return { Position = UDim2.new(0, 0, 0, LAYOUT.TitleBar), Size = UDim2.new(1, 0, 1, -LAYOUT.TitleBar) }
    end)
    list.Parent = panel
    W.addListLayout(list, "RowGap")

    local refs = {}
    for index, entry in ipairs(TOOL_BUTTONS) do
        refs[entry.ref] = W.makeActionButton(list, "Q_" .. entry.ref, entry.text, index)
    end
    -- init.server.lua shows the optimization indicator while this switch's IsOn attribute
    -- is true.
    refs.OptToggle = W.makeSwitchRow(list, "Q_Opt", "Opt. Indicator", rowCount)

    W.addCollapseButton(bar.header, { list }, {
        panel = panel,
        expandedSize = panel.Size,
        collapsedSize = function()
            return UDim2.new(0, PanelSizes.get().Tools, 0, LAYOUT.TitleBar)
        end,
        arrowPos = function()
            return UDim2.new(1, -LAYOUT.IconSlot, 0, 0)
        end
    })

    refs.QMenu = panel
    refs.QMenuClose = bar.close
    return refs
end

function Panels.buildHueChanger(sg)
    local panel, chrome = W.makeToolShell(sg, "HueChanger", PanelSizes.of("Hue"), PanelSizes.of("HueHeight"))
    chrome.title.Text = "Hue"
    panel:SetAttribute("TrayTitle", "Hue")
    local body = chrome.body
    local refs = {}

    -- Under the tracks: one line of letters, the values (degrees, percent, percent), then
    -- Apply / Reset. Functions: they follow the layout (Relayout).
    local function letterHeight()
        return LAYOUT.Text + 4
    end
    local function readoutHeight()
        return LAYOUT.Row - 4
    end
    local function buttonBlock()
        return LAYOUT.Row + LAYOUT.RowGap
    end
    local function readoutBlock()
        return buttonBlock() + readoutHeight() + LAYOUT.RowGap
    end

    -- A value field: what its slider is set to, and a place to type an exact value.
    local function makeReadout(index, xScale)
        local field = W.makeBlob("Value" .. index, body, UDim2.new(1 / 3, -READOUT_GAP, 0, readoutHeight()))
        field.AnchorPoint = Vector2.new(0.5, 1)
        W.layProps(field, function()
            return {
                Size = UDim2.new(1 / 3, -READOUT_GAP, 0, readoutHeight()),
                Position = UDim2.new(xScale, 0, 1, -buttonBlock())
            }
        end)

        local box = Instance.new("TextBox")
        box.Name = "Box"
        box.BackgroundTransparency = 1
        box.BorderSizePixel = 0
        box.Text = "0"
        box.ClearTextOnFocus = false
        box.Size = UDim2.new(1, 0, 1, 0)
        TypeScale.style(box, "Caption")
        W.paint(box, "TextColor3", "TextPrimary")
        box.Parent = field
        W.wireFieldStates(field, box)
        return box
    end
    ToolPanels.buildHueSliders(body, refs, function()
        return letterHeight() + readoutBlock() + LAYOUT.RowGap
    end, 0, makeReadout)

    for index, letter in ipairs({ "H", "S", "V" }) do
        local label = Instance.new("TextLabel")
        label.Name = letter
        label.BackgroundTransparency = 1
        label.Text = letter
        label.AnchorPoint = Vector2.new(0.5, 1)
        W.layProps(label, function()
            return {
                Size = UDim2.new(0.3, 0, 0, letterHeight()),
                Position = UDim2.new((index * 2 - 1) / 6, 0, 1, -readoutBlock())
            }
        end)
        TypeScale.style(label, "Caption")
        W.paint(label, "TextColor3", "TextLabel")
        label.Parent = body
    end

    local buttons, buttonRow = W.makeButtonRow(body, "Buttons", {
        { name = "Ap", text = "Apply" },
        { name = "Rs", text = "Reset", role = "TextSecondary" }
    }, 0)
    buttonRow.AnchorPoint = Vector2.new(0, 1)
    buttonRow.Position = UDim2.new(0, 0, 1, 0)

    refs.HueApply = buttons[1]
    refs.HueReset = buttons[2]
    refs.HuePanel = panel
    return refs
end

function Panels.buildEmitCode(sg)
    local panel, chrome = W.makeToolShell(sg, "Emit Code", PanelSizes.of("EmitCode"), PanelSizes.of("EmitCodeHeight"))
    local body = chrome.body
    local refs = {}

    local codeWrap = Instance.new("Frame")
    codeWrap.Name = "CodeWrap"
    codeWrap.BorderSizePixel = 0
    W.lay(codeWrap, "Size", function()
        return UDim2.new(1, 0, 1, -(LAYOUT.Row + LAYOUT.RowGap))
    end)
    codeWrap.ClipsDescendants = true
    W.paint(codeWrap, "BackgroundColor3", "Sunken")
    codeWrap.Parent = body
    W.addCorner(codeWrap)
    W.addStroke(codeWrap)

    local codeBox = Instance.new("TextBox")
    codeBox.Name = "CodeBox"
    codeBox.BackgroundTransparency = 1
    codeBox.BorderSizePixel = 0
    codeBox.Text = "-- Select Part-Icle items to generate emit code"
    codeBox.TextXAlignment = Enum.TextXAlignment.Left
    codeBox.TextYAlignment = Enum.TextYAlignment.Top
    codeBox.TextWrapped = true
    codeBox.MultiLine = true
    codeBox.ClearTextOnFocus = false
    codeBox.TextEditable = false
    -- Code stays monospaced whatever the theme font is; TypeScale keeps it at the theme's
    -- text size.
    codeBox.Font = Enum.Font.Code
    codeBox.TextSize = 10
    codeBox:SetAttribute("_noFontOverride", true)
    codeBox:SetAttribute("_baseTextSize", 10)
    codeBox:SetAttribute("_typeRole", "LegacyMono")
    W.paint(codeBox, "TextColor3", "TextPrimary")
    -- A snippet longer than the panel scrolls.
    CodeScroll.hold(codeWrap, codeBox, "FieldPad", 4)
    refs.EmitCodeBox = codeBox

    local buttons, buttonRow = W.makeButtonRow(body, "Buttons", {
        { name = "Cp", text = "Select All" },
        { name = "Rn", text = "Run", role = "Success" }
    }, 0)
    buttonRow.AnchorPoint = Vector2.new(0, 1)
    buttonRow.Position = UDim2.new(0, 0, 1, 0)

    refs.EmitCodeCopy = buttons[1]
    refs.EmitCodeRun = buttons[2]
    refs.EmitCodePanel = panel
    return refs
end

-- One wrapping line of banner text.
local function makeBannerLine(banner, name, text, typeRole, colorRole, order)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextWrapped = true
    label.Size = UDim2.new(1, 0, 0, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.LayoutOrder = order
    TypeScale.style(label, typeRole)
    W.paint(label, "TextColor3", colorRole)
    label.Parent = banner
    return label
end

function Panels.buildFixBanner(sg)
    local banner = W.makePanel(sg, "FixBanner", PanelSizes.of("Banner"))
    W.lay(banner, "Position", function()
        return UDim2.new(1, -(PanelSizes.get().Banner + 12), 0.5, -40)
    end)
    banner.Visible = false
    local refs = {}

    -- ClipShiftFix writes both texts.
    refs.FixTitleLabel = makeBannerLine(banner, "Title", "Issues Found", "Group", "TextHeading", 0)
    refs.FixCountLabel = makeBannerLine(banner, "Count", "0 items", "Label", "TextLabel", 1)

    refs.FixButton = W.makeActionButton(banner, "FixBtn", "Fix", 2, "Success")
    refs.MigrateButton = W.makeActionButton(banner, "MigrateBtn", "Upgrade Format", 3, "Accent")
    refs.MigrateButton.Visible = false
    refs.FixDismiss = W.makeActionButton(banner, "Dismiss", "Dismiss", 4, "TextSecondary")
    refs.FixDismiss.Activated:Connect(function()
        banner.Visible = false
    end)

    refs.FixBanner = banner
    return refs
end

return Panels
