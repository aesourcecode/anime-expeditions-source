--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildUIControls: the lower part of the graph editor's UI (status bar, Show popup, footer) and the
    popovers through BuildPopups. Called from BuildUI.
      buildControls(panel, gf, da, ghost, T, self, gY, gH, trackPanel, trackBlob, ...) -> refs
]]

local U = require(script.Parent.Util)
local Layout = require(script.Parent.Layout)
local buildPopups = require(script.Parent.BuildPopups)

-- Width of Reload / Cancel / Apply at the footer's right end.
local FOOTER_BUTTON = 84
local function buildControls(
    panel,
    gf,
    da,
    ghost,
    T,
    self,
    gY,
    gH,
    trackPanel,
    trackBlob,
    trackStroke,
    trackScrollbar,
    trackColor
)
    local L = self._layout
    local sbY = Layout.statusY(L)
    -- Edit panel, shortcuts overlay and Simplify popover. 160 x 76 is the Simplify
    -- popover's size.
    local popups = buildPopups(panel, T, self, {
        blob = trackBlob,
        stroke = trackStroke,
        color = trackColor,
        scrollbar = trackScrollbar
    }, {
        helpPosition = UDim2.new(0, L.side, 0, gY),
        helpSize = UDim2.new(1, -L.side * 2, 0, gH),
        simplifyPosition = UDim2.new(1, -160 - 8, 0, sbY - 76 - 4)
    })
    local sb = U.region(L, "StatusBar", panel, L.statusH, T, trackBlob, trackStroke)
    sb.Position = UDim2.new(0, L.side, 0, sbY)
    local showBtn, showS = U.btn("Show", sb, "Show \xe2\x96\xbe", UDim2.new(0, 48, 1, -4), T, T.DarkGold)
    showBtn.Position = UDim2.new(0, 4, 0, 2)
    showBtn.TextSize = 9
    showBtn.ZIndex = 8
    trackBlob(showBtn)
    trackStroke(showS)
    -- Opaque (alpha 0) so its rows stay readable over the graph; Rendering.RefreshTheme
    -- keeps an _opaqueBlob frame opaque.
    local showPopup = Instance.new("Frame")
    showPopup.Name = "ShowPopup"
    showPopup.BackgroundColor3 = T.BlobBg
    showPopup.BackgroundTransparency = 0
    showPopup:SetAttribute("_opaqueBlob", true)
    showPopup.Size = UDim2.new(0, 120, 0, 40)
    showPopup.Visible = false
    showPopup.ZIndex = 20
    showPopup.Active = true
    showPopup.Position = UDim2.new(0, 10, 0, sbY - 44)
    showPopup.Parent = panel
    U.ac(showPopup)
    local showPopupS = U.addStroke(showPopup, T)
    trackBlob(showPopup)
    trackStroke(showPopupS)
    local function makeShowRow(name, label, yOff, onActivate)
        local row = Instance.new("TextButton")
        row.Name = name
        row.BackgroundTransparency = 1
        row.Text = ""
        row.AutoButtonColor = false
        row.Size = UDim2.new(1, -8, 0, 16)
        row.Position = UDim2.new(0, 4, 0, yOff)
        row.ZIndex = 21
        row.Parent = showPopup
        local check = Instance.new("TextLabel")
        check.Name = "Check"
        check.BackgroundTransparency = 1
        check.Text = "\xe2\x98\x90"
        check.TextColor3 = T.DarkGold
        check.Font = T.Font
        check.TextSize = 12
        check.Size = UDim2.new(0, 14, 1, 0)
        check.ZIndex = 21
        check.Parent = row
        trackColor(check, "TextColor3", "DarkGold")
        local lbl = Instance.new("TextLabel")
        lbl.Name = "Lbl"
        lbl.BackgroundTransparency = 1
        lbl.Text = label
        lbl.TextColor3 = T.Gold
        lbl.Font = T.Font
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Size = UDim2.new(1, -16, 1, 0)
        lbl.Position = UDim2.new(0, 16, 0, 0)
        lbl.ZIndex = 21
        lbl.Parent = row
        trackColor(lbl, "TextColor3", "Gold")
        row.Activated:Connect(onActivate)
        return check, row
    end
    local envCheck, envRow = makeShowRow("EnvRow", "Envelope Fill", 2, function()
        self:_toggleEnvelope()
    end)
    local handlesCheck, handlesRow = makeShowRow("HandlesRow", "Bezier Handles", 20, function()
        self:_toggleHandles()
    end)
    local showShield = Instance.new("TextButton")
    showShield.Name = "ShowShield"
    showShield.BackgroundTransparency = 1
    showShield.Text = ""
    showShield.ZIndex = 19
    showShield.Size = UDim2.new(1, 0, 1, 0)
    showShield.Visible = false
    showShield.Parent = panel
    showBtn.Activated:Connect(function()
        local vis = not showPopup.Visible
        showPopup.Visible = vis
        showShield.Visible = vis
    end)
    showShield.Activated:Connect(function()
        showPopup.Visible = false
        showShield.Visible = false
    end)
    local syncBtn, syncS = U.btn("Sync", sb, "Sync", UDim2.new(0, 34, 1, -4), T, T.Green)
    syncBtn.Position = UDim2.new(0, 56, 0, 2)
    syncBtn.Visible = false
    syncBtn.TextSize = 8
    syncBtn.ZIndex = 8
    trackBlob(syncBtn)
    trackStroke(syncS)
    syncBtn.Activated:Connect(function()
        self:_toggleSync()
    end)
    local segLbl = U.lbl(sb, "Seg", T, 22)
    segLbl.Position = UDim2.new(0, 94, 0, 0)
    segLbl.Visible = false
    segLbl.ZIndex = 8
    local segIn, segW, segS = U.inp(sb, "19", T, 30)
    segW.Position = UDim2.new(0, 118, 0, 2)
    segW.Visible = false
    segW.ZIndex = 8
    trackBlob(segW)
    trackStroke(segS)
    segIn.FocusLost:Connect(function()
        self:_onSegmentsIn()
    end)
    local simpBtn, simpS = U.btn("Simplify", sb, "Simplify", UDim2.new(0, 48, 1, -4), T, T.MutedGold)
    simpBtn.Position = UDim2.new(1, -54, 0, 2)
    simpBtn.TextSize = 8
    simpBtn.ZIndex = 8
    trackBlob(simpBtn)
    trackStroke(simpS)
    simpBtn.Activated:Connect(function()
        self:_toggleSimplifyPanel()
    end)
    local fitBtn, fitS = U.btn("Fit", sb, "Fit", UDim2.new(0, 28, 1, -4), T, T.MutedGold)
    fitBtn.Position = UDim2.new(1, -86, 0, 2)
    fitBtn.TextSize = 9
    fitBtn.ZIndex = 8
    trackBlob(fitBtn)
    trackStroke(fitS)
    -- Fit crops tight to the data (no 0..1 anchor).
    fitBtn.Activated:Connect(function()
        self:_adaptRange(false)
        self:_redraw()
    end)
    local rMaxIn, rMaxW, rMaxS = U.inp(sb, "1", T, 42)
    rMaxW.Position = UDim2.new(1, -130, 0, 2)
    rMaxW.ZIndex = 8
    trackBlob(rMaxW)
    trackStroke(rMaxS)
    rMaxIn.FocusLost:Connect(function()
        self:_onRange()
    end)
    U.lbl(sb, "Max", T, 24).Position = UDim2.new(1, -156, 0, 0)
    local rMinIn, rMinW, rMinS = U.inp(sb, "0", T, 42)
    rMinW.Position = UDim2.new(1, -200, 0, 2)
    rMinW.ZIndex = 8
    trackBlob(rMinW)
    trackStroke(rMinS)
    rMinIn.FocusLost:Connect(function()
        self:_onRange()
    end)
    U.lbl(sb, "Min", T, 22).Position = UDim2.new(1, -224, 0, 0)
    -- Env +: adds the typed amount (negative subtracts) to every keypoint's envelope,
    -- clamped at 0, and shows the envelope (_onAddEnvelope).
    local envAddIn, envAddW, envAddS = U.inp(sb, "", T, 38)
    envAddW.Position = UDim2.new(1, -268, 0, 2)
    envAddW.ZIndex = 8
    envAddIn.PlaceholderText = "+"
    trackBlob(envAddW)
    trackStroke(envAddS)
    envAddIn.FocusLost:Connect(function()
        self:_onAddEnvelope()
    end)
    U.lbl(sb, "Env", T, 22).Position = UDim2.new(1, -292, 0, 0)
    local ftY = Layout.footerY(L)
    local ft = U.region(L, "Footer", panel, L.footerH, T, trackBlob, trackStroke)
    ft.Position = UDim2.new(0, L.side, 0, ftY)
    local reloadBtn, reloadS = U.btn("Rl", ft, "Reload", UDim2.new(0, FOOTER_BUTTON, 1, -4), T, T.MutedGold)
    reloadBtn.TextSize = 9
    reloadBtn.ZIndex = 8
    trackBlob(reloadBtn)
    trackStroke(reloadS)
    reloadBtn.Activated:Connect(function()
        self:_reload()
    end)
    local cnBtn, cnS = U.btn("Cn", ft, "Cancel", UDim2.new(0, FOOTER_BUTTON, 1, -4), T, T.DarkGold)
    cnBtn.TextSize = 9
    cnBtn.ZIndex = 8
    trackBlob(cnBtn)
    trackStroke(cnS)
    cnBtn.Activated:Connect(function()
        self:Close()
    end)
    local applyBtn, applyS = U.btn("Ap", ft, "Apply", UDim2.new(0, FOOTER_BUTTON, 1, -4), T, T.Green)
    applyBtn.TextSize = 9
    applyBtn.ZIndex = 8
    trackBlob(applyBtn)
    trackStroke(applyS)
    -- Three compact buttons at the footer's right end, kept off the boxed footer's edge.
    local footerInset = 4
    for index, button in ipairs({ applyBtn, cnBtn, reloadBtn }) do
        button.Position = UDim2.new(1, -(FOOTER_BUTTON + 4) * index + 4 - footerInset, 0, 2)
    end
    applyBtn.Activated:Connect(function()
        self:_apply()
    end)
    local hintLbl = Instance.new("TextLabel")
    hintLbl.Name = "Hint"
    hintLbl.BackgroundTransparency = 1
    hintLbl.Text = "Double-click a keypoint to edit  \u{00B7}  Shift+click to multi-select"
    hintLbl.TextColor3 = T.DarkGold
    hintLbl.TextTransparency = 0.3
    hintLbl.Font = T.Font
    hintLbl.TextSize = 9
    -- The hint stays in the footer, left of its buttons, where it covers nothing.
    hintLbl.Size = UDim2.new(1, -((FOOTER_BUTTON + 4) * 3 + 12), 1, 0)
    hintLbl.Position = UDim2.new(0, 6, 0, 0)
    hintLbl.TextXAlignment = Enum.TextXAlignment.Left
    hintLbl.TextWrapped = true
    hintLbl.ZIndex = 8
    hintLbl.Parent = ft
    trackColor(hintLbl, "TextColor3", "DarkGold")
    local refs = {
        statusBar = sb,
        footer = ft,
        applyBtn = applyBtn,
        reloadBtn = reloadBtn,
        showBtn = showBtn,
        showPopup = showPopup,
        showShield = showShield,
        envCheck = envCheck,
        handlesCheck = handlesCheck,
        syncBtn = syncBtn,
        segLbl = segLbl,
        segIn = segIn,
        segW = segW,
        segS = segS,
        simpBtn = simpBtn,
        rMinIn = rMinIn,
        rMinW = rMinW,
        rMinS = rMinS,
        rMaxIn = rMaxIn,
        rMaxW = rMaxW,
        rMaxS = rMaxS,
        envAddIn = envAddIn,
        envAddW = envAddW,
        envAddS = envAddS
    }
    for key, value in pairs(popups) do
        refs[key] = value
    end
    return refs
end
return buildControls
