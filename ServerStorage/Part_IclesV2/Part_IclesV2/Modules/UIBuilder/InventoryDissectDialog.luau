--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Builds the Dissect Spritesheet dialog; returns its refs for wiring.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local T = C.T

local DIALOG_W, DIALOG_H = 300, 240
local Z = 52

local addCorner = W.addCorner

local InventoryDissectDialog = {}

function InventoryDissectDialog.build(sg)
    local refs = {}
    local _themed = W.getThemed()

    local backdrop = Instance.new("TextButton")
    backdrop.Name = "DissectBackdrop"
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.7
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.ZIndex = Z - 1
    backdrop.Visible = false
    backdrop.Parent = sg
    backdrop.BorderSizePixel = 0
    refs.DissectBackdrop = backdrop

    local dialog = Instance.new("Frame")
    dialog.Name = "DissectDialog"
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
    refs.DissectDialog = dialog

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Text = "Dissect Spritesheets"
    title.TextColor3 = T.Gold
    title.Font = T.Font
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, -20, 0, 18)
    title.ZIndex = Z + 1
    title.Parent = dialog
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "X"
    closeBtn.TextColor3 = T.DarkGold
    closeBtn.Font = T.Font
    closeBtn.TextSize = 11
    closeBtn.Size = UDim2.new(0, 16, 0, 18)
    closeBtn.Position = UDim2.new(1, -16, 0, 0)
    closeBtn.ZIndex = Z + 2
    closeBtn.Parent = dialog
    refs.DissectClose = closeBtn
    local dragH = Instance.new("TextButton")
    dragH.BackgroundTransparency = 1
    dragH.Text = ""
    dragH.Size = UDim2.new(1, -20, 0, 18)
    dragH.ZIndex = Z + 1
    dragH.Parent = dialog
    W.makeDraggable(dialog, dragH)

    local gridRow = Instance.new("Frame")
    gridRow.BackgroundTransparency = 1
    gridRow.Size = UDim2.new(1, 0, 0, 22)
    gridRow.Position = UDim2.new(0, 0, 0, 22)
    gridRow.ZIndex = Z + 1
    gridRow.Parent = dialog

    local colsLbl = Instance.new("TextLabel")
    colsLbl.BackgroundTransparency = 1
    colsLbl.Text = "Cols:"
    colsLbl.TextColor3 = T.MutedGold
    colsLbl.Font = T.Font
    colsLbl.TextSize = 10
    colsLbl.Size = UDim2.new(0, 28, 1, 0)
    colsLbl.ZIndex = Z + 1
    colsLbl.Parent = gridRow
    local colsBox = Instance.new("TextBox")
    colsBox.Name = "ColsBox"
    colsBox.BackgroundColor3 = T.BlobBg
    colsBox.BackgroundTransparency = T.BlobAlpha
    colsBox.TextColor3 = T.BrightGold
    colsBox.Font = T.Font
    colsBox.TextSize = 11
    colsBox.Text = "4"
    colsBox.ClearTextOnFocus = true
    colsBox.Size = UDim2.new(0, 36, 1, 0)
    colsBox.Position = UDim2.new(0, 30, 0, 0)
    colsBox.BorderSizePixel = 0
    colsBox.ZIndex = Z + 1
    colsBox.Parent = gridRow
    addCorner(colsBox, UDim.new(0, 4))
    table.insert(_themed.blobs, colsBox)

    local rowsLbl = Instance.new("TextLabel")
    rowsLbl.BackgroundTransparency = 1
    rowsLbl.Text = "Rows:"
    rowsLbl.TextColor3 = T.MutedGold
    rowsLbl.Font = T.Font
    rowsLbl.TextSize = 10
    rowsLbl.Size = UDim2.new(0, 32, 1, 0)
    rowsLbl.Position = UDim2.new(0, 76, 0, 0)
    rowsLbl.ZIndex = Z + 1
    rowsLbl.Parent = gridRow
    local rowsBox = Instance.new("TextBox")
    rowsBox.Name = "RowsBox"
    rowsBox.BackgroundColor3 = T.BlobBg
    rowsBox.BackgroundTransparency = T.BlobAlpha
    rowsBox.TextColor3 = T.BrightGold
    rowsBox.Font = T.Font
    rowsBox.TextSize = 11
    rowsBox.Text = "4"
    rowsBox.ClearTextOnFocus = true
    rowsBox.Size = UDim2.new(0, 36, 1, 0)
    rowsBox.Position = UDim2.new(0, 110, 0, 0)
    rowsBox.BorderSizePixel = 0
    rowsBox.ZIndex = Z + 1
    rowsBox.Parent = gridRow
    addCorner(rowsBox, UDim.new(0, 4))
    table.insert(_themed.blobs, rowsBox)
    refs.DissectCols = colsBox
    refs.DissectRows = rowsBox

    local idsLbl = Instance.new("TextLabel")
    idsLbl.BackgroundTransparency = 1
    idsLbl.Text = "Asset IDs (one per line, or comma-separated):"
    idsLbl.TextColor3 = T.MutedGold
    idsLbl.Font = T.Font
    idsLbl.TextSize = 9
    idsLbl.TextXAlignment = Enum.TextXAlignment.Left
    idsLbl.Size = UDim2.new(1, -70, 0, 12)
    idsLbl.Position = UDim2.new(0, 0, 0, 48)
    idsLbl.ZIndex = Z + 1
    idsLbl.Parent = dialog
    local fromSelBtn = Instance.new("TextButton")
    fromSelBtn.Name = "FromSelection"
    fromSelBtn.BackgroundColor3 = T.BlobBg
    fromSelBtn.BackgroundTransparency = T.BlobAlpha
    fromSelBtn.Text = "From Selection"
    fromSelBtn.TextColor3 = T.MutedGold
    fromSelBtn.Font = T.Font
    fromSelBtn.TextSize = 8
    fromSelBtn.Size = UDim2.new(0, 68, 0, 14)
    fromSelBtn.Position = UDim2.new(1, -68, 0, 47)
    fromSelBtn.BorderSizePixel = 0
    fromSelBtn.ZIndex = Z + 1
    fromSelBtn.Parent = dialog
    addCorner(fromSelBtn, UDim.new(0, 3))
    table.insert(_themed.blobs, fromSelBtn)
    refs.DissectFromSelection = fromSelBtn

    local idWrap = Instance.new("ScrollingFrame")
    idWrap.Name = "IDWrap"
    idWrap.BackgroundColor3 = T.BlobBg
    idWrap.BackgroundTransparency = T.BlobAlpha
    idWrap.Size = UDim2.new(1, 0, 0, 100)
    idWrap.Position = UDim2.new(0, 0, 0, 62)
    idWrap.ScrollBarThickness = 2
    idWrap.ScrollBarImageColor3 = T.ScrollBar
    idWrap.BorderSizePixel = 0
    idWrap.AutomaticCanvasSize = Enum.AutomaticSize.Y
    idWrap.CanvasSize = UDim2.new(0, 0, 0, 0)
    idWrap.ZIndex = Z + 1
    idWrap.Parent = dialog
    addCorner(idWrap, UDim.new(0, 4))
    table.insert(_themed.blobs, idWrap)
    table.insert(_themed.scrollbars, idWrap)
    local idBox = Instance.new("TextBox")
    idBox.Name = "IDBox"
    idBox.BackgroundTransparency = 1
    idBox.Text = ""
    idBox.PlaceholderText = "123456789\n987654321"
    idBox.TextColor3 = T.BrightGold
    idBox.PlaceholderColor3 = T.DarkGold
    idBox.Font = Enum.Font.Code
    idBox.TextSize = 10
    idBox.TextXAlignment = Enum.TextXAlignment.Left
    idBox.TextYAlignment = Enum.TextYAlignment.Top
    idBox.MultiLine = true
    idBox.TextWrapped = true
    idBox.ClearTextOnFocus = false
    idBox.Size = UDim2.new(1, -8, 1, 0)
    idBox.Position = UDim2.new(0, 4, 0, 2)
    idBox.BorderSizePixel = 0
    idBox.ZIndex = Z + 2
    idBox.Parent = idWrap
    -- Monospace keeps ID columns aligned: _noFontOverride keeps the theme font off it.
    idBox:SetAttribute("_noFontOverride", true)
    refs.DissectIDBox = idBox

    local footerY = DIALOG_H - 40
    local uploadDissect = Instance.new("TextButton")
    uploadDissect.Name = "UploadDissect"
    uploadDissect.BackgroundColor3 = T.BlobBg
    uploadDissect.BackgroundTransparency = T.BlobAlpha
    uploadDissect.Text = "Upload & Dissect"
    uploadDissect.TextColor3 = T.MutedGold
    uploadDissect.Font = T.Font
    uploadDissect.TextSize = 9
    uploadDissect.Size = UDim2.new(0.42, -2, 0, 24)
    uploadDissect.Position = UDim2.new(0, 0, 0, footerY)
    uploadDissect.BorderSizePixel = 0
    uploadDissect.ZIndex = Z + 1
    uploadDissect.Parent = dialog
    addCorner(uploadDissect, UDim.new(0, 4))
    W.addStroke(uploadDissect)
    table.insert(_themed.blobs, uploadDissect)
    refs.DissectUploadBtn = uploadDissect

    local dissectBtn = Instance.new("TextButton")
    dissectBtn.Name = "DissectBtn"
    dissectBtn.BackgroundColor3 = T.BlobBg
    dissectBtn.BackgroundTransparency = T.BlobAlpha
    dissectBtn.Text = "Dissect"
    dissectBtn.TextColor3 = T.Green
    dissectBtn.Font = T.Font
    dissectBtn.TextSize = 10
    dissectBtn.Size = UDim2.new(0.58, -2, 0, 24)
    dissectBtn.Position = UDim2.new(0.42, 2, 0, footerY)
    dissectBtn.BorderSizePixel = 0
    dissectBtn.ZIndex = Z + 1
    dissectBtn.Parent = dialog
    addCorner(dissectBtn, UDim.new(0, 4))
    W.addStroke(dissectBtn)
    table.insert(_themed.blobs, dissectBtn)
    refs.DissectBtn = dissectBtn

    return refs
end

return InventoryDissectDialog
