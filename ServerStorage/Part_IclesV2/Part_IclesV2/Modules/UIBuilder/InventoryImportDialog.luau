--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Builds the inventory's Export / Import JSON dialog; returns its refs for wiring.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local T = C.T

local DIALOG_W, DIALOG_H = 320, 280
local Z = 50 -- above everything else

local addCorner = W.addCorner

local InventoryImportDialog = {}

function InventoryImportDialog.build(sg)
    local refs = {}
    local _themed = W.getThemed()

    -- Blocks clicks behind the dialog and closes it.
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "InvImportBackdrop"
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.7
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.ZIndex = Z - 1
    backdrop.Visible = false
    backdrop.Parent = sg
    backdrop.BorderSizePixel = 0
    refs.InvImportBackdrop = backdrop

    local dialog = Instance.new("Frame")
    dialog.Name = "InvImportDialog"
    dialog.BackgroundColor3 = T.PanelBg
    dialog.BackgroundTransparency = 0
    dialog.Size = UDim2.new(0, DIALOG_W, 0, DIALOG_H)
    dialog.AnchorPoint = Vector2.new(0.5, 0.5)
    dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
    dialog.Visible = false
    dialog.ZIndex = Z
    dialog.ClipsDescendants = true
    dialog:SetAttribute("_noSnap", true)
    dialog.Parent = sg
    -- A modal stays opaque instead of taking the panels' see-through.
    dialog:SetAttribute("_opaquePanel", true)
    addCorner(dialog, "Big")
    W.addStroke(dialog)
    table.insert(_themed.panels, dialog)
    W.attachPanelBackground(dialog)
    local dp = Instance.new("UIPadding")
    dp.PaddingLeft = UDim.new(0, 10)
    dp.PaddingRight = UDim.new(0, 10)
    dp.PaddingTop = UDim.new(0, 6)
    dp.PaddingBottom = UDim.new(0, 8)
    dp.Parent = dialog
    refs.InvImportDialog = dialog

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 20)
    header.ZIndex = Z + 1
    header.Parent = dialog
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Text = "Export / Import Local Inventory"
    title.TextColor3 = T.Gold
    title.Font = T.Font
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, -20, 1, 0)
    title.Position = UDim2.new(0, 2, 0, 0)
    title.ZIndex = Z + 1
    title.Parent = header
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "X"
    closeBtn.TextColor3 = T.DarkGold
    closeBtn.Font = T.Font
    closeBtn.TextSize = 10
    closeBtn.Size = UDim2.new(0, 16, 0, 16)
    closeBtn.Position = UDim2.new(1, -16, 0, 0)
    closeBtn.ZIndex = Z + 1
    closeBtn.Parent = header
    refs.InvImportClose = closeBtn
    local dragH = Instance.new("TextButton")
    dragH.BackgroundTransparency = 1
    dragH.Text = ""
    dragH.Size = UDim2.new(1, -20, 1, 0)
    dragH.ZIndex = Z + 1
    dragH.Parent = header
    W.makeDraggable(dialog, dragH)

    local textWrap = Instance.new("ScrollingFrame")
    textWrap.Name = "TextWrap"
    textWrap.BackgroundColor3 = T.BlobBg
    textWrap.BackgroundTransparency = T.BlobAlpha
    textWrap.Size = UDim2.new(1, 0, 1, -76)
    textWrap.Position = UDim2.new(0, 0, 0, 24)
    textWrap.ScrollBarThickness = 3
    textWrap.ScrollBarImageColor3 = T.ScrollBar
    textWrap.CanvasSize = UDim2.new(0, 0, 0, 0)
    textWrap.AutomaticCanvasSize = Enum.AutomaticSize.Y
    textWrap.BorderSizePixel = 0
    textWrap.ZIndex = Z + 1
    textWrap.Parent = dialog
    addCorner(textWrap, UDim.new(0, 4))
    table.insert(_themed.blobs, textWrap)
    table.insert(_themed.scrollbars, textWrap)
    local textBox = Instance.new("TextBox")
    textBox.Name = "TextBox"
    textBox.BackgroundTransparency = 1
    textBox.Text = ""
    textBox.PlaceholderText = "Paste JSON here to import, or click Export..."
    textBox.PlaceholderColor3 = T.DarkGold
    textBox.TextColor3 = T.BrightGold
    textBox.Font = T.BodyFont
    textBox:SetAttribute("_noFontOverride", true)
    textBox.TextSize = 9
    textBox.TextWrapped = true
    textBox.TextXAlignment = Enum.TextXAlignment.Left
    textBox.TextYAlignment = Enum.TextYAlignment.Top
    textBox.ClearTextOnFocus = false
    textBox.MultiLine = true
    textBox.Size = UDim2.new(1, -8, 0, 0)
    textBox.AutomaticSize = Enum.AutomaticSize.Y
    textBox.Position = UDim2.new(0, 4, 0, 4)
    textBox.ZIndex = Z + 1
    textBox.Parent = textWrap
    refs.InvImportTextBox = textBox

    local exportBtn = Instance.new("TextButton")
    exportBtn.Name = "Export"
    exportBtn.BackgroundColor3 = T.BlobBg
    exportBtn.BackgroundTransparency = T.BlobAlpha
    exportBtn.Text = "Export"
    exportBtn.TextColor3 = T.Gold
    exportBtn.Font = T.Font
    exportBtn.TextSize = 10
    exportBtn.Size = UDim2.new(0.48, 0, 0, 22)
    exportBtn.Position = UDim2.new(0, 0, 1, -44)
    exportBtn.BorderSizePixel = 0
    exportBtn.ZIndex = Z + 1
    exportBtn.Parent = dialog
    addCorner(exportBtn, UDim.new(0, 4))
    W.addStroke(exportBtn)
    table.insert(_themed.blobs, exportBtn)
    refs.InvExportBtn = exportBtn

    local importBtn = Instance.new("TextButton")
    importBtn.Name = "Import"
    W.paint(importBtn, "BackgroundColor3", "Green")
    importBtn.Text = "Import"
    importBtn.TextColor3 = Color3.new(1, 1, 1)
    importBtn.Font = T.Font
    importBtn.TextSize = 10
    -- White on a coloured fill is not a theme text colour: ThemeApply's colour walk skips
    -- it.
    importBtn:SetAttribute("_noColorRemap", true)
    importBtn.Size = UDim2.new(0.48, 0, 0, 22)
    importBtn.Position = UDim2.new(0.52, 0, 1, -44)
    importBtn.BorderSizePixel = 0
    importBtn.ZIndex = Z + 1
    importBtn.Parent = dialog
    addCorner(importBtn, UDim.new(0, 4))
    W.addStroke(importBtn)
    refs.InvImportBtn = importBtn

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.BackgroundTransparency = 1
    status.Text = ""
    status.TextColor3 = T.MutedGold
    status.Font = T.Font
    status.TextSize = 9
    status.Size = UDim2.new(1, 0, 0, 16)
    status.Position = UDim2.new(0, 0, 1, -18)
    status.TextXAlignment = Enum.TextXAlignment.Center
    status.ZIndex = Z + 1
    status.Parent = dialog
    refs.InvImportStatus = status

    return refs
end

return InventoryImportDialog
