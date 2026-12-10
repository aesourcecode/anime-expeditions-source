--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ShortcutPanel  -  Part-Icles V5 ShortcutKey System

    The Shortcuts modal, opened by the Settings panel's "Shortcuts" button over Properties: a short
    description, the leader row ("Leader: P  [Set] [(none)]"; a chord shows as "<LEADER> + key", or
    bare with no leader), a search box, Reset all, then the actions by ActionCatalog category, each
    with its chord and [Bind] [X].
    Build returns refs: { panel, scrollList, searchBox, resetBtn, headerCloseBtn, leaderLabel,
    leaderSetBtn, leaderClearBtn }. Modules/Shortcuts/Wiring wires capture, conflict warnings and
    saving, and lists only actions with `implemented = true`.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

local ShortcutPanel = {}

local DESCRIPTION = "Bind a chord. Hold the leader (below) then tap the chord. Don't press the leader during capture."

local function buildClassic(sg)
    -- Wider than RandomizerPanel: each row holds a chord and two buttons, and 300 leaves
    -- about 120 px for a chord such as "P + Shift+X".
    local panel = W.makeToolPanel(sg, "Shortcuts", 300, 420)
    panel:SetAttribute("_opaquePanel", true)
    panel:SetAttribute("_noSnap", true)
    panel.Visible = false

    local refs = { panel = panel }

    -- makeToolPanel's own header close, exposed for wiring.
    local hd = panel:FindFirstChild("Hd")
    if hd then
        refs.headerCloseBtn = hd:FindFirstChild("Close")
    end

    local descBlob = W.makeBlob("PGuardDesc", panel, UDim2.new(1, -8, 0, 22))
    descBlob.Position = UDim2.new(0, 4, 0, 26)
    W.addPadding(descBlob, 6, 6, 4, 4)
    local desc = Instance.new("TextLabel")
    desc.Name = "DescText"
    desc.BackgroundTransparency = 1
    desc.Text = DESCRIPTION
    desc.TextWrapped = false
    desc.TextColor3 = T.MutedGold
    desc.Font = T.Font
    desc.TextSize = 9
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextYAlignment = Enum.TextYAlignment.Center
    desc.TextTruncate = Enum.TextTruncate.AtEnd
    desc.Size = UDim2.new(1, 0, 1, 0)
    desc.Parent = descBlob

    -- Shortcuts/Wiring drives its capture and label through these refs.
    local leaderRow = Instance.new("Frame")
    leaderRow.Name = "LeaderRow"
    leaderRow.BackgroundTransparency = 1
    leaderRow.Position = UDim2.new(0, 4, 0, 52)
    leaderRow.Size = UDim2.new(1, -8, 0, 22)
    leaderRow.Parent = panel

    local leaderBlob = W.makeBlob("LeaderBlob", leaderRow, UDim2.new(1, -132, 1, 0))
    leaderBlob.Position = UDim2.new(0, 0, 0, 0)
    W.addPadding(leaderBlob, 6, 4, 0, 0)
    local leaderLabel = W.makeLabel("L", leaderBlob, "Leader: P", T.BrightGold, T.Font, 10)
    leaderLabel.TextXAlignment = Enum.TextXAlignment.Left
    leaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
    refs.leaderLabel = leaderLabel

    local leaderSetBtn = W.makeButton("LeaderSet", leaderRow, "Set", UDim2.new(0, 56, 1, -4), T.DarkGold)
    leaderSetBtn.AnchorPoint = Vector2.new(1, 0)
    leaderSetBtn.Position = UDim2.new(1, -64, 0, 2)
    leaderSetBtn.TextSize = 10
    refs.leaderSetBtn = leaderSetBtn

    local leaderClearBtn = W.makeButton("LeaderClear", leaderRow, "(none)", UDim2.new(0, 56, 1, -4), T.DarkGold)
    leaderClearBtn.AnchorPoint = Vector2.new(1, 0)
    leaderClearBtn.Position = UDim2.new(1, -4, 0, 2)
    leaderClearBtn.TextSize = 10
    refs.leaderClearBtn = leaderClearBtn

    -- Shortcuts/Wiring filters the list by it.
    local searchBox = Instance.new("TextBox")
    searchBox.Name = "ShortcutsSearch"
    searchBox.PlaceholderText = "Search shortcuts..."
    searchBox.Text = ""
    searchBox.ClearTextOnFocus = false
    searchBox.Font = T.Font
    searchBox.TextSize = 9
    searchBox.TextColor3 = T.MutedGold
    searchBox.PlaceholderColor3 = T.DarkGold
    searchBox.BackgroundColor3 = T.BlobBg
    searchBox.BackgroundTransparency = T.BlobAlpha
    searchBox.BorderSizePixel = 0
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.Position = UDim2.new(0, 4, 0, 78)
    searchBox.Size = UDim2.new(1, -8, 0, 18)
    searchBox.Parent = panel
    W.addCorner(searchBox, UDim.new(0, 3))
    W.addPadding(searchBox, 0, 0, 4, 4)
    refs.searchBox = searchBox

    -- Two-click confirm, wired by Shortcuts/Wiring.
    local resetBtn = W.makeButton("ShortcutsReset", panel, "Reset all", UDim2.new(1, -8, 0, 18), T.DarkGold)
    resetBtn.Position = UDim2.new(0, 4, 0, 100)
    resetBtn.TextSize = 9
    refs.resetBtn = resetBtn

    local scrollList = Instance.new("ScrollingFrame")
    scrollList.Name = "ShortcutsList"
    scrollList.BackgroundTransparency = 1
    scrollList.BorderSizePixel = 0
    scrollList.Position = UDim2.new(0, 4, 0, 122)
    scrollList.Size = UDim2.new(1, -8, 1, -128)
    scrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollList.ScrollBarThickness = 1
    scrollList.ScrollBarImageColor3 = T.ScrollBar
    scrollList.Parent = panel
    W.addListLayout(scrollList, 4, Enum.FillDirection.Vertical)
    refs.scrollList = scrollList

    -- Shown until Wiring.populate fills the list.
    local placeholder = Instance.new("TextLabel")
    placeholder.Name = "Placeholder"
    placeholder.BackgroundTransparency = 1
    placeholder.Text = "Loading…"
    placeholder.TextColor3 = T.DarkGold
    placeholder.Font = T.Font
    placeholder.TextSize = 8
    placeholder.TextWrapped = true
    placeholder.TextXAlignment = Enum.TextXAlignment.Center
    placeholder.Size = UDim2.new(1, 0, 0, 32)
    placeholder.Parent = scrollList

    return refs
end

-- Width of the Set and (none) buttons in the leader row.
local LEADER_BUTTON = 64
-- Two lines of caption text.
local DESCRIPTION_HEIGHT = 32

-- The same refs on the mode's tool shell. Modules/Shortcuts/Wiring fills the list and
-- drives the leader row, the search and the two-click "Reset all".
local function buildModern(sg)
    local panel, chrome = W.makeToolShell(sg, "Shortcuts", PanelSizes.of("Shortcuts"), PanelSizes.of("ShortcutsHeight"))
    panel:SetAttribute("_opaquePanel", true)
    panel:SetAttribute("_noSnap", true)
    local body = chrome.body
    local refs = { panel = panel, headerCloseBtn = chrome.close }

    local description = Instance.new("TextLabel")
    description.Name = "DescText"
    description.BackgroundTransparency = 1
    description.Text = DESCRIPTION
    description.TextWrapped = true
    description.TextXAlignment = Enum.TextXAlignment.Left
    description.TextYAlignment = Enum.TextYAlignment.Top
    description.TextTruncate = Enum.TextTruncate.AtEnd
    description.Size = UDim2.new(1, 0, 0, DESCRIPTION_HEIGHT)
    TypeScale.style(description, "Caption")
    W.paint(description, "TextColor3", "TextLabel")
    description.Parent = body

    -- "Leader: <key>" with Set and (none) at the right.
    local leaderRow = W.makeRowFrame(body, "LeaderRow", 0)
    local leaderLabel = Instance.new("TextLabel")
    leaderLabel.Name = "L"
    leaderLabel.BackgroundTransparency = 1
    leaderLabel.Text = "Leader: P"
    leaderLabel.TextXAlignment = Enum.TextXAlignment.Left
    leaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
    W.lay(leaderLabel, "Size", function()
        return UDim2.new(1, -(LEADER_BUTTON + LAYOUT.RowGap) * 2, 1, 0)
    end)
    TypeScale.style(leaderLabel, "Label")
    W.paint(leaderLabel, "TextColor3", "TextPrimary")
    leaderLabel.Parent = leaderRow
    refs.leaderLabel = leaderLabel

    local leaderSet = W.makeActionButton(leaderRow, "LeaderSet", "Set", 0, "TextSecondary")
    leaderSet.AnchorPoint = Vector2.new(1, 0)
    leaderSet.Size = UDim2.new(0, LEADER_BUTTON, 1, 0)
    W.lay(leaderSet, "Position", function()
        return UDim2.new(1, -(LEADER_BUTTON + LAYOUT.RowGap), 0, 0)
    end)
    refs.leaderSetBtn = leaderSet

    local leaderClear = W.makeActionButton(leaderRow, "LeaderClear", "(none)", 0, "TextSecondary")
    leaderClear.AnchorPoint = Vector2.new(1, 0)
    leaderClear.Size = UDim2.new(0, LEADER_BUTTON, 1, 0)
    leaderClear.Position = UDim2.new(1, 0, 0, 0)
    refs.leaderClearBtn = leaderClear

    local searchBox, searchField = W.makeSearchField(body, "ShortcutsSearch", "Search shortcuts...")
    refs.searchBox = searchBox

    local reset = W.makeActionButton(body, "ShortcutsReset", "Reset all", 0, "TextSecondary")
    refs.resetBtn = reset

    -- Wiring.populate fills it with the action rows.
    local scrollList = W.makeLoadingList(body, "ShortcutsList")
    refs.scrollList = scrollList

    -- The stack under the description, laid again when the layout changes (Relayout).
    W.layEach(body, function()
        local gap = LAYOUT.RowGap
        local top = DESCRIPTION_HEIGHT + gap
        leaderRow.Position = UDim2.new(0, 0, 0, top)
        top += LAYOUT.Row + gap
        searchField.Position = UDim2.new(0, 0, 0, top)
        top += LAYOUT.Search + gap
        reset.Position = UDim2.new(0, 0, 0, top)
        top += LAYOUT.Row + gap
        scrollList.Position = UDim2.new(0, 0, 0, top)
        scrollList.Size = UDim2.new(1, 0, 1, -top)
    end)

    return refs
end

function ShortcutPanel.build(sg)
    if C.MODE.Structure.Classic then
        return buildClassic(sg)
    end
    return buildModern(sg)
end

return ShortcutPanel
