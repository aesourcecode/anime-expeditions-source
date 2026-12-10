--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    GraphEditor: the NumberSequence graph editor (header, preset strip, plot, status bar) with handle
    and envelope toggles, zoom and pan, box select, bezier handles rebuilt on Open, pooled instances
    and live theme refresh.

    API:
      GraphEditor.new(screenGui, theme, plugin)
      :Open(sequence, propertyName, onApply, onPreview, bezierJSON), :Close() (cancels), :IsOpen(),
      :GetPanel(), :Destroy()

    Sub-modules: Constants, Util, Layout; ViewClassic (Classic's layout, built by BuildUI) and
    ViewCompact/ (the small window of the other modes, same contract); the mixins Interaction,
    EditMode, InputWiring, Rendering, RenderDraw, RenderSimplify, CodeIO.
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Each task.wait lets a frame pass between the heavier requires.
local C = require(script.Constants)
task.wait()
local U = require(script.Util)
task.wait()
local ViewClassic = require(script.ViewClassic)
task.wait()
local ViewCompact = require(script.ViewCompact)
task.wait()

local GraphEditor = {}
GraphEditor.__index = GraphEditor

function GraphEditor.new(screenGui, theme, pluginn)
    local self = setmetatable({}, GraphEditor)
    self._plugin = pluginn
    local T = theme
    self._T = T
    self._conns = {}
    self._originalSequence = nil
    self._lastPreviewTime = 0
    self._previewPending = false
    self._closing = false
    self._editPanelOpen = false
    self._uiScale = 1
    -- Classic keeps its small grid labels; the other modes never draw text under 12.
    self._gridLabelSize = (T.Mode == "Classic") and C.GRID_LABEL_SIZE or 12
    -- The view owns where things sit; its layout methods become this editor's. Classic
    -- gets the full editor, the other modes the small window.
    local view = (T.Mode == "Classic") and ViewClassic or ViewCompact
    for name, method in pairs(view.methods) do
        self[name] = method
    end
    self._helpVisible = false

    self._lastClickTime = 0
    self._lastClickIndex = nil

    -- Multi-select re-click
    self._pendingSingleSelect = nil
    self._pendingDragMoved = false

    self._onCopy = nil
    self._onGetClip = nil

    self._undoStack = {}
    self._redoStack = {}
    self._handlesEverEnabled = false
    self._dragStartNorm = nil
    self._dragStartKps = nil

    self._linePool = U.createPool()
    self._dotPool = U.createPool()
    self._stripPool = U.createPool()
    self._labelPool = U.createPool()
    self._ghostLinePool = U.createPool() -- bezier ghost segments

    self._view = U.viewDefaults()

    self._interactionState = "idle"
    self._boxStart = nil
    self._panStartView = nil
    self._panStartMouse = nil

    self._state = {
        handlesEnabled = false,
        envelopeEnabled = false,
        keypoints = {},
        selection = { indices = {}, primary = nil },
        rangeMin = 0,
        rangeMax = 1,
        segments = 19,
        syncHandles = true,
        -- The Smooth slider's amount, 0 to 1 (Rendering:_setSmooth).
        smooth = 0,
        propName = "",
        onApply = nil,
        onPreview = nil
    }

    -- The build receives `self` so its event wirings can call mixin methods directly.
    view.prepare(self)
    local refs = view.build(screenGui, T, self)

    self._themeRefs = refs.themeRefs
    self._panel = refs.panel
    -- The panel's own UIScale (mouse math and line widths read it through _getUIScale):
    -- Classic's size slider drives it, the compact window leaves it at 1.
    self._viewHandles = refs.view
    self._panelScale = Instance.new("UIScale")
    self._panelScale.Scale = view.panelScale(self)
    self._panelScale.Parent = self._panel
    self._title = refs.title
    self._applyBtn = refs.applyBtn
    self._redoBtn = refs.redoBtn
    self._undoBtn = refs.undoBtn
    self._helpBtn = refs.helpBtn
    self._pasteBtn = refs.pasteBtn
    self._copyBtn = refs.copyBtn
    self._collapseBtn = refs.collapseBtn
    self._presetsLabel = refs.presetsLabel
    self._presetBar = refs.presetBar
    self._presetStrip = refs.presetStrip
    self._presetThumbs = refs.presetThumbs
    self._graphFrame = refs.graphFrame
    self._plotSurface = refs.plotSurface
    self._axisLayer = refs.axisLayer
    self._lineLayer = refs.lineLayer
    self._drawArea = refs.drawArea
    self._ghostFrame = refs.ghostFrame
    self._ghostDot = refs.ghostDot
    self._ghostLineL = refs.ghostLineL
    self._ghostLineR = refs.ghostLineR
    self._actionLabel = refs.actionLabel
    self._boxRect = refs.boxRect
    self._tooltip = refs.tooltip
    self._tipLabel = refs.tipLabel
    self._editPanel = refs.editPanel
    self._editCaret = refs.editCaret
    self._editCloseBtn = refs.editCloseBtn
    self._tIn = refs.tIn
    self._tW = refs.tW
    self._tS = refs.tS
    self._vIn = refs.vIn
    self._vW = refs.vW
    self._vS = refs.vS
    self._eIn = refs.eIn
    self._eW = refs.eW
    self._eS = refs.eS
    self._eLbl = refs.eLbl
    self._eRow = refs.eRow
    self._editDelBtn = refs.editDelBtn
    self._editPanelFullH = refs.editPanelFullH
    self._helpOverlay = refs.helpOverlay
    self._statusBar = refs.statusBar
    self._footer = refs.footer
    self._showBtn = refs.showBtn
    self._showPopup = refs.showPopup
    self._showShield = refs.showShield
    self._envCheck = refs.envCheck
    self._handlesCheck = refs.handlesCheck
    self._syncBtn = refs.syncBtn
    self._segLbl = refs.segLbl
    self._segIn = refs.segIn
    self._segW = refs.segW
    self._segS = refs.segS
    self._simpBtn = refs.simpBtn
    self._simpPanel = refs.simpPanel
    self._simpSliderTrack = refs.simpSliderTrack
    self._simpSliderThumb = refs.simpSliderThumb
    self._simpDevLabel = refs.simpDevLabel
    self._simpSliderValue = 0
    self._rMinIn = refs.rMinIn
    self._rMinW = refs.rMinW
    self._rMinS = refs.rMinS
    self._rMaxIn = refs.rMaxIn
    self._rMaxW = refs.rMaxW
    self._rMaxS = refs.rMaxS
    self._envAddIn = refs.envAddIn
    self._envAddW = refs.envAddW
    self._envAddS = refs.envAddS
    self._gY = refs.gY
    self._gH = refs.gH
    self._getSimpDragging = refs.getSimpDragging
    self._setSimpDragging = refs.setSimpDragging

    self:_layoutStatusBar()
    self:_wire()
    return self
end

function GraphEditor:_rawClose()
    self._panel.Visible = false
    self._interactionState = "idle"
    self._state.onApply = nil
    self._state.onPreview = nil
    self._previewPending = false
    self:_hideEditPanel()
    self:_hideHelp()
    self:_hidePopups()
    self._ghostDot.Visible = false
    self._ghostLineL.Visible = false
    self._ghostLineR.Visible = false
    self._closing = false
end

-- Popovers that must not be showing the next time the editor opens. Cancel and Apply both
-- end here.
function GraphEditor:_hidePopups()
    if self._simpPanel then
        self._simpPanel.Visible = false
    end
    self._simpOrigKps = nil
    self._simpOrigSamples = nil
    if self._codePopup then
        self._codePopup.Visible = false
    end
    self:_closeTransient()
end

function GraphEditor:_apply()
    if self._state.onApply then
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Graph Edit")
        self._state.onApply(self:_toSeq(), self:_getBezierData())
        ChangeHistoryService:SetWaypoint("Part-Icles: Graph Edit")
    end
    self._applyBtn.TextColor3 = Color3.fromRGB(180, 255, 130)
    task.delay(0.3, function()
        if self._applyBtn then
            self._applyBtn.TextColor3 = self._T.Green
        end
    end)
    self._originalSequence = nil
    self:_rawClose()
end

function GraphEditor:_reload()
    if not self._originalSequence then
        return
    end
    local onApply, onPreview = self._state.onApply, self._state.onPreview
    self:_load(self._originalSequence, self._originalBezierJSON)
    self._state.onApply = onApply
    self._state.onPreview = onPreview
    self._panel.Visible = true
    task.defer(function()
        self:_redraw()
    end)
    if self._state.onPreview then
        self._state.onPreview(self._originalSequence)
    end
end

function GraphEditor:Open(sequence, propertyName, onApply, onPreview, bezierJSON)
    -- Re-opening while editing cancels the previous session first, or its unapplied live
    -- preview stays on the item with no revert and no undo waypoint.
    if self:IsOpen() then
        self:Close()
    end
    self._state.propName = propertyName or ""
    self._state.onApply = onApply
    self._state.onPreview = onPreview or nil
    self._originalSequence = sequence
    self._originalBezierJSON = bezierJSON
    self._lastPreviewTime = 0
    self._previewPending = false
    self._closing = false
    self._interactionState = "idle"
    self:_onOpened()
    self:_load(sequence, bezierJSON)
    self:_updatePasteBtn()

    self._panel.Visible = true
    task.defer(function()
        self:_redraw()
    end)
end

function GraphEditor:Close()
    if self._closing then
        return
    end
    self._closing = true
    -- Kept locally: the cleanup below clears them, and onPreview(origSeq) at the end
    -- reverts the live emitter. Consumers (Connectors.cGraphDots,
    -- PropertyInputs/AxisGraphPreview) recognise the revert by getting back the very
    -- sequence passed to Open.
    local onPrev = self._state.onPreview
    local origSeq = self._originalSequence
    self._originalSequence = nil
    self._state.onApply = nil
    self._state.onPreview = nil
    self:_hideEditPanel()
    self:_hideHelp()
    self:_hidePopups()
    self._panel.Visible = false
    self._ghostDot.Visible = false
    self._ghostLineL.Visible = false
    self._ghostLineR.Visible = false
    self._interactionState = "idle"
    self._previewPending = false
    self._closing = false
    -- After _closing is false again, so a callback that calls Open() at once re-enters
    -- cleanly.
    if onPrev and origSeq then
        onPrev(origSeq)
    end
end

function GraphEditor:IsOpen()
    return self._panel.Visible and not self._closing
end
function GraphEditor:GetPanel()
    return self._panel
end

function GraphEditor:Destroy()
    for _, c in ipairs(self._conns) do
        c:Disconnect()
    end
    self._conns = {}
    local function destroyPool(pool)
        for _, inst in ipairs(pool.inUse) do
            inst:Destroy()
        end
        for _, inst in ipairs(pool.available) do
            inst:Destroy()
        end
    end
    destroyPool(self._linePool)
    destroyPool(self._dotPool)
    destroyPool(self._stripPool)
    destroyPool(self._labelPool)
    destroyPool(self._ghostLinePool)
    if self._panel then
        self._panel:Destroy()
    end
end

-- Mixins only add methods, so their order is free; all must load before
-- `return GraphEditor`.
require(script.Interaction)(GraphEditor)
task.wait()
require(script.EditMode)(GraphEditor)
task.wait()
require(script.InputWiring)(GraphEditor)
task.wait()
require(script.Rendering)(GraphEditor)
task.wait()
require(script.RenderDraw)(GraphEditor)
task.wait()
require(script.RenderSimplify)(GraphEditor)
task.wait()
require(script.CodeIO)(GraphEditor)
task.wait()

return GraphEditor
