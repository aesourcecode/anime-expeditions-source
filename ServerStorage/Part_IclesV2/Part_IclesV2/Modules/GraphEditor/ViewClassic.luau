--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewClassic: the graph editor's Classic layout: a header of tools, the folding preset strip, the
    plot, a status bar and a footer.
      ViewClassic.prepare(editor)               the layout table and saved state the build reads
      ViewClassic.build(screenGui, T, editor)   -> refs (BuildUI)
      ViewClassic.panelScale(editor)            the scale of the panel's own UIScale
      ViewClassic.methods                       copied onto the editor by GraphEditor.new
    A view owns where things sit. Its methods are the ones the behaviour mixins call without knowing
    the layout: _calcGraphRegion, _layoutGraph, _layoutStatusBar, _syncUIToState, _togglePresetStrip,
    _onOpened, _closeTransient. Every view provides the same names.
]]

local C = require(script.Parent.Constants)
local Layout = require(script.Parent.Layout)
local buildUI = require(script.Parent.BuildUI)

local ViewClassic = {}
local methods = {}
ViewClassic.methods = methods
ViewClassic.build = buildUI

-- Must run before build: BuildUI reads _layout, _presetStripExpanded, _gY and _gH.
function ViewClassic.prepare(editor)
    editor._layout = Layout.CLASSIC
    editor._plotSunken = false
    editor._presetStripExpanded = editor:_savedPresetsOpen()
    editor:_calcGraphRegion()
end

function methods:_calcGraphRegion()
    local L = self._layout
    self._gY = Layout.graphY(L, self._presetStripExpanded)
    self._gH = Layout.graphH(L, self._presetStripExpanded)
end
function methods:_layoutGraph()
    self:_calcGraphRegion()
    self._graphFrame.Position = UDim2.new(0, self._layout.side, 0, self._gY)
    self._graphFrame.Size = UDim2.new(1, -self._layout.side * 2, 0, self._gH)
    if self._helpOverlay then
        self._helpOverlay.Position = UDim2.new(0, self._layout.side, 0, self._gY)
        self._helpOverlay.Size = UDim2.new(1, -self._layout.side * 2, 0, self._gH)
    end
    task.defer(function()
        self:_redraw()
        if self._editPanelOpen then
            self:_positionEditPanel()
        end
    end)
end
function methods:_layoutStatusBar()
    local s = self._state
    local isHandles = s.handlesEnabled
    local x = 4
    self._showBtn.Position = UDim2.new(0, x, 0, 2)
    x = x + self._showBtn.Size.X.Offset + 4
    self._syncBtn.Visible = isHandles
    self._segLbl.Visible = isHandles
    self._segW.Visible = isHandles
    if isHandles then
        self._syncBtn.Position = UDim2.new(0, x, 0, 2)
        x = x + 38
        self._segLbl.Position = UDim2.new(0, x, 0, 0)
        x = x + 24
        self._segW.Position = UDim2.new(0, x, 0, 2)
        x = x + 34
    end
end
function methods:_syncUIToState()
    local s = self._state
    local T = self._T
    self._showBtn.TextColor3 = (s.handlesEnabled or s.envelopeEnabled) and T.Green or T.DarkGold
    self._envCheck.Text = s.envelopeEnabled and "\xe2\x98\x91" or "\xe2\x98\x90"
    self._envCheck.TextColor3 = s.envelopeEnabled and T.Green or T.DarkGold
    self._handlesCheck.Text = s.handlesEnabled and "\xe2\x98\x91" or "\xe2\x98\x90"
    self._handlesCheck.TextColor3 = s.handlesEnabled and T.Green or T.DarkGold
    self._syncBtn.TextColor3 = s.syncHandles and T.Green or T.DarkGold
    self:_layoutStatusBar()
    self:_layoutEditPanel()
end
function methods:_togglePresetStrip()
    self._presetStripExpanded = not self._presetStripExpanded
    self._presetStrip.Visible = self._presetStripExpanded
    self._collapseBtn.Text = self._presetStripExpanded and "\xE2\x96\xBC" or "\xE2\x96\xB6"
    self._presetBar.Size = UDim2.new(
        1,
        -self._layout.side * 2,
        0,
        self._presetStripExpanded and self._layout.presetH or self._layout.presetCollapsedH
    )
    self:_savePresetsOpen()
    self:_layoutGraph()
end
-- Whether the preset strip was left open (plugin setting GraphEditorPresetsOpen); the
-- layout's default when nothing is saved.
function methods:_savedPresetsOpen()
    local saved = nil
    if self._plugin then
        pcall(function()
            saved = self._plugin:GetSetting("GraphEditorPresetsOpen")
        end)
    end
    if saved ~= nil then
        return saved == true
    end
    return self._layout.presetsOpen
end

function methods:_savePresetsOpen()
    if self._plugin then
        pcall(function()
            self._plugin:SetSetting("GraphEditorPresetsOpen", self._presetStripExpanded)
        end)
    end
end

-- The header's size slider, saved as GraphEditorScale, times the factor that undoes the
-- UI's base scale.
function ViewClassic.panelScale(editor)
    return editor:_savedPanelScale() * C.PANEL_BASE_SCALE
end

-- Open: the title and the panel's size.
function methods:_onOpened()
    self._title.Text = "Graph - " .. self._state.propName
    self._panel.Size = UDim2.new(0, self._layout.panelW, 0, self._layout.panelH)
end

-- Close: whatever of this view's own must not be showing at the next Open.
function methods:_closeTransient()
    if self._showPopup then
        self._showPopup.Visible = false
    end
    if self._showShield then
        self._showShield.Visible = false
    end
end

return ViewClassic
