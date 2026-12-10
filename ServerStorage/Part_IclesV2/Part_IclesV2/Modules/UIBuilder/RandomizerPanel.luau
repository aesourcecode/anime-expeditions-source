--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RandomizerPanel  -  Part-Icles V5 Randomizer System

    The Randomize modal: a tristate checkbox tree of randomizable properties (with Group axes and
    palette toggles) over a Roll / Apply / Cancel row. RandomizerWiring fills and wires it:
      Open   -> QOL.snapshotItem per item
      Roll   -> per item and property derive() + roll() + RandomizerWriter.write()
      Apply  -> ChangeHistory waypoint, snapshots dropped
      Cancel -> QOL.restoreSnapshots(snapshots), close
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

local RandomizerPanel = {}

-- refs: panel, sectionList, rollAllBtn, applyBtn, cancelBtn, headerCloseBtn
-- (makeToolPanel's Hd.Close). Every close path must go through wiring.cancel() to restore
-- the previewed values.
local function buildClassic(sg)
    -- A modal in front of Properties, opaque (_opaquePanel); 220 px fits the longest
    -- property names.
    local panel = W.makeToolPanel(sg, "Randomize", 220, 400)
    panel:SetAttribute("_opaquePanel", true)
    panel:SetAttribute("_noSnap", true)
    panel.Visible = false -- the toolbar toggle shows it

    local refs = { panel = panel }

    local hd = panel:FindFirstChild("Hd")
    if hd then
        refs.headerCloseBtn = hd:FindFirstChild("Close")
    end

    -- RandomizerWiring.populateSections fills it.
    local sectionList = Instance.new("ScrollingFrame")
    sectionList.Name = "SectionList"
    sectionList.BackgroundTransparency = 1
    sectionList.BorderSizePixel = 0
    sectionList.Position = UDim2.new(0, 4, 0, 26)
    sectionList.Size = UDim2.new(1, -8, 1, -56)
    sectionList.CanvasSize = UDim2.new(0, 0, 0, 0)
    sectionList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sectionList.ScrollBarThickness = 2
    sectionList.ScrollBarImageColor3 = T.ScrollBar
    sectionList.Parent = panel
    W.addListLayout(sectionList, 4, Enum.FillDirection.Vertical)
    refs.sectionList = sectionList

    -- Shown until populateSections rebuilds the list (it destroys every TextLabel and
    -- Frame child).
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
    placeholder.Parent = sectionList

    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, -8, 0, 22)
    btnRow.Position = UDim2.new(0, 4, 1, -26)
    btnRow.Parent = panel
    W.addListLayout(btnRow, 2, Enum.FillDirection.Horizontal)

    refs.rollAllBtn = W.makeButton("RandRoll", btnRow, "Roll", UDim2.new(1 / 3, -2, 1, 0))
    refs.rollAllBtn.LayoutOrder = 0
    refs.rollAllBtn.TextSize = 9
    refs.applyBtn = W.makeButton("RandApply", btnRow, "Apply", UDim2.new(1 / 3, -2, 1, 0), T.Gold)
    refs.applyBtn.LayoutOrder = 1
    refs.applyBtn.TextSize = 9
    refs.cancelBtn = W.makeButton("RandCancel", btnRow, "Cancel", UDim2.new(1 / 3, -2, 1, 0), T.DarkGold)
    refs.cancelBtn.LayoutOrder = 2
    refs.cancelBtn.TextSize = 9

    return refs
end

-- The same refs on the mode's tool shell: the list fills the body, the buttons sit under
-- it.
local function buildModern(sg)
    local panel, chrome =
        W.makeToolShell(sg, "Randomize", PanelSizes.of("Randomizer"), PanelSizes.of("RandomizerHeight"))
    panel:SetAttribute("_opaquePanel", true)
    panel:SetAttribute("_noSnap", true)
    local body = chrome.body

    -- Every close path must reach wiring.cancel(), which restores the previewed values.
    local refs = { panel = panel, headerCloseBtn = chrome.close }

    -- RandomizerWiring.populateSections fills the list.
    local sectionList = W.makeLoadingList(body, "SectionList")
    W.lay(sectionList, "Size", function()
        return UDim2.new(1, 0, 1, -(LAYOUT.Row + LAYOUT.RowGap))
    end)
    refs.sectionList = sectionList

    local buttons, buttonRow = W.makeButtonRow(body, "Buttons", {
        { name = "RandRoll", text = "Roll" },
        { name = "RandApply", text = "Apply", role = "TextHeading" },
        { name = "RandCancel", text = "Cancel", role = "TextSecondary" }
    }, 0)
    buttonRow.AnchorPoint = Vector2.new(0, 1)
    buttonRow.Position = UDim2.new(0, 0, 1, 0)
    refs.rollAllBtn = buttons[1]
    refs.applyBtn = buttons[2]
    refs.cancelBtn = buttons[3]

    return refs
end

function RandomizerPanel.build(sg)
    if C.MODE.Structure.Classic then
        return buildClassic(sg)
    end
    return buildModern(sg)
end

return RandomizerPanel
