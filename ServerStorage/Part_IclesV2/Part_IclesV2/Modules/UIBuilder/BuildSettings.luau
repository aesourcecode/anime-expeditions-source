--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildSettings  -  the Settings panel: auto-emit delay, UI scale, particle cap, the on-off settings,
    and the theme / shortcuts / layout buttons.
    build(screenGui) -> refs: SettingsPanel, SettingsClose, AutoEmitDelayBox, UIScaleBox, ParticleCapBox,
      EditThemeButton, ResetLayoutButton, ShortcutsButton, EdgeSnapToggle, ConsoleOutputToggle,
      WorkspacesToggle.
    Wiring (QOLWiring, SettingsToggles, ThemeWiring, Shortcuts/Bootstrap) finds refs by name only, so
    Classic and the other modes may lay them out differently.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT
-- The AutoEmit Delay row's After / Every button.
local MODE_BUTTON_WIDTH = 42

local function buildClassic(screenGui)
    local panel = Instance.new("Frame")
    panel.Name = "SettingsPanel"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    -- Bottom-right anchor: y = 1, -38 sits 4 px above the toggle bar (y = 1, -34, height 24)
    -- at any height.
    panel.AnchorPoint = Vector2.new(1, 1)
    panel.Position = UDim2.new(1, -12, 1, -38)
    panel.Size = UDim2.new(0, LAYOUT.SettingsWidth, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Active = true
    panel.ClipsDescendants = false
    panel.Visible = false
    panel.Parent = screenGui
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    W.addPadding(panel, 8, 8, 8, 8)
    W.addListLayout(panel, 4)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)
    local refs = {}

    local header = W.makeBlob("Header", panel, UDim2.new(1, 0, 0, 24))
    header.LayoutOrder = 0
    local ht2 = Instance.new("TextLabel")
    ht2.BackgroundTransparency = 1
    ht2.Text = "Settings"
    ht2.TextColor3 = T.Gold
    ht2.Font = T.Font
    ht2.TextSize = 12
    ht2.TextXAlignment = Enum.TextXAlignment.Left
    ht2.Size = UDim2.new(1, -20, 1, 0)
    ht2.Position = UDim2.new(0, 6, 0, 0)
    ht2.Parent = header
    refs.SettingsClose = Instance.new("TextButton")
    refs.SettingsClose.Name = "Close"
    refs.SettingsClose.BackgroundTransparency = 1
    refs.SettingsClose.Text = "X"
    refs.SettingsClose.TextColor3 = T.DarkGold
    refs.SettingsClose.Font = T.Font
    refs.SettingsClose.TextSize = 12
    refs.SettingsClose.Size = UDim2.new(0, 20, 1, 0)
    refs.SettingsClose.Position = UDim2.new(1, -22, 0, 0)
    refs.SettingsClose.ZIndex = 3
    refs.SettingsClose.Parent = header
    local sdh = Instance.new("TextButton")
    sdh.Name = "DragHandle"
    sdh.BackgroundTransparency = 1
    sdh.Text = ""
    sdh.Size = UDim2.new(1, -24, 1, 0)
    sdh.ZIndex = 2
    sdh.Parent = header
    W.makeDraggable(panel, sdh)

    local aeRow = Instance.new("Frame")
    aeRow.Name = "AERow"
    aeRow.BackgroundTransparency = 1
    aeRow.Size = UDim2.new(1, 0, 0, 24)
    aeRow.LayoutOrder = 1
    aeRow.Parent = panel
    local aeL = W.makeBlob("AEL", aeRow, UDim2.new(0, 90, 1, 0))
    W.makeLabel("L", aeL, "AutoEmit Delay", T.MutedGold, T.Font, 9)
    -- After / Every: the delay counts from the end of the effect or from emit to emit
    -- (QOLWiring).
    refs.AutoEmitModeButton = W.makeButton("AEMode", aeRow, "After", UDim2.new(0, MODE_BUTTON_WIDTH, 1, 0), T.Gold)
    refs.AutoEmitModeButton.TextSize = 9
    refs.AutoEmitModeButton.Position = UDim2.new(0, 94, 0, 0)
    local aeLeft = 94 + MODE_BUTTON_WIDTH + 4
    local aeW = W.makeBlob("AEW", aeRow, UDim2.new(1, -aeLeft, 1, 0))
    aeW.Position = UDim2.new(0, aeLeft, 0, 0)
    refs.AutoEmitDelayBox = Instance.new("TextBox")
    refs.AutoEmitDelayBox.Name = "AEDelay"
    refs.AutoEmitDelayBox.BackgroundTransparency = 1
    refs.AutoEmitDelayBox.Text = "1"
    refs.AutoEmitDelayBox.TextColor3 = T.BrightGold
    refs.AutoEmitDelayBox.Font = T.Font
    refs.AutoEmitDelayBox.TextSize = 11
    refs.AutoEmitDelayBox.TextXAlignment = Enum.TextXAlignment.Right
    refs.AutoEmitDelayBox.ClearTextOnFocus = false
    refs.AutoEmitDelayBox.Size = UDim2.new(1, -8, 1, 0)
    refs.AutoEmitDelayBox.Position = UDim2.new(0, 4, 0, 0)
    refs.AutoEmitDelayBox.BorderSizePixel = 0
    refs.AutoEmitDelayBox.Parent = aeW

    local usRow = Instance.new("Frame")
    usRow.Name = "UIScaleRow"
    usRow.BackgroundTransparency = 1
    usRow.Size = UDim2.new(1, 0, 0, 24)
    usRow.LayoutOrder = 2
    usRow.Parent = panel
    local usL = W.makeBlob("USL", usRow, UDim2.new(0, 90, 1, 0))
    W.makeLabel("L", usL, "UI Scale %", T.MutedGold, T.Font, 9)
    local usW = W.makeBlob("USW", usRow, UDim2.new(1, -94, 1, 0))
    usW.Position = UDim2.new(0, 94, 0, 0)
    refs.UIScaleBox = Instance.new("TextBox")
    refs.UIScaleBox.Name = "UIScale"
    refs.UIScaleBox.BackgroundTransparency = 1
    refs.UIScaleBox.Text = tostring(C.DEFAULT_UI_SCALE_PERCENT)
    refs.UIScaleBox.TextColor3 = T.BrightGold
    refs.UIScaleBox.Font = T.Font
    refs.UIScaleBox.TextSize = 11
    refs.UIScaleBox.TextXAlignment = Enum.TextXAlignment.Right
    refs.UIScaleBox.ClearTextOnFocus = false
    refs.UIScaleBox.Size = UDim2.new(1, -8, 1, 0)
    refs.UIScaleBox.Position = UDim2.new(0, 4, 0, 0)
    refs.UIScaleBox.BorderSizePixel = 0
    refs.UIScaleBox.Parent = usW

    -- The engine skips new emits past this many live particles (event Module code still
    -- runs).
    local pcRow = Instance.new("Frame")
    pcRow.Name = "ParticleCapRow"
    pcRow.BackgroundTransparency = 1
    pcRow.Size = UDim2.new(1, 0, 0, 24)
    pcRow.LayoutOrder = 3
    pcRow.Parent = panel
    local pcL = W.makeBlob("PCL", pcRow, UDim2.new(0, 90, 1, 0))
    W.makeLabel("L", pcL, "Particle Cap", T.MutedGold, T.Font, 9)
    local pcW = W.makeBlob("PCW", pcRow, UDim2.new(1, -94, 1, 0))
    pcW.Position = UDim2.new(0, 94, 0, 0)
    refs.ParticleCapBox = Instance.new("TextBox")
    refs.ParticleCapBox.Name = "ParticleCap"
    refs.ParticleCapBox.BackgroundTransparency = 1
    refs.ParticleCapBox.Text = "1000"
    refs.ParticleCapBox.TextColor3 = T.BrightGold
    refs.ParticleCapBox.Font = T.Font
    refs.ParticleCapBox.TextSize = 11
    refs.ParticleCapBox.TextXAlignment = Enum.TextXAlignment.Right
    refs.ParticleCapBox.ClearTextOnFocus = false
    refs.ParticleCapBox.Size = UDim2.new(1, -8, 1, 0)
    refs.ParticleCapBox.Position = UDim2.new(0, 4, 0, 0)
    refs.ParticleCapBox.BorderSizePixel = 0
    refs.ParticleCapBox.Parent = pcW

    refs.EditThemeButton = W.makeButton("EditTheme", panel, "Edit Theme", UDim2.new(1, 0, 0, 26), T.Gold)
    refs.EditThemeButton.LayoutOrder = 4
    refs.ResetLayoutButton = W.makeButton("ResetLayout", panel, "Reset Layout", UDim2.new(1, 0, 0, 26), T.DarkGold)
    refs.ResetLayoutButton.LayoutOrder = 5
    -- Shortcuts/Bootstrap wires it to open the ShortcutPanel.
    refs.ShortcutsButton = W.makeButton("Shortcuts", panel, "Shortcuts", UDim2.new(1, 0, 0, 26), T.DarkGold)
    refs.ShortcutsButton.LayoutOrder = 6

    -- On, panels are clamped back inside the viewport after a drag or resize. Saved as
    -- "EdgeSnap".
    local esRow = Instance.new("Frame")
    esRow.Name = "EdgeSnapRow"
    esRow.BackgroundTransparency = 1
    esRow.Size = UDim2.new(1, 0, 0, 24)
    esRow.LayoutOrder = 8
    esRow.Parent = panel
    local esL = W.makeBlob("ESL", esRow, UDim2.new(0, 140, 1, 0))
    W.makeLabel("L", esL, "Snap Panels In View", T.MutedGold, T.Font, 9)
    local esW = W.makeBlob("ESW", esRow, UDim2.new(1, -144, 1, 0))
    esW.Position = UDim2.new(0, 144, 0, 0)
    refs.EdgeSnapToggle = W.makeToggle("EdgeSnapToggle", esW)
    refs.EdgeSnapToggle.Position = UDim2.new(1, -32, 0.5, -8)

    -- Off silences every Log.print / Log.warn (error() still shows). Saved as
    -- "ConsoleOutput".
    local coRow = Instance.new("Frame")
    coRow.Name = "ConsoleOutputRow"
    coRow.BackgroundTransparency = 1
    coRow.Size = UDim2.new(1, 0, 0, 24)
    coRow.LayoutOrder = 9
    coRow.Parent = panel
    local coL = W.makeBlob("COL", coRow, UDim2.new(0, 140, 1, 0))
    W.makeLabel("L", coL, "Console Output", T.MutedGold, T.Font, 9)
    local coW = W.makeBlob("COW", coRow, UDim2.new(1, -144, 1, 0))
    coW.Position = UDim2.new(0, 144, 0, 0)
    refs.ConsoleOutputToggle = W.makeToggle("ConsoleOutputToggle", coW)
    refs.ConsoleOutputToggle.Position = UDim2.new(1, -32, 0.5, -8)

    -- "/" steps through workspaces, "=" adds one, "-" merges into the left one
    -- (Modules/Workspaces).
    local wsRow = Instance.new("Frame")
    wsRow.Name = "WorkspacesRow"
    wsRow.BackgroundTransparency = 1
    wsRow.Size = UDim2.new(1, 0, 0, 24)
    wsRow.LayoutOrder = 10
    wsRow.Parent = panel
    local wsL = W.makeBlob("WSL", wsRow, UDim2.new(0, 140, 1, 0))
    refs.WorkspacesLabel = W.makeLabel("L", wsL, "Workspaces ( /  =  - )", T.MutedGold, T.Font, 9)
    refs.WorkspacesLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local wsW = W.makeBlob("WSW", wsRow, UDim2.new(1, -144, 1, 0))
    wsW.Position = UDim2.new(0, 144, 0, 0)
    refs.WorkspacesToggle = W.makeToggle("WorkspacesToggle", wsW)
    refs.WorkspacesToggle.Position = UDim2.new(1, -32, 0.5, -8)

    refs.SettingsPanel = panel
    return refs
end

local function buildModern(screenGui)
    local labelWidth = PanelSizes.of("SettingsLabel")
    local refs = {}

    local panel = W.makePanel(screenGui, "SettingsPanel", PanelSizes.of("Settings"))
    -- Bottom-right, so the panel sits just above the toggle bar whatever its height.
    panel.AnchorPoint = Vector2.new(1, 1)
    W.lay(panel, "Position", function()
        return UDim2.new(1, -12, 1, -(PanelSizes.bottomBarTop() + 4))
    end)
    panel.Visible = false

    local bar = W.makeTitleBar(panel, "Settings", 0)
    refs.SettingsClose = bar.close
    W.makeDraggable(panel, bar.dragHandle)

    local delayBox, delayRow = W.makeNumberRow(panel, "AutoEmitDelay", "AutoEmit Delay", "1", labelWidth, 1)
    refs.AutoEmitDelayBox = delayBox
    -- After / Every takes the left end of the field's room.
    local delayField = delayBox.Parent
    local function fieldLeft()
        return labelWidth() + LAYOUT.LabelGap
    end
    refs.AutoEmitModeButton = W.makeActionButton(delayRow, "AutoEmitMode", "After", 0)
    W.layProps(refs.AutoEmitModeButton, function()
        return { Size = UDim2.new(0, MODE_BUTTON_WIDTH, 1, 0), Position = UDim2.new(0, fieldLeft(), 0, 0) }
    end)
    W.layProps(delayField, function()
        local left = fieldLeft() + MODE_BUTTON_WIDTH + 4
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 1, 0) }
    end)
    refs.UIScaleBox =
        W.makeNumberRow(panel, "UIScale", "UI Scale %", tostring(C.DEFAULT_UI_SCALE_PERCENT), labelWidth, 2)
    -- The engine skips new emits past this many live particles.
    refs.ParticleCapBox = W.makeNumberRow(panel, "ParticleCap", "Particle Cap", "1000", labelWidth, 3)

    W.makeDivider(panel, 4)

    -- Each is saved with plugin:SetSetting under its name and defaults to on
    -- (SettingsToggles).
    refs.EdgeSnapToggle = W.makeSwitchRow(panel, "EdgeSnap", "Snap Panels In View", 6)
    refs.ConsoleOutputToggle = W.makeSwitchRow(panel, "ConsoleOutput", "Console Output", 7)
    -- Shortcuts/Runtime rewrites the label with the keys as they are bound.
    local workspacesToggle, _, workspacesLabel = W.makeSwitchRow(panel, "Workspaces", "Workspaces ( /  =  - )", 8)
    workspacesLabel.TextTruncate = Enum.TextTruncate.AtEnd
    refs.WorkspacesToggle = workspacesToggle
    refs.WorkspacesLabel = workspacesLabel

    W.makeDivider(panel, 9)

    refs.EditThemeButton = W.makeActionButton(panel, "EditTheme", "Edit Theme", 10)
    refs.ShortcutsButton = W.makeActionButton(panel, "Shortcuts", "Shortcuts", 11)
    refs.ResetLayoutButton = W.makeActionButton(panel, "ResetLayout", "Reset Layout", 12)

    refs.SettingsPanel = panel
    return refs
end

return function(screenGui)
    if C.MODE.Structure.Classic then
        return buildClassic(screenGui)
    end
    return buildModern(screenGui)
end
