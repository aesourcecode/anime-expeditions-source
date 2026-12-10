--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildPopups: the graph editor's popovers, children of its panel: the keypoint edit panel
    (double-click), the shortcuts overlay and the Simplify popover. Both views build them here.
      buildPopups(panel, T, editor, track, place) -> refs
        track: { blob, stroke, color, scrollbar }  theme-ref registration functions of the view
        place: { helpPosition, helpSize, simplifyPosition }
    refs: the names the mixins use (editPanel, tIn, helpOverlay, simpPanel ...), helpCard, and
    simplifySize (SIMPLIFY_W, SIMPLIFY_H) for the view placing the popover.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)

local EDITPANEL_W = C.EDITPANEL_W
local EDITPANEL_ROW_H = C.EDITPANEL_ROW_H
local EDITPANEL_GAP = C.EDITPANEL_GAP
local EDITPANEL_PAD = C.EDITPANEL_PAD

local function buildPopups(panel, T, self, track, place)
    local trackBlob, trackStroke, trackColor, trackScrollbar = track.blob, track.stroke, track.color, track.scrollbar

    -- Edit popover.
    local ep = Instance.new("Frame")
    ep.Name = "EditPanel"
    ep.BackgroundColor3 = T.BlobBg
    ep.BackgroundTransparency = 0
    ep.BorderSizePixel = 0
    ep.Size = UDim2.new(0, EDITPANEL_W, 0, 10)
    ep.Visible = false
    ep.ZIndex = 10
    ep.Active = true
    ep.Parent = panel
    U.ac(ep, UDim.new(0, 6))
    local epStroke = U.addStroke(ep, T)
    trackStroke(epStroke)
    local caret = Instance.new("Frame")
    caret.Name = "Caret"
    caret.BackgroundColor3 = T.BlobBg
    caret.BackgroundTransparency = 0
    caret.BorderSizePixel = 0
    caret.Size = UDim2.new(0, 10, 0, 10)
    caret.Rotation = 45
    caret.AnchorPoint = Vector2.new(0.5, 0.5)
    caret.Position = UDim2.new(0.5, 0, 0, 0)
    caret.ZIndex = 10
    caret.Parent = ep
    local editCloseBtn = Instance.new("TextButton")
    editCloseBtn.Name = "EditClose"
    editCloseBtn.BackgroundTransparency = 1
    editCloseBtn.Text = "\xC3\x97" -- multiplication sign
    editCloseBtn.TextColor3 = T.MutedGold
    editCloseBtn.Font = T.Font
    editCloseBtn.TextSize = 12
    editCloseBtn.Size = UDim2.new(0, 16, 0, 16)
    editCloseBtn.Position = UDim2.new(1, -14, 0, -2)
    editCloseBtn.ZIndex = 12
    editCloseBtn.Parent = ep
    trackColor(editCloseBtn, "TextColor3", "MutedGold")
    editCloseBtn.Activated:Connect(function()
        self:_hideEditPanel()
    end)
    local CARET_H = 8
    local rowY = CARET_H
    local rowW = EDITPANEL_W - EDITPANEL_PAD * 2
    local tRow = Instance.new("Frame")
    tRow.Name = "TR"
    tRow.BackgroundTransparency = 1
    tRow.Size = UDim2.new(0, rowW, 0, EDITPANEL_ROW_H)
    tRow.Position = UDim2.new(0, EDITPANEL_PAD, 0, rowY)
    tRow.ZIndex = 11
    tRow.Parent = ep
    U.lbl(tRow, "Time", T, 34).Position = UDim2.new(0, 0, 0, 0)
    local tIn, tW, tS = U.inp(tRow, "-", T, rowW - 36)
    tW.Position = UDim2.new(0, 36, 0, 1)
    tW.Size = UDim2.new(0, rowW - 36, 1, -2)
    tW.BackgroundTransparency = 0
    trackBlob(tW)
    trackStroke(tS)
    tIn.TextSize = 10
    tIn.FocusLost:Connect(function()
        self:_onTimeIn()
    end)
    rowY = rowY + EDITPANEL_ROW_H + EDITPANEL_GAP
    local vRow = Instance.new("Frame")
    vRow.Name = "VR"
    vRow.BackgroundTransparency = 1
    vRow.Size = UDim2.new(0, rowW, 0, EDITPANEL_ROW_H)
    vRow.Position = UDim2.new(0, EDITPANEL_PAD, 0, rowY)
    vRow.ZIndex = 11
    vRow.Parent = ep
    U.lbl(vRow, "Value", T, 34).Position = UDim2.new(0, 0, 0, 0)
    local vIn, vW, vS = U.inp(vRow, "-", T, rowW - 36)
    vW.Position = UDim2.new(0, 36, 0, 1)
    vW.Size = UDim2.new(0, rowW - 36, 1, -2)
    vW.BackgroundTransparency = 0
    trackBlob(vW)
    trackStroke(vS)
    vIn.TextSize = 10
    vIn.FocusLost:Connect(function()
        self:_onValIn()
    end)
    rowY = rowY + EDITPANEL_ROW_H + EDITPANEL_GAP
    local eRow = Instance.new("Frame")
    eRow.Name = "ER"
    eRow.BackgroundTransparency = 1
    eRow.Size = UDim2.new(0, rowW, 0, EDITPANEL_ROW_H)
    eRow.Position = UDim2.new(0, EDITPANEL_PAD, 0, rowY)
    eRow.ZIndex = 11
    eRow.Parent = ep
    local eLbl = U.lbl(eRow, "Env", T, 34)
    eLbl.Position = UDim2.new(0, 0, 0, 0)
    local eIn, eW, eS = U.inp(eRow, "-", T, rowW - 36)
    eW.Position = UDim2.new(0, 36, 0, 1)
    eW.Size = UDim2.new(0, rowW - 36, 1, -2)
    eW.BackgroundTransparency = 0
    trackBlob(eW)
    trackStroke(eS)
    eIn.TextSize = 10
    eIn.FocusLost:Connect(function()
        self:_onEnvIn()
    end)
    rowY = rowY + EDITPANEL_ROW_H + EDITPANEL_GAP
    local delBtn, delS = U.btn("Del", ep, "Delete", UDim2.new(0, rowW, 0, EDITPANEL_ROW_H), T, T.MutedGold)
    delBtn.Position = UDim2.new(0, EDITPANEL_PAD, 0, rowY)
    delBtn.BackgroundTransparency = 0
    delBtn.TextSize = 9
    delBtn.ZIndex = 11
    trackBlob(delBtn)
    trackStroke(delS)
    delBtn.Activated:Connect(function()
        if self:_selectedCount() > 0 then
            self:_delSelected()
            self:_hideEditPanel()
        end
    end)
    rowY = rowY + EDITPANEL_ROW_H + EDITPANEL_PAD
    -- Shortcuts overlay.
    local helpOverlay = Instance.new("Frame")
    helpOverlay.Name = "HelpOverlay"
    helpOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    helpOverlay.BackgroundTransparency = 0.35
    helpOverlay.BorderSizePixel = 0
    helpOverlay.Visible = false
    helpOverlay.Size = place.helpSize
    helpOverlay.Position = place.helpPosition
    helpOverlay.ZIndex = 20
    helpOverlay.Active = true
    helpOverlay.Parent = panel
    U.ac(helpOverlay, UDim.new(0, 4))
    local helpCard = Instance.new("ScrollingFrame")
    helpCard.Name = "HelpCard"
    helpCard.BackgroundColor3 = T.BlobBg
    helpCard.BackgroundTransparency = T.BlobAlpha
    helpCard.BorderSizePixel = 0
    helpCard.Size = UDim2.new(0, 300, 0, 230)
    helpCard.AnchorPoint = Vector2.new(0.5, 0.5)
    helpCard.Position = UDim2.new(0.5, 0, 0.5, 0)
    helpCard.ZIndex = 21
    helpCard.Parent = helpOverlay
    helpCard.ScrollBarThickness = 4
    helpCard.ScrollBarImageColor3 = T.ScrollBar
    trackScrollbar(helpCard)
    helpCard.TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
    helpCard.MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
    helpCard.BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
    helpCard.AutomaticCanvasSize = Enum.AutomaticSize.Y
    U.ac(helpCard, UDim.new(0, 6))
    local helpCardStroke = U.addStroke(helpCard, T)
    trackBlob(helpCard)
    trackStroke(helpCardStroke)
    local helpTitle = Instance.new("TextLabel")
    helpTitle.BackgroundTransparency = 1
    helpTitle.Text = "Keyboard Shortcuts"
    helpTitle.TextColor3 = T.BrightGold
    helpTitle.Font = T.Font
    helpTitle.TextSize = 11
    helpTitle.TextXAlignment = Enum.TextXAlignment.Center
    helpTitle.Size = UDim2.new(1, 0, 0, 18)
    helpTitle.Position = UDim2.new(0, 0, 0, 6)
    helpTitle.ZIndex = 22
    helpTitle.Parent = helpCard
    trackColor(helpTitle, "TextColor3", "BrightGold")
    local helpSections = {
        {
            header = "Mouse",
            items = {
                { "Click empty", "Add keypoint" },
                { "Click keypoint", "Select" },
                { "Shift+click", "Multi-select" },
                { "Double-click", "Edit values" },
                { "Drag keypoint", "Move (Shift = axis lock)" },
                { "Drag empty", "Box select" }
            }
        },
        {
            header = "Keys",
            items = {
                { "Arrow keys", "Nudge (Shift = bigger)" },
                { "Del / Backspace", "Delete selected" },
                { "C / V", "Copy / Paste curve" },
                { "Esc", "Close editor" }
            }
        },
        -- Navigation is on Y only (time is fixed to 0..1); InputWiring wires the zoom and
        -- pan.
        {
            header = "Navigation",
            items = {
                { "Scroll", "Zoom" },
                { "Alt+drag / Mid-drag", "Pan viewport" }
            }
        }
    }
    local helpY = 26
    for _, section in ipairs(helpSections) do
        local secHdr = Instance.new("TextLabel")
        secHdr.BackgroundTransparency = 1
        secHdr.Text = section.header
        secHdr.TextColor3 = T.MutedGold
        secHdr.Font = T.Font
        secHdr.TextSize = 9
        secHdr.TextXAlignment = Enum.TextXAlignment.Left
        secHdr.Size = UDim2.new(1, -24, 0, 14)
        secHdr.Position = UDim2.new(0, 12, 0, helpY)
        secHdr.ZIndex = 22
        secHdr.Parent = helpCard
        trackColor(secHdr, "TextColor3", "MutedGold")
        helpY = helpY + 14
        for _, item in ipairs(section.items) do
            local keyLbl = Instance.new("TextLabel")
            keyLbl.BackgroundTransparency = 1
            keyLbl.Text = item[1]
            keyLbl.TextColor3 = T.Gold
            keyLbl.Font = Enum.Font.Code
            keyLbl.TextSize = 9
            keyLbl.TextXAlignment = Enum.TextXAlignment.Left
            keyLbl.Size = UDim2.new(0, 130, 0, 13)
            keyLbl.Position = UDim2.new(0, 20, 0, helpY)
            keyLbl.ZIndex = 22
            keyLbl.Parent = helpCard
            trackColor(keyLbl, "TextColor3", "Gold")
            local descLbl = Instance.new("TextLabel")
            descLbl.BackgroundTransparency = 1
            descLbl.Text = item[2]
            descLbl.TextColor3 = T.DarkGold
            descLbl.Font = T.Font
            descLbl.TextSize = 9
            descLbl.TextXAlignment = Enum.TextXAlignment.Left
            descLbl.Size = UDim2.new(0, 140, 0, 13)
            descLbl.Position = UDim2.new(0, 152, 0, helpY)
            descLbl.ZIndex = 22
            descLbl.Parent = helpCard
            trackColor(descLbl, "TextColor3", "DarkGold")
            helpY = helpY + 13
        end
        helpY = helpY + 4
    end
    local dismissHint = Instance.new("TextLabel")
    dismissHint.BackgroundTransparency = 1
    dismissHint.Text = "Click anywhere to dismiss"
    dismissHint.TextColor3 = T.DarkGold
    dismissHint.Font = T.Font
    dismissHint.TextSize = 8
    dismissHint.TextXAlignment = Enum.TextXAlignment.Center
    dismissHint.Size = UDim2.new(1, 0, 0, 12)
    dismissHint.Position = UDim2.new(0, 0, 0, helpY + 4)
    dismissHint.ZIndex = 22
    dismissHint.Parent = helpCard
    trackColor(dismissHint, "TextColor3", "DarkGold")
    helpCard.CanvasSize = UDim2.new(0, 0, 0, helpY + 20)
    local helpDismiss = Instance.new("TextButton")
    helpDismiss.BackgroundTransparency = 1
    helpDismiss.Text = ""
    helpDismiss.Size = UDim2.new(1, 0, 1, 0)
    helpDismiss.ZIndex = 23
    helpDismiss.Parent = helpOverlay
    helpDismiss.Activated:Connect(function()
        self:_hideHelp()
    end)
    -- Simplify popover.
    local SIMPLIFY_W = 160
    local SIMPLIFY_H = 76
    local simpPanel, simpPanelS = U.blob("SimplifyPanel", panel, UDim2.new(0, SIMPLIFY_W, 0, SIMPLIFY_H), T)
    simpPanel.Visible = false
    simpPanel.ZIndex = 15
    simpPanel.Active = true
    simpPanel.Position = place.simplifyPosition
    trackBlob(simpPanel)
    trackStroke(simpPanelS)
    local minBtn, minS = U.btn("Min", simpPanel, "Minimize", UDim2.new(1, -8, 0, 20), T, T.Gold)
    minBtn.Position = UDim2.new(0, 4, 0, 4)
    minBtn.TextSize = 9
    minBtn.ZIndex = 16
    trackBlob(minBtn)
    trackStroke(minS)
    minBtn.Activated:Connect(function()
        self:_minimize()
    end)
    local redLbl = Instance.new("TextLabel")
    redLbl.BackgroundTransparency = 1
    redLbl.Text = "Reduce"
    redLbl.TextColor3 = T.DarkGold
    redLbl.Font = T.Font
    redLbl.TextSize = 8
    redLbl.TextXAlignment = Enum.TextXAlignment.Left
    redLbl.Size = UDim2.new(0, 44, 0, 14)
    redLbl.Position = UDim2.new(0, 6, 0, 28)
    redLbl.ZIndex = 16
    redLbl.Parent = simpPanel
    trackColor(redLbl, "TextColor3", "DarkGold")
    local sliderTrack = Instance.new("Frame")
    sliderTrack.Name = "SliderTrack"
    sliderTrack.BackgroundColor3 = T.DarkGold
    sliderTrack.BackgroundTransparency = 0.7
    sliderTrack.BorderSizePixel = 0
    sliderTrack.Size = UDim2.new(1, -16, 0, 8)
    sliderTrack.Position = UDim2.new(0, 8, 0, 44)
    sliderTrack.ZIndex = 16
    sliderTrack.Parent = simpPanel
    U.ac(sliderTrack, UDim.new(0, 4))
    trackColor(sliderTrack, "BackgroundColor3", "DarkGold")
    local sliderThumb = Instance.new("Frame")
    sliderThumb.Name = "Thumb"
    sliderThumb.BackgroundColor3 = T.Gold
    sliderThumb.BorderSizePixel = 0
    sliderThumb.Size = UDim2.new(0, 10, 0, 14)
    sliderThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    sliderThumb.Position = UDim2.new(0, 0, 0.5, 0)
    sliderThumb.ZIndex = 17
    sliderThumb.Parent = sliderTrack
    U.ac(sliderThumb, UDim.new(0, 3))
    trackColor(sliderThumb, "BackgroundColor3", "Gold")
    local devLbl = Instance.new("TextLabel")
    devLbl.BackgroundTransparency = 1
    devLbl.Text = ""
    devLbl.TextColor3 = T.DarkGold
    devLbl.Font = T.Font
    devLbl.TextSize = 8
    devLbl.TextXAlignment = Enum.TextXAlignment.Left
    devLbl.Size = UDim2.new(1, -12, 0, 12)
    devLbl.Position = UDim2.new(0, 6, 0, 56)
    devLbl.ZIndex = 16
    devLbl.Parent = simpPanel
    trackColor(devLbl, "TextColor3", "DarkGold")
    local simpDragging = false
    sliderTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            simpDragging = true
            self:_onSimpSliderInput(input.Position)
        end
    end)
    sliderThumb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            simpDragging = true
        end
    end)

    return {
        editPanel = ep,
        editCaret = caret,
        editCloseBtn = editCloseBtn,
        tIn = tIn,
        tW = tW,
        tS = tS,
        vIn = vIn,
        vW = vW,
        vS = vS,
        eIn = eIn,
        eW = eW,
        eS = eS,
        eLbl = eLbl,
        eRow = eRow,
        editDelBtn = delBtn,
        editPanelFullH = rowY,
        helpOverlay = helpOverlay,
        helpCard = helpCard,
        simpPanel = simpPanel,
        simplifySize = Vector2.new(SIMPLIFY_W, SIMPLIFY_H),
        simpSliderTrack = sliderTrack,
        simpSliderThumb = sliderThumb,
        simpDevLabel = devLbl,
        getSimpDragging = function()
            return simpDragging
        end,
        setSimpDragging = function(v)
            simpDragging = v
        end
    }
end

return buildPopups
