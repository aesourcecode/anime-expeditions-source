--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/Methods  -  the compact view's versions of the editor methods that depend on where
    things sit. GraphEditor.new copies them onto the editor, where each takes the place of the
    Classic method of the same name (ViewClassic.methods, or the mixin's own).
    They reach the view through editor._viewHandles (ViewCompact.build, refs.view):
      menu, showTab(name), onCurveTab(), ticks { envelope, handles, mirror }, segmentsRow, saveSize(),
      smoothSlider
    Mutates the LIVE editor panel and its menu. Refreshed by: the editor's own state changes
    (_syncUIToState), Open and Close.
]]

local C = require(script.Parent.Parent.Constants)

-- A tool with nothing to act on keeps its colour and fades.
local DISABLED_TEXT_TRANSPARENCY = 0.55
-- Edit panel: space kept to the window's edges, and between the panel and its keypoint.
local EDIT_MARGIN = 8
local KEYPOINT_CLEARANCE = 14
local CARET_INSET = 10

local methods = {}

local function setUsable(button, usable)
    button.TextTransparency = usable and 0 or DISABLED_TEXT_TRANSPARENCY
end

-- The plot is anchored to the window by its build; there is no region to work out.
function methods:_calcGraphRegion() end

function methods:_layoutGraph()
    task.defer(function()
        self:_redraw()
        if self._editPanelOpen then
            self:_positionEditPanel()
        end
    end)
end

-- Mirror handles and Segments only mean something while bezier handles are on.
function methods:_layoutStatusBar()
    local view = self._viewHandles
    local handlesOn = self._state.handlesEnabled
    view.menu.setShown(view.ticks.mirror, handlesOn)
    view.menu.setShown(view.segmentsRow, handlesOn)
end

function methods:_syncUIToState()
    local view = self._viewHandles
    local state = self._state
    view.menu.setTick(view.ticks.envelope, state.envelopeEnabled)
    view.menu.setTick(view.ticks.handles, state.handlesEnabled)
    view.menu.setTick(view.ticks.mirror, state.syncHandles)
    self:_layoutStatusBar()
    self:_layoutEditPanel()
end

-- The Smooth slider shows the editor's amount without answering it.
function methods:_showSmooth(amount)
    local slider = self._viewHandles.smoothSlider
    if slider then
        slider.set(amount * 100, true)
    end
end

function methods:_toggleSync()
    self._state.syncHandles = not self._state.syncHandles
    self._viewHandles.menu.setTick(self._viewHandles.ticks.mirror, self._state.syncHandles)
end

-- The presets are a page of the window here, not a strip: the toggle switches pages.
function methods:_togglePresetStrip()
    local view = self._viewHandles
    view.showTab(view.onCurveTab() and "presets" or "curve")
end

function methods:_onOpened()
    self._title.Text = self._state.propName
    self._viewHandles.showTab("curve")
end

function methods:_closeTransient()
    self._viewHandles.menu.close()
    self._viewHandles.saveSize()
end

function methods:_flashCopied()
    self:_showActionPopup("Copied")
end

function methods:_updateUndoRedoBtns()
    setUsable(self._undoBtn, #self._undoStack > 0)
    setUsable(self._redoBtn, #self._redoStack > 0)
end

function methods:_updatePasteBtn()
    local hasClip = self._onGetClip ~= nil and self._onGetClip() ~= nil
    setUsable(self._pasteBtn, hasClip)
end

function methods:_toggleHelp()
    if self._helpVisible then
        self:_hideHelp()
        return
    end
    self._helpVisible = true
    self._helpOverlay.Visible = true
end

function methods:_hideHelp()
    self._helpVisible = false
    self._helpOverlay.Visible = false
end

-- Places the edit panel by its keypoint from the plot's live rectangle, so it is right at
-- any window size: under the keypoint, or above it when the window's bottom edge is too
-- close.
function methods:_positionEditPanel()
    local primary = self:_getPrimary()
    if not primary then
        return
    end
    local keypoint = self._state.keypoints[primary]
    if not keypoint then
        return
    end

    local normX, normY = self:_kpToNorm(keypoint)
    local host = self._editPanel.Parent
    local scale = self:_getUIScale()
    local drawOrigin = (self._drawArea.AbsolutePosition - host.AbsolutePosition) / scale
    local drawSize = self._drawArea.AbsoluteSize / scale
    local hostSize = host.AbsoluteSize / scale
    local pointX = drawOrigin.X + normX * drawSize.X
    local pointY = drawOrigin.Y + normY * drawSize.Y

    local height = self._editPanelFullH or 60
    local farLeft = math.max(hostSize.X - C.EDITPANEL_W - EDIT_MARGIN, EDIT_MARGIN)
    local left = math.clamp(pointX - C.EDITPANEL_W / 2, EDIT_MARGIN, farLeft)
    local top = pointY + KEYPOINT_CLEARANCE
    local above = top + height > hostSize.Y - EDIT_MARGIN
    if above then
        top = math.max(pointY - KEYPOINT_CLEARANCE - height, EDIT_MARGIN)
    end
    self._editPanel.Position = UDim2.new(0, left, 0, top)

    local caretX = math.clamp(pointX - left, CARET_INSET, C.EDITPANEL_W - CARET_INSET)
    if above then
        self._editCaret.Position = UDim2.new(0, caretX, 1, 2)
    else
        self._editCaret.Position = UDim2.new(0, caretX, 0, -2)
    end
end

return methods
