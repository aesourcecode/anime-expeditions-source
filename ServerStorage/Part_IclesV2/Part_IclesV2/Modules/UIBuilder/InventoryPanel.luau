--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Builds the Classic mode's Inventory panel: sidebar, tabs, thumbnail grid, detail popup, loading /
    error states, tooltip, result count; returns refs for wiring. InventoryLayout builds the other
    modes' panel and takes buildDetail / buildDialogs from here.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local MiniSlider = require(script.Parent.MiniSlider)
local T = C.T

local SCALE_SLIDER_W = 96

local PANEL_W, PANEL_H = 600, 380
local SIDEBAR_W = 110
local TAB_H = 24
local SEARCH_H = 26

local addCorner = W.addCorner

local InventoryPanel = {}

-- Details panel: a separate panel beside the inventory, placed by InventoryWiring.
local function buildDetail(sg, refs, _themed)
    local DETAIL_PANEL_W = 200
    local detail = Instance.new("Frame")
    detail.Name = "InvDetailPanel"
    detail.BackgroundColor3 = T.PanelBg
    detail.BackgroundTransparency = 0
    detail.Size = UDim2.new(0, DETAIL_PANEL_W, 0, PANEL_H)
    detail.Visible = false
    detail.ClipsDescendants = true
    detail.Parent = sg
    addCorner(detail, "Big")
    W.addStroke(detail)
    table.insert(_themed.panels, detail)
    local dp = Instance.new("UIPadding")
    dp.PaddingLeft = UDim.new(0, 8)
    dp.PaddingRight = UDim.new(0, 8)
    dp.PaddingTop = UDim.new(0, 4)
    dp.PaddingBottom = UDim.new(0, 8)
    dp.Parent = detail
    local detailScale = Instance.new("UIScale")
    detailScale.Name = "PanelScale"
    detailScale.Parent = detail
    refs.InvDetailScale = detailScale
    refs.InvDetail = detail

    local dHeader = Instance.new("Frame")
    dHeader.Name = "Header"
    dHeader.BackgroundTransparency = 1
    dHeader.Size = UDim2.new(1, 0, 0, 20)
    dHeader.Parent = detail
    local dTitle = Instance.new("TextLabel")
    dTitle.BackgroundTransparency = 1
    dTitle.Text = "Details"
    dTitle.TextColor3 = T.Gold
    dTitle.Font = T.Font
    dTitle.TextSize = 11
    dTitle.TextXAlignment = Enum.TextXAlignment.Left
    dTitle.Size = UDim2.new(0, 44, 1, 0)
    dTitle.Position = UDim2.new(0, 2, 0, 0)
    dTitle.Parent = dHeader
    local favBtn = Instance.new("TextButton")
    favBtn.Name = "Favourite"
    favBtn.BackgroundColor3 = T.BlobBg
    favBtn.BackgroundTransparency = T.BlobAlpha
    favBtn.Text = "Favourite"
    favBtn.TextColor3 = T.MutedGold
    favBtn.Font = T.Font
    favBtn.TextSize = 10
    favBtn.Size = UDim2.new(0, 64, 0, 16)
    favBtn.Position = UDim2.new(0, 48, 0, 2)
    favBtn.BorderSizePixel = 0
    favBtn.Parent = dHeader
    addCorner(favBtn, UDim.new(0, 4))
    W.addStroke(favBtn)
    table.insert(_themed.blobs, favBtn)
    refs.InvFavBtn = favBtn
    local detailClose = Instance.new("TextButton")
    detailClose.Name = "DetailClose"
    detailClose.BackgroundTransparency = 1
    detailClose.Text = "X"
    detailClose.TextColor3 = T.DarkGold
    detailClose.Font = T.Font
    detailClose.TextSize = 10
    detailClose.Size = UDim2.new(0, 16, 0, 16)
    detailClose.Position = UDim2.new(1, -16, 0, 0)
    detailClose.Parent = dHeader
    refs.InvDetailClose = detailClose

    local dContent = Instance.new("ScrollingFrame")
    dContent.Name = "Content"
    dContent.BackgroundTransparency = 1
    dContent.BorderSizePixel = 0
    dContent.Position = UDim2.new(0, 0, 0, 24)
    dContent.Size = UDim2.new(1, 0, 1, -74)
    dContent.ScrollBarThickness = 4
    dContent.ScrollingDirection = Enum.ScrollingDirection.Y
    dContent.CanvasSize = UDim2.new(0, 0, 0, 0)
    dContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
    dContent.ScrollBarImageColor3 = T.DarkGold
    dContent.Parent = detail

    local prevSize = DETAIL_PANEL_W - 24
    local prevImg = Instance.new("ImageLabel")
    prevImg.Name = "Preview"
    prevImg.BackgroundTransparency = 1
    prevImg.Size = UDim2.new(0, prevSize, 0, prevSize)
    prevImg.AnchorPoint = Vector2.new(0.5, 0)
    prevImg.Position = UDim2.new(0.5, 0, 0, 0)
    prevImg.BorderSizePixel = 0
    prevImg.ScaleType = Enum.ScaleType.Fit
    prevImg.Parent = dContent
    addCorner(prevImg, UDim.new(0, 4))
    refs.InvDetailPreview = prevImg
    local avpf = Instance.new("ViewportFrame")
    avpf.Name = "AssetViewport"
    avpf.BackgroundColor3 = T.PanelBg
    avpf.Size = UDim2.new(0, prevSize, 0, prevSize)
    avpf.BorderSizePixel = 0
    avpf.AnchorPoint = Vector2.new(0.5, 0)
    avpf.Position = UDim2.new(0.5, 0, 0, 0)
    avpf.Ambient = Color3.new(0.5, 0.5, 0.5)
    avpf.LightColor = Color3.new(1, 1, 1)
    avpf.LightDirection = Vector3.new(-1, -1, -1)
    avpf.Visible = false
    avpf.Parent = dContent
    addCorner(avpf, UDim.new(0, 4))
    table.insert(_themed.panels, avpf)
    refs.InvAssetViewport = avpf

    local infoY = prevSize + 6
    local function makeInfoRow(name, labelText, y)
        local lbl = Instance.new("TextLabel")
        lbl.Name = name .. "Label"
        lbl.BackgroundTransparency = 1
        lbl.Text = labelText
        lbl.TextColor3 = T.MutedGold
        lbl.Font = T.Font
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Size = UDim2.new(1, 0, 0, 11)
        lbl.Position = UDim2.new(0, 0, 0, y)
        lbl.Parent = dContent
        local val = Instance.new("TextLabel")
        val.Name = name
        val.BackgroundTransparency = 1
        val.Text = ""
        val.TextColor3 = T.BrightGold
        val.Font = T.Font
        val.TextSize = 10
        val.TextXAlignment = Enum.TextXAlignment.Left
        val.TextWrapped = true
        -- Grows so a long name wraps onto a second line.
        val.Size = UDim2.new(1, 0, 0, 13)
        val.AutomaticSize = Enum.AutomaticSize.Y
        val.Position = UDim2.new(0, 0, 0, y + 11)
        val.Parent = dContent
        return val, lbl
    end
    -- Name: editable for local entries, read-only for remote ones.
    local nameLbl = Instance.new("TextLabel")
    nameLbl.Name = "NameLabel"
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = "Name"
    nameLbl.TextColor3 = T.MutedGold
    nameLbl.Font = T.Font
    nameLbl.TextSize = 9
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Size = UDim2.new(1, 0, 0, 11)
    nameLbl.Position = UDim2.new(0, 0, 0, infoY)
    nameLbl.Parent = dContent
    local nameEditIcon = Instance.new("TextLabel")
    nameEditIcon.Name = "EditIcon"
    nameEditIcon.BackgroundTransparency = 1
    nameEditIcon.Text = "\u{270F}"
    nameEditIcon.TextColor3 = T.DarkGold
    nameEditIcon.Font = T.Font
    nameEditIcon.TextSize = 9
    nameEditIcon.Size = UDim2.new(0, 12, 0, 11)
    nameEditIcon.Position = UDim2.new(0, 30, 0, infoY)
    nameEditIcon.Visible = false
    nameEditIcon.Parent = dContent
    refs.InvDetailEditIcon = nameEditIcon
    local nameVal = Instance.new("TextBox")
    nameVal.Name = "Name"
    nameVal.BackgroundTransparency = 1
    nameVal.Text = ""
    nameVal.TextColor3 = T.BrightGold
    nameVal.Font = T.Font
    nameVal.TextSize = 10
    nameVal.TextXAlignment = Enum.TextXAlignment.Left
    nameVal.TextWrapped = true
    nameVal.TextEditable = false
    nameVal.ClearTextOnFocus = false
    nameVal.Size = UDim2.new(1, 0, 0, 13)
    nameVal.Position = UDim2.new(0, 0, 0, infoY + 11)
    nameVal.BorderSizePixel = 0
    nameVal.Parent = dContent
    refs.InvDetailName = nameVal
    -- ID: a TextBox so the user can select and copy it.
    local idLbl = Instance.new("TextLabel")
    idLbl.Name = "IDLabel"
    idLbl.BackgroundTransparency = 1
    idLbl.Text = "ID"
    idLbl.TextColor3 = T.MutedGold
    idLbl.Font = T.Font
    idLbl.TextSize = 9
    idLbl.TextXAlignment = Enum.TextXAlignment.Left
    idLbl.Size = UDim2.new(1, 0, 0, 11)
    idLbl.Position = UDim2.new(0, 0, 0, infoY + 26)
    idLbl.Parent = dContent
    local idVal = Instance.new("TextBox")
    idVal.Name = "ID"
    idVal.BackgroundTransparency = 1
    idVal.Text = ""
    idVal.TextColor3 = T.BrightGold
    idVal.Font = T.Font
    idVal.TextSize = 10
    idVal.TextXAlignment = Enum.TextXAlignment.Left
    idVal.TextEditable = false
    idVal.ClearTextOnFocus = false
    idVal.Size = UDim2.new(1, -42, 0, 13)
    idVal.Position = UDim2.new(0, 0, 0, infoY + 37)
    idVal.Parent = dContent
    refs.InvDetailID = idVal
    refs.InvDetailIDLabel = idLbl
    local kwVal, kwLbl = makeInfoRow("Keywords", "Keywords", infoY + 56)
    refs.InvDetailKeywords = kwVal
    refs.InvDetailKeywordsLabel = kwLbl
    refs.InvDetailInfo = makeInfoRow("Info", "Info", infoY + 82)

    -- Grid: editable, shown for textures only.
    local gridLbl = Instance.new("TextLabel")
    gridLbl.Name = "GridLabel"
    gridLbl.BackgroundTransparency = 1
    gridLbl.Text = "Grid"
    gridLbl.TextColor3 = T.MutedGold
    gridLbl.Font = T.Font
    gridLbl.TextSize = 9
    gridLbl.TextXAlignment = Enum.TextXAlignment.Left
    gridLbl.Size = UDim2.new(1, 0, 0, 11)
    gridLbl.Position = UDim2.new(0, 0, 0, infoY + 108)
    gridLbl.Parent = dContent
    local gridVal = Instance.new("TextBox")
    gridVal.Name = "Grid"
    gridVal.BackgroundTransparency = 1
    gridVal.Text = ""
    gridVal.TextColor3 = T.BrightGold
    gridVal.Font = T.Font
    gridVal.TextSize = 10
    gridVal.TextXAlignment = Enum.TextXAlignment.Left
    gridVal.PlaceholderText = "e.g. 8 or 3x2"
    gridVal.PlaceholderColor3 = T.DarkGold
    gridVal.TextEditable = false
    gridVal.ClearTextOnFocus = false
    gridVal.Size = UDim2.new(1, 0, 0, 13)
    gridVal.Position = UDim2.new(0, 0, 0, infoY + 119)
    gridVal.BorderSizePixel = 0
    gridVal.Parent = dContent
    refs.InvDetailGrid = gridVal
    refs.InvDetailGridLabel = gridLbl

    local copyIdBtn = Instance.new("TextButton")
    copyIdBtn.Name = "CopyID"
    copyIdBtn.BackgroundColor3 = T.BlobBg
    copyIdBtn.BackgroundTransparency = T.BlobAlpha
    copyIdBtn.Text = "Copy"
    copyIdBtn.TextColor3 = T.MutedGold
    copyIdBtn.Font = T.Font
    copyIdBtn.TextSize = 9
    copyIdBtn.Size = UDim2.new(0, 36, 0, 13)
    copyIdBtn.Position = UDim2.new(1, -40, 0, infoY + 37)
    copyIdBtn.BorderSizePixel = 0
    copyIdBtn.Parent = dContent
    addCorner(copyIdBtn, UDim.new(0, 3))
    W.addStroke(copyIdBtn)
    table.insert(_themed.blobs, copyIdBtn)
    refs.InvCopyIdBtn = copyIdBtn

    -- Trust Asset clears ImportedUntrusted on every event of every selected transformed
    -- item; shown for Asset entries only (other entries have no events).
    local trustBtn = Instance.new("TextButton")
    trustBtn.Name = "TrustAsset"
    trustBtn.BackgroundColor3 = T.BlobBg
    trustBtn.BackgroundTransparency = T.BlobAlpha
    trustBtn.Text = "Trust Asset"
    trustBtn.TextColor3 = T.Gold
    trustBtn.Font = T.Font
    trustBtn.TextSize = 10
    trustBtn.Size = UDim2.new(1, 0, 0, 22)
    trustBtn.Position = UDim2.new(0, 0, 1, -76)
    trustBtn.BorderSizePixel = 0
    trustBtn.Visible = false
    trustBtn.Parent = detail
    addCorner(trustBtn, UDim.new(0, 4))
    W.addStroke(trustBtn)
    table.insert(_themed.blobs, trustBtn)
    refs.InvTrustBtn = trustBtn

    -- Delete: for local entries, hidden until the wiring shows it.
    local deleteBtn = Instance.new("TextButton")
    deleteBtn.Name = "Delete"
    deleteBtn.BackgroundColor3 = T.BlobBg
    deleteBtn.BackgroundTransparency = T.BlobAlpha
    deleteBtn.Text = "Delete"
    deleteBtn.TextColor3 = T.Red
    deleteBtn.Font = T.Font
    deleteBtn.TextSize = 10
    deleteBtn.Size = UDim2.new(1, 0, 0, 22)
    deleteBtn.Position = UDim2.new(0, 0, 1, -50)
    deleteBtn.BorderSizePixel = 0
    deleteBtn.Visible = false
    deleteBtn.Parent = detail
    addCorner(deleteBtn, UDim.new(0, 4))
    W.addStroke(deleteBtn)
    table.insert(_themed.blobs, deleteBtn)
    refs.InvDeleteBtn = deleteBtn

    local insertBtn = Instance.new("TextButton")
    insertBtn.Name = "Insert"
    W.paint(insertBtn, "BackgroundColor3", "Green")
    insertBtn.Text = "Insert"
    insertBtn.TextColor3 = Color3.new(1, 1, 1)
    insertBtn.Font = T.Font
    insertBtn.TextSize = 11
    -- White on a coloured fill is not a theme text colour: ThemeApply's colour walk skips
    -- it.
    insertBtn:SetAttribute("_noColorRemap", true)
    insertBtn.Size = UDim2.new(1, 0, 0, 22)
    insertBtn.Position = UDim2.new(0, 0, 1, -24)
    insertBtn.BorderSizePixel = 0
    insertBtn.Parent = detail
    addCorner(insertBtn, UDim.new(0, 4))
    W.addStroke(insertBtn)
    refs.InvInsertBtn = insertBtn
end

-- Add texture, Export / Import, Dissect and flipbook-name dialogs.
local function buildDialogs(sg, panel, refs, _themed)
    local addDialog = Instance.new("Frame")
    addDialog.Name = "AddTextureDialog"
    addDialog.BackgroundColor3 = T.PanelBg
    addDialog.BackgroundTransparency = 0
    addDialog.Size = UDim2.new(0, 220, 0, 100)
    addDialog.AnchorPoint = Vector2.new(0.5, 0.5)
    addDialog.Position = UDim2.new(0.5, 0, 0.5, 0)
    addDialog.Visible = false
    addDialog.ZIndex = 28
    addDialog.Parent = panel
    addCorner(addDialog, "Big")
    W.addStroke(addDialog)
    addDialog:SetAttribute("_opaquePanel", true) -- a modal stays opaque
    table.insert(_themed.panels, addDialog)
    local adp = Instance.new("UIPadding")
    adp.PaddingLeft = UDim.new(0, 8)
    adp.PaddingRight = UDim.new(0, 8)
    adp.PaddingTop = UDim.new(0, 6)
    adp.PaddingBottom = UDim.new(0, 6)
    adp.Parent = addDialog
    local adTitle = Instance.new("TextLabel")
    adTitle.BackgroundTransparency = 1
    adTitle.Text = "Add Custom Texture"
    adTitle.TextColor3 = T.Gold
    adTitle.Font = T.Font
    adTitle.TextSize = 10
    adTitle.Size = UDim2.new(1, 0, 0, 14)
    adTitle.TextXAlignment = Enum.TextXAlignment.Left
    adTitle.Parent = addDialog
    local adIdBox = Instance.new("TextBox")
    adIdBox.Name = "IdBox"
    adIdBox.BackgroundColor3 = T.BlobBg
    adIdBox.BackgroundTransparency = T.BlobAlpha
    adIdBox.PlaceholderText = "Asset ID (numbers only)"
    adIdBox.PlaceholderColor3 = T.DarkGold
    adIdBox.TextColor3 = T.BrightGold
    adIdBox.Font = T.Font
    adIdBox.TextSize = 10
    adIdBox.ClearTextOnFocus = false
    adIdBox.Text = ""
    adIdBox.Size = UDim2.new(1, 0, 0, 20)
    adIdBox.Position = UDim2.new(0, 0, 0, 18)
    adIdBox.ZIndex = 29
    adIdBox.Parent = addDialog
    addCorner(adIdBox, UDim.new(0, 4))
    W.addStroke(adIdBox)
    table.insert(_themed.blobs, adIdBox)
    local adNameBox = Instance.new("TextBox")
    adNameBox.Name = "NameBox"
    adNameBox.BackgroundColor3 = T.BlobBg
    adNameBox.BackgroundTransparency = T.BlobAlpha
    adNameBox.PlaceholderText = "Name (optional)"
    adNameBox.PlaceholderColor3 = T.DarkGold
    adNameBox.TextColor3 = T.BrightGold
    adNameBox.Font = T.Font
    adNameBox.TextSize = 10
    adNameBox.ClearTextOnFocus = false
    adNameBox.Text = ""
    adNameBox.Size = UDim2.new(1, 0, 0, 20)
    adNameBox.Position = UDim2.new(0, 0, 0, 42)
    adNameBox.ZIndex = 29
    adNameBox.Parent = addDialog
    addCorner(adNameBox, UDim.new(0, 4))
    W.addStroke(adNameBox)
    table.insert(_themed.blobs, adNameBox)
    local adAddBtn = Instance.new("TextButton")
    adAddBtn.Name = "Confirm"
    W.paint(adAddBtn, "BackgroundColor3", "Green")
    adAddBtn.Text = "Add"
    adAddBtn.TextColor3 = Color3.new(1, 1, 1)
    adAddBtn.Font = T.Font
    adAddBtn.TextSize = 10
    adAddBtn.Size = UDim2.new(0.48, 0, 0, 20)
    -- White on a coloured fill is not a theme text colour: ThemeApply's colour walk skips
    -- it.
    adAddBtn:SetAttribute("_noColorRemap", true)
    adAddBtn.Position = UDim2.new(0, 0, 0, 66)
    adAddBtn.BorderSizePixel = 0
    adAddBtn.ZIndex = 29
    adAddBtn.Parent = addDialog
    addCorner(adAddBtn, UDim.new(0, 4))
    W.addStroke(adAddBtn)
    local adCancelBtn = Instance.new("TextButton")
    adCancelBtn.Name = "Cancel"
    adCancelBtn.BackgroundColor3 = T.BlobBg
    adCancelBtn.BackgroundTransparency = T.BlobAlpha
    adCancelBtn.Text = "Cancel"
    adCancelBtn.TextColor3 = T.MutedGold
    adCancelBtn.Font = T.Font
    adCancelBtn.TextSize = 10
    adCancelBtn.Size = UDim2.new(0.48, 0, 0, 20)
    adCancelBtn.Position = UDim2.new(0.52, 0, 0, 66)
    adCancelBtn.BorderSizePixel = 0
    adCancelBtn.ZIndex = 29
    adCancelBtn.Parent = addDialog
    addCorner(adCancelBtn, UDim.new(0, 4))
    W.addStroke(adCancelBtn)
    table.insert(_themed.blobs, adCancelBtn)
    refs.InvAddDialog = addDialog
    refs.InvAddIdBox = adIdBox
    refs.InvAddNameBox = adNameBox
    refs.InvAddConfirmBtn = adAddBtn
    refs.InvAddCancelBtn = adCancelBtn

    for k, v in pairs(require(script.Parent.InventoryImportDialog).build(sg)) do
        refs[k] = v
    end
    for k, v in pairs(require(script.Parent.InventoryDissectDialog).build(sg)) do
        refs[k] = v
    end
    -- Flipbook name prompt, for Upload in local_flipbooks.
    local fbBackdrop = Instance.new("TextButton")
    fbBackdrop.Name = "FBNameBackdrop"
    fbBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    fbBackdrop.BackgroundTransparency = 0.7
    fbBackdrop.Text = ""
    fbBackdrop.AutoButtonColor = false
    fbBackdrop.Size = UDim2.new(1, 0, 1, 0)
    fbBackdrop.ZIndex = 49
    fbBackdrop.Visible = false
    fbBackdrop.Parent = sg
    fbBackdrop.BorderSizePixel = 0
    local fbDialog = Instance.new("Frame")
    fbDialog.Name = "FBNameDialog"
    fbDialog.BackgroundColor3 = T.PanelBg
    fbDialog.BackgroundTransparency = 0
    fbDialog.Size = UDim2.new(0, 220, 0, 90)
    fbDialog.AnchorPoint = Vector2.new(0.5, 0.5)
    fbDialog.Position = UDim2.new(0.5, 0, 0.5, 0)
    fbDialog.Visible = false
    fbDialog.ZIndex = 50
    fbDialog:SetAttribute("_noSnap", true)
    fbDialog.Parent = sg
    fbDialog:SetAttribute("_opaquePanel", true) -- a modal stays opaque
    addCorner(fbDialog, "Big")
    W.addStroke(fbDialog)
    table.insert(_themed.panels, fbDialog)
    local fbPad = Instance.new("UIPadding")
    fbPad.PaddingLeft = UDim.new(0, 8)
    fbPad.PaddingRight = UDim.new(0, 8)
    fbPad.PaddingTop = UDim.new(0, 6)
    fbPad.PaddingBottom = UDim.new(0, 6)
    fbPad.Parent = fbDialog
    local fbLbl = Instance.new("TextLabel")
    fbLbl.BackgroundTransparency = 1
    fbLbl.Text = "Flipbook Name:"
    fbLbl.TextColor3 = T.Gold
    fbLbl.Font = T.Font
    fbLbl.TextSize = 11
    fbLbl.TextXAlignment = Enum.TextXAlignment.Left
    fbLbl.Size = UDim2.new(1, 0, 0, 16)
    fbLbl.ZIndex = 51
    fbLbl.Parent = fbDialog
    local fbDrag = Instance.new("TextButton")
    fbDrag.BackgroundTransparency = 1
    fbDrag.Text = ""
    fbDrag.Size = UDim2.new(1, 0, 0, 16)
    fbDrag.ZIndex = 51
    fbDrag.Parent = fbDialog
    W.makeDraggable(fbDialog, fbDrag)
    local fbInput = Instance.new("TextBox")
    fbInput.Name = "FBNameInput"
    fbInput.BackgroundColor3 = T.BlobBg
    fbInput.BackgroundTransparency = T.BlobAlpha
    fbInput.TextColor3 = T.BrightGold
    fbInput.Font = T.Font
    fbInput.TextSize = 11
    fbInput.Text = ""
    fbInput.ClearTextOnFocus = false
    fbInput.Size = UDim2.new(1, 0, 0, 22)
    fbInput.Position = UDim2.new(0, 0, 0, 20)
    fbInput.BorderSizePixel = 0
    fbInput.ZIndex = 51
    fbInput.Parent = fbDialog
    addCorner(fbInput, UDim.new(0, 4))
    table.insert(_themed.blobs, fbInput)
    local fbOk = Instance.new("TextButton")
    fbOk.Name = "FBNameOK"
    fbOk.BackgroundColor3 = T.BlobBg
    fbOk.BackgroundTransparency = T.BlobAlpha
    fbOk.Text = "OK"
    fbOk.TextColor3 = T.Green
    fbOk.Font = T.Font
    fbOk.TextSize = 10
    fbOk.Size = UDim2.new(0.48, 0, 0, 22)
    fbOk.Position = UDim2.new(0, 0, 0, 48)
    fbOk.BorderSizePixel = 0
    fbOk.ZIndex = 51
    fbOk.Parent = fbDialog
    addCorner(fbOk, UDim.new(0, 4))
    W.addStroke(fbOk)
    table.insert(_themed.blobs, fbOk)
    local fbCancel = Instance.new("TextButton")
    fbCancel.Name = "FBNameCancel"
    fbCancel.BackgroundColor3 = T.BlobBg
    fbCancel.BackgroundTransparency = T.BlobAlpha
    fbCancel.Text = "Cancel"
    fbCancel.TextColor3 = T.DarkGold
    fbCancel.Font = T.Font
    fbCancel.TextSize = 10
    fbCancel.Size = UDim2.new(0.48, 0, 0, 22)
    fbCancel.Position = UDim2.new(0.52, 0, 0, 48)
    fbCancel.BorderSizePixel = 0
    fbCancel.ZIndex = 51
    fbCancel.Parent = fbDialog
    addCorner(fbCancel, UDim.new(0, 4))
    W.addStroke(fbCancel)
    table.insert(_themed.blobs, fbCancel)
    refs.FBNameBackdrop = fbBackdrop
    refs.FBNameDialog = fbDialog
    refs.FBNameInput = fbInput
    refs.FBNameOK = fbOk
    refs.FBNameCancel = fbCancel
end

function InventoryPanel.build(sg)
    local refs = {}
    local _themed = W.getThemed()

    local panel = Instance.new("Frame")
    panel.Name = "InventoryPanel"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = 0
    panel.Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
    panel.Position = UDim2.new(0.5, -PANEL_W / 2, 0.2, 0)
    panel.Visible = false
    panel.ClipsDescendants = true
    panel.Active = true
    panel.Parent = sg
    addCorner(panel, "Big")
    W.addStroke(panel)
    table.insert(_themed.panels, panel)
    -- Three layers of its own instead of the shared background helper, at negative ZIndex
    -- so content at the default ZIndex 1 draws on top without opting in. Back to front:
    -- the BgImage ImageLabel (-2), the bg Frame (-1: theme colour and see-through, the
    -- image shows only through it), content.
    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.BackgroundColor3 = T.PanelBg
    bg.BackgroundTransparency = T.PanelAlpha
    bg.BorderSizePixel = 0
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.Position = UDim2.new(0, 0, 0, 0)
    bg.ZIndex = -1
    bg.Parent = panel
    table.insert(_themed.panels, bg)
    local bgImage = Instance.new("ImageLabel")
    bgImage.Name = "PanelBackgroundImage"
    bgImage.BackgroundTransparency = 1
    bgImage.BorderSizePixel = 0
    bgImage.AnchorPoint = Vector2.new(0.5, 0.5)
    bgImage.Position = UDim2.new(0.5, 0, 0.5, 0)
    bgImage.Size = UDim2.new(1, 0, 1, 0)
    bgImage.ZIndex = -2
    bgImage.Image = T.BgImage or ""
    bgImage.ImageTransparency = T.BgImageTransparency or 1
    bgImage.ScaleType = Enum.ScaleType.Stretch
    bgImage.Parent = panel
    table.insert(_themed.panelImages, bgImage)
    refs.InventoryPanel = panel
    W.makeResizable(panel, 600, 40)
    -- Its grid scrolls, so it gives way to a panel opened over it (PanelPush).
    W.allowPush(panel, 600, 40)
    -- Whole-panel scale (header slider; InventoryWiring persists it and mirrors it onto
    -- the detail panel).
    local panelScale = Instance.new("UIScale")
    panelScale.Name = "PanelScale"
    panelScale.Parent = panel
    refs.InvScale = panelScale

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 22)
    header.Position = UDim2.new(0, 0, 0, 4)
    header.ZIndex = 10
    header.Parent = panel
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Text = "Inventory"
    title.TextColor3 = T.Gold
    title.Font = T.Font
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, -(34 + SCALE_SLIDER_W), 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.Parent = header
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "X"
    closeBtn.TextColor3 = T.DarkGold
    closeBtn.Font = T.Font
    closeBtn.TextSize = 11
    closeBtn.Size = UDim2.new(0, 20, 1, 0)
    closeBtn.Position = UDim2.new(1, -24, 0, 0)
    closeBtn.ZIndex = 12
    closeBtn.Parent = header
    refs.InventoryClose = closeBtn
    local scaleSlider = MiniSlider.new(header, T, {
        name = "Scale",
        min = 0.3,
        max = 1.5,
        default = 1,
        width = SCALE_SLIDER_W,
        height = 16,
        zIndex = 12
    })
    scaleSlider.frame.Position = UDim2.new(1, -(28 + SCALE_SLIDER_W), 0, 3)
    table.insert(_themed.blobs, scaleSlider.track)
    table.insert(_themed.fills, scaleSlider.fill)
    for _, conn in ipairs(scaleSlider.conns) do
        table.insert(W.getUISConnections(), conn)
    end
    refs.InvScaleSlider = scaleSlider
    local dragH = Instance.new("TextButton")
    dragH.BackgroundTransparency = 1
    dragH.Text = ""
    dragH.Size = UDim2.new(1, -28, 1, 0)
    dragH.ZIndex = 11
    dragH.Parent = header
    W.makeDraggable(panel, dragH)

    local contentY = 28

    local FILTER_W = 64
    local SEARCH_GAP = 4
    local searchWrap = Instance.new("Frame")
    searchWrap.Name = "Search"
    searchWrap.BackgroundColor3 = T.BlobBg
    -- Scale width so it reflows with the panel: the total less sidebar, filter button,
    -- gap and margin.
    searchWrap.BackgroundTransparency = T.BlobAlpha
    searchWrap.Size = UDim2.new(1, -(SIDEBAR_W + 8 + FILTER_W + SEARCH_GAP + 8), 0, SEARCH_H)
    searchWrap.Position = UDim2.new(0, SIDEBAR_W + 8, 0, contentY)
    searchWrap.Parent = panel
    addCorner(searchWrap, UDim.new(0, 4))
    W.addStroke(searchWrap)
    table.insert(_themed.blobs, searchWrap)
    local searchBox = Instance.new("TextBox")
    searchBox.Name = "SearchBox"
    searchBox.BackgroundTransparency = 1
    searchBox.PlaceholderText = "Search..."
    searchBox.Text = ""
    searchBox.TextColor3 = T.BrightGold
    searchBox.PlaceholderColor3 = T.DarkGold
    searchBox.Font = T.Font
    searchBox.TextSize = 11
    searchBox.ClearTextOnFocus = false
    searchBox.Size = UDim2.new(1, -60, 1, 0)
    searchBox.Position = UDim2.new(0, 4, 0, 0)
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.Parent = searchWrap
    refs.InvSearch = searchBox
    local countLabel = Instance.new("TextLabel")
    countLabel.Name = "ResultCount"
    countLabel.BackgroundTransparency = 1
    countLabel.Text = ""
    countLabel.TextColor3 = T.DarkGold
    countLabel.Font = T.Font
    countLabel.TextSize = 9
    countLabel.Size = UDim2.new(0, 52, 1, 0)
    countLabel.Position = UDim2.new(1, -54, 0, 0)
    countLabel.TextXAlignment = Enum.TextXAlignment.Right
    countLabel.Parent = searchWrap
    refs.InvResultCount = countLabel
    local filterBtn = Instance.new("TextButton")
    filterBtn.Name = "FilterBtn"
    filterBtn.BackgroundColor3 = T.BlobBg
    filterBtn.BackgroundTransparency = T.BlobAlpha
    filterBtn.Text = "Filters \u{25BC}"
    filterBtn.TextColor3 = T.Gold
    filterBtn.Font = T.Font
    filterBtn.TextSize = 10
    filterBtn.Size = UDim2.new(0, FILTER_W, 0, SEARCH_H)
    filterBtn.BorderSizePixel = 0
    -- Anchored from the right edge, 8 px in to match searchWrap's trailing +8: SEARCH_GAP
    -- between them.
    filterBtn.Position = UDim2.new(1, -(FILTER_W + 8), 0, contentY)
    filterBtn.Parent = panel
    addCorner(filterBtn, UDim.new(0, 4))
    W.addStroke(filterBtn)
    table.insert(_themed.blobs, filterBtn)
    refs.InvFilterBtn = filterBtn
    -- Right-aligned with filterBtn.
    local FILTER_DROP_W = FILTER_W + 30
    local filterDrop = Instance.new("ScrollingFrame")
    filterDrop.Name = "FilterDropdown"
    filterDrop.BackgroundColor3 = T.PanelBg
    filterDrop.BackgroundTransparency = 0
    filterDrop.Size = UDim2.new(0, FILTER_DROP_W, 0, 180)
    filterDrop.Position = UDim2.new(1, -(FILTER_DROP_W + 8), 0, contentY + SEARCH_H + 2)
    filterDrop.Visible = false
    filterDrop.ZIndex = 30
    filterDrop.BorderSizePixel = 0
    filterDrop.ScrollBarThickness = 3
    filterDrop.ScrollBarImageColor3 = T.ScrollBar
    filterDrop.CanvasSize = UDim2.new(0, 0, 0, 0)
    filterDrop.AutomaticCanvasSize = Enum.AutomaticSize.Y
    filterDrop.Parent = panel
    addCorner(filterDrop, UDim.new(0, 4))
    W.addStroke(filterDrop)
    local fdl = Instance.new("UIListLayout")
    fdl.Padding = UDim.new(0, 1)
    fdl.SortOrder = Enum.SortOrder.LayoutOrder
    fdl.Parent = filterDrop
    local fdp = Instance.new("UIPadding")
    fdp.PaddingTop = UDim.new(0, 2)
    fdp.PaddingBottom = UDim.new(0, 2)
    fdp.PaddingLeft = UDim.new(0, 2)
    fdp.PaddingRight = UDim.new(0, 2)
    fdp.Parent = filterDrop
    filterDrop:SetAttribute("_opaquePanel", true)
    table.insert(_themed.panels, filterDrop)
    table.insert(_themed.scrollbars, filterDrop)
    refs.InvFilterDropdown = filterDrop

    local tabY = contentY + SEARCH_H + 4
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "Tabs"
    tabFrame.BackgroundTransparency = 1
    tabFrame.Size = UDim2.new(1, -(SIDEBAR_W + 20), 0, TAB_H)
    tabFrame.Position = UDim2.new(0, SIDEBAR_W + 8, 0, tabY)
    tabFrame.Parent = panel
    local tl = Instance.new("UIListLayout")
    tl.Padding = UDim.new(0, 3)
    tl.FillDirection = Enum.FillDirection.Horizontal
    tl.SortOrder = Enum.SortOrder.LayoutOrder
    tl.Parent = tabFrame
    local function makeTab(name, text, lo)
        local b = Instance.new("TextButton")
        b.Name = name
        b.BackgroundColor3 = T.BlobBg
        b.BackgroundTransparency = T.BlobAlpha
        b.Text = text
        b.TextColor3 = T.MutedGold
        b.Font = T.Font
        b.TextSize = 10
        b.Size = UDim2.new(0, 55, 1, 0)
        b.LayoutOrder = lo
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Parent = tabFrame
        addCorner(b, UDim.new(0, 4))
        W.addStroke(b)
        table.insert(_themed.blobs, b)
        return b
    end
    refs.TabAll = makeTab("TabAll", "All", 0)
    refs.TabStatic = makeTab("TabStatic", "Static", 1)
    refs.TabFlipbook = makeTab("TabFlipbook", "Flipbook", 2)
    refs.TabFavourites = makeTab("TabFavourites", "\u{2605} Favs", 3)
    refs.TabRecents = makeTab("TabRecents", "Recent", 4)

    -- Category list; its collapsible sections are built in wiring.
    local sidebarFrame = Instance.new("ScrollingFrame")
    sidebarFrame.Name = "Sidebar"
    sidebarFrame.BackgroundColor3 = T.BlobBg
    sidebarFrame.BackgroundTransparency = T.BlobAlpha
    sidebarFrame.Size = UDim2.new(0, SIDEBAR_W, 1, -(contentY + 32))
    sidebarFrame.Position = UDim2.new(0, 4, 0, contentY)
    sidebarFrame.BorderSizePixel = 0
    sidebarFrame.ScrollBarThickness = 3
    sidebarFrame.ScrollBarImageColor3 = T.ScrollBar
    sidebarFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    sidebarFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sidebarFrame.Parent = panel
    addCorner(sidebarFrame, UDim.new(0, 4))
    W.addStroke(sidebarFrame)
    table.insert(_themed.blobs, sidebarFrame)
    table.insert(_themed.scrollbars, sidebarFrame)
    local sl = Instance.new("UIListLayout")
    sl.Padding = UDim.new(0, 1)
    sl.SortOrder = Enum.SortOrder.LayoutOrder
    sl.Parent = sidebarFrame
    local sp = Instance.new("UIPadding")
    sp.PaddingTop = UDim.new(0, 3)
    sp.PaddingBottom = UDim.new(0, 3)
    sp.PaddingLeft = UDim.new(0, 2)
    sp.PaddingRight = UDim.new(0, 5)
    sp.Parent = sidebarFrame
    refs.InvSidebar = sidebarFrame
    local eiBtn = Instance.new("TextButton")
    eiBtn.Name = "ExportImport"
    eiBtn.BackgroundColor3 = T.BlobBg
    eiBtn.BackgroundTransparency = T.BlobAlpha
    eiBtn.Text = "Export / Import"
    eiBtn.TextColor3 = T.MutedGold
    eiBtn.Font = T.Font
    eiBtn.TextSize = 10
    eiBtn.Size = UDim2.new(0, SIDEBAR_W - 8, 0, 20)
    eiBtn.BorderSizePixel = 0
    eiBtn.AnchorPoint = Vector2.new(0, 1)
    eiBtn.Position = UDim2.new(0, 8, 1, -6)
    eiBtn.Parent = panel
    addCorner(eiBtn, UDim.new(0, 4))
    W.addStroke(eiBtn)
    table.insert(_themed.blobs, eiBtn)
    refs.InvExportImportBtn = eiBtn

    -- Context-sensitive actions, shown in local lists.
    local toolY = tabY + TAB_H + 4
    local toolFrame = Instance.new("Frame")
    toolFrame.Name = "Toolbar"
    toolFrame.BackgroundTransparency = 1
    -- Proportional reflow on panel resize.
    toolFrame.Size = UDim2.new(1, -(SIDEBAR_W + 20), 0, TAB_H)
    toolFrame.Visible = false
    toolFrame.Position = UDim2.new(0, SIDEBAR_W + 8, 0, toolY)
    toolFrame.Parent = panel
    local ttl = Instance.new("UIListLayout")
    ttl.Padding = UDim.new(0, 3)
    ttl.FillDirection = Enum.FillDirection.Horizontal
    ttl.SortOrder = Enum.SortOrder.LayoutOrder
    ttl.Parent = toolFrame
    local function makeToolBtn(name, text, lo)
        local b = Instance.new("TextButton")
        b.Name = name
        b.BackgroundColor3 = T.BlobBg
        b.BackgroundTransparency = T.BlobAlpha
        b.Text = text
        b.TextColor3 = T.MutedGold
        b.Font = T.Font
        b.TextSize = 10
        b.Size = UDim2.new(0, 0, 1, 0)
        b.AutomaticSize = Enum.AutomaticSize.X
        b.LayoutOrder = lo
        b.BorderSizePixel = 0
        b.Parent = toolFrame
        addCorner(b, UDim.new(0, 4))
        local tbp = Instance.new("UIPadding")
        tbp.PaddingLeft = UDim.new(0, 6)
        tbp.PaddingRight = UDim.new(0, 6)
        tbp.Parent = b
        W.addStroke(b)
        table.insert(_themed.blobs, b)
        return b
    end
    refs.InvToolbar = toolFrame
    refs.InvToolImport = makeToolBtn("Import", "Import Selected", 0)
    -- Opens the Bundle / Paths import options.
    local impArrow = Instance.new("TextButton")
    impArrow.Name = "ImportArrow"
    impArrow.BackgroundColor3 = T.BlobBg
    impArrow.BackgroundTransparency = T.BlobAlpha
    impArrow.Text = "\u{25BC}"
    impArrow.TextColor3 = T.MutedGold
    impArrow.Font = T.Font
    impArrow.TextSize = 8
    impArrow.Size = UDim2.new(0, 16, 1, 0)
    impArrow.LayoutOrder = 1
    impArrow.BorderSizePixel = 0
    impArrow.Parent = toolFrame
    addCorner(impArrow, UDim.new(0, 4))
    W.addStroke(impArrow)
    table.insert(_themed.blobs, impArrow)
    refs.InvImportArrow = impArrow
    -- On the panel, not the toolbar, so it draws above the grid.
    local impDrop = Instance.new("Frame")
    impDrop.Name = "ImportDropdown"
    impDrop.BackgroundColor3 = T.PanelBg
    impDrop.BackgroundTransparency = 0
    impDrop.Size = UDim2.new(0, 180, 0, 0)
    impDrop.AutomaticSize = Enum.AutomaticSize.Y
    impDrop.Position = UDim2.new(0, SIDEBAR_W + 8, 0, 0)
    impDrop.ZIndex = 50 -- Y set by wiring
    impDrop.Active = true
    impDrop.Visible = false
    impDrop.Parent = panel
    impDrop:SetAttribute("_opaquePanel", true) -- stays opaque
    addCorner(impDrop, UDim.new(0, 4))
    W.addStroke(impDrop)
    table.insert(_themed.panels, impDrop)
    local idly = Instance.new("UIListLayout")
    idly.Padding = UDim.new(0, 1)
    idly.SortOrder = Enum.SortOrder.LayoutOrder
    idly.Parent = impDrop
    local idpad = Instance.new("UIPadding")
    idpad.PaddingLeft = UDim.new(0, 4)
    idpad.PaddingRight = UDim.new(0, 4)
    idpad.PaddingTop = UDim.new(0, 4)
    idpad.PaddingBottom = UDim.new(0, 4)
    idpad.Parent = impDrop
    local function makeImportOpt(name, text, lo)
        local o = Instance.new("TextButton")
        o.Name = name
        o.BackgroundColor3 = T.BlobBg
        o.BackgroundTransparency = T.BlobAlpha
        o.Text = text
        o.TextColor3 = T.MutedGold
        o.Font = T.Font
        o.TextSize = 10
        o.Size = UDim2.new(1, 0, 0, 20)
        o.LayoutOrder = lo
        o.TextXAlignment = Enum.TextXAlignment.Left
        o.BorderSizePixel = 0
        o.ZIndex = 51
        o.Parent = impDrop
        addCorner(o, UDim.new(0, 3))
        table.insert(_themed.blobs, o)
        local op = Instance.new("UIPadding")
        op.PaddingLeft = UDim.new(0, 6)
        op.Parent = o
        return o
    end
    refs.InvOptBundle = makeImportOpt("Bundle", "\u{2610} Bundle (import as one)", 0)
    refs.InvOptPaths = makeImportOpt("Paths", "\u{2610} Paths (save locations)", 1)
    refs.InvImportDropdown = impDrop
    refs.InvToolUpload = makeToolBtn("Upload", "Upload", 2)
    refs.InvToolDissect = makeToolBtn("Dissect", "Dissect", 3)
    local gridY = toolY + 24
    local gridFrame = Instance.new("ScrollingFrame")
    gridFrame.Name = "Grid"
    gridFrame.BackgroundTransparency = 1
    gridFrame.BorderSizePixel = 0
    gridFrame.Size = UDim2.new(1, -(SIDEBAR_W + 20), 1, -(gridY + 8))
    gridFrame.Position = UDim2.new(0, SIDEBAR_W + 8, 0, gridY)
    gridFrame.ScrollBarThickness = 4
    gridFrame.ScrollBarImageColor3 = T.ScrollBar
    gridFrame.CanvasSize = UDim2.new(0, 0, 0, 0) -- managed by wiring (virtualized)
    gridFrame.Parent = panel
    gridFrame.ClipsDescendants = true
    local gp = Instance.new("UIPadding")
    gp.PaddingLeft = UDim.new(0, 3)
    gp.PaddingTop = UDim.new(0, 20)
    gp.Parent = gridFrame
    table.insert(_themed.scrollbars, gridFrame)
    refs.InvGrid = gridFrame

    local loadFrame = Instance.new("Frame")
    loadFrame.Name = "LoadingState"
    loadFrame.BackgroundTransparency = 1
    loadFrame.Size = UDim2.new(1, 0, 0, 60)
    loadFrame.Position = UDim2.new(0, 0, 0.3, 0)
    loadFrame.Parent = gridFrame
    local loadLabel = Instance.new("TextLabel")
    loadLabel.Name = "LoadLabel"
    loadLabel.BackgroundTransparency = 1
    loadLabel.Text = "Loading textures..."
    loadLabel.TextColor3 = T.DarkGold
    loadLabel.Font = T.Font
    loadLabel.TextSize = 11
    loadLabel.Size = UDim2.new(1, 0, 0, 16)
    loadLabel.Parent = loadFrame
    local errorLabel = Instance.new("TextLabel")
    errorLabel.Name = "ErrorLabel"
    errorLabel.BackgroundTransparency = 1
    errorLabel.Text = ""
    errorLabel.TextColor3 = T.Red
    errorLabel.Font = T.BodyFont
    errorLabel:SetAttribute("_noFontOverride", true)
    errorLabel.TextSize = 9
    errorLabel.TextWrapped = true
    errorLabel.Size = UDim2.new(1, -16, 0, 20)
    errorLabel.Position = UDim2.new(0, 8, 0, 18)
    errorLabel.Visible = false
    errorLabel.Parent = loadFrame
    local retryBtn = Instance.new("TextButton")
    retryBtn.Name = "Retry"
    retryBtn.BackgroundColor3 = T.BlobBg
    retryBtn.BackgroundTransparency = T.BlobAlpha
    retryBtn.Text = "Retry"
    retryBtn.TextColor3 = T.Gold
    retryBtn.Font = T.Font
    retryBtn.TextSize = 10
    retryBtn.Size = UDim2.new(0, 60, 0, 20)
    retryBtn.AnchorPoint = Vector2.new(0.5, 0)
    retryBtn.Position = UDim2.new(0.5, 0, 0, 40)
    retryBtn.BorderSizePixel = 0
    retryBtn.Visible = false
    retryBtn.Parent = loadFrame
    addCorner(retryBtn, UDim.new(0, 4))
    W.addStroke(retryBtn)
    table.insert(_themed.blobs, retryBtn)
    refs.InvLoadingFrame = loadFrame
    refs.InvLoadingLabel = loadLabel
    refs.InvErrorLabel = errorLabel
    refs.InvRetryBtn = retryBtn

    -- One tooltip, sized to its text, moved on hover.
    local tooltip = Instance.new("TextLabel")
    tooltip.Name = "Tooltip"
    tooltip.BackgroundColor3 = T.PanelBg
    tooltip.BackgroundTransparency = 0.1
    tooltip.TextColor3 = T.BrightGold
    tooltip.Font = T.BodyFont
    tooltip:SetAttribute("_noFontOverride", true)
    tooltip.TextSize = 9
    tooltip.AutomaticSize = Enum.AutomaticSize.X
    tooltip.TextWrapped = false
    tooltip.Size = UDim2.new(0, 0, 0, 14)
    tooltip.MaxVisibleGraphemes = -1
    tooltip.Visible = false
    tooltip.ZIndex = 25
    tooltip.Parent = panel
    addCorner(tooltip, UDim.new(0, 3))
    W.addStroke(tooltip)
    table.insert(_themed.panels, tooltip)
    local ttp = Instance.new("UIPadding")
    ttp.PaddingLeft = UDim.new(0, 4)
    ttp.PaddingRight = UDim.new(0, 4)
    ttp.Parent = tooltip
    local ttc = Instance.new("UISizeConstraint")
    ttc.MaxSize = Vector2.new(140, 14)
    ttc.Parent = tooltip
    refs.InvTooltip = tooltip

    buildDetail(sg, refs, _themed)
    buildDialogs(sg, panel, refs, _themed)
    return refs
end

-- The other theme modes build their own panel (InventoryLayout) and take these parts from
-- here.
function InventoryPanel.buildDetail(sg, refs)
    buildDetail(sg, refs, W.getThemed())
end

function InventoryPanel.buildDialogs(sg, panel, refs)
    buildDialogs(sg, panel, refs, W.getThemed())
end

return InventoryPanel
