--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelFit  -  the Properties panel's height while its Tabs view is open: as tall as the chips and
    the open section, up to a ceiling; a taller section scrolls inside the host.
    PanelFit.new(W, panel, host, metrics) -> fit
      metrics = { top (y under the header), padding (UIPadding, both edges), pageBottom (air under the
        last row), minPage (least room kept for a section), screenMargin (kept clear above the screen's
        bottom), ceiling (the tallest it fits to until the user says otherwise) }
      fit:enter()                                  the view opens: the ceiling goes back to metrics.ceiling
      fit:leave(height)                            the view closes: the panel gets `height` at once
      fit:apply(chipsBottom, pageHeight, animate)  fits the panel to the chips' bottom plus the section
      fit:resized() -> boolean                     the Size changed; true when this module wrote it
      fit:released() -> boolean                    mouse up; true when it ended a resize by hand
    The ceiling is the user's: dragging the top or bottom edge sets it until the view opens again, and
    during that drag the panel is left to the hand. Any other height from outside is fitted over.
    Mutates the LIVE panel's Size and host.CanvasSize. A panel pushed by one in front (PanelPush) keeps
    the height it was pushed to.
    Cross-file: Widgets.makeResizable names the edge under a drag through W.resizingAxis(panel), and
    writes the drag's starting height on every move of a width drag.
]]

local TweenService = game:GetService("TweenService")

local PanelFit = {}
PanelFit.__index = PanelFit

function PanelFit.new(W, panel, host, metrics)
    local self = setmetatable({}, PanelFit)
    self.W = W
    self.panel = panel
    self.host = host
    self.metrics = metrics
    self.ceiling = metrics.ceiling
    -- The height this module last gave the panel, or the one a drag by hand holds it at.
    self.held = 0
    self.byHand = false
    self.tween = nil
    self.writing = false
    -- Counts the fits asked for, so one can tell that another ran inside it.
    self.asked = 0
    return self
end

function PanelFit:enter()
    self.ceiling = self.metrics.ceiling
    self.held = 0
    self.byHand = false
end

function PanelFit:_stopTween()
    local running = self.tween
    self.tween = nil
    if running then
        running:Cancel()
    end
end

function PanelFit:leave(height)
    self:_stopTween()
    self.writing = false
    self.byHand = false
    self.panel.Size = UDim2.new(0, self.panel.Size.X.Offset, 0, height)
end

-- The tallest the panel may get: down to the bottom of the screen from where it sits.
function PanelFit:_room(chipsBottom)
    local panel = self.panel
    local metrics = self.metrics
    local screenGui = panel:FindFirstAncestorOfClass("ScreenGui")
    if not screenGui then
        return math.huge
    end
    local uiScale = screenGui:FindFirstChildOfClass("UIScale")
    local scale = 1
    if uiScale then
        scale = uiScale.Scale
    end
    local top = (panel.AbsolutePosition.Y - screenGui.AbsolutePosition.Y) / scale
    local room = screenGui.AbsoluteSize.Y / scale - top - metrics.screenMargin
    return math.max(room, metrics.padding + metrics.top + chipsBottom + metrics.minPage)
end

function PanelFit:apply(chipsBottom, pageHeight, animate)
    local panel = self.panel
    local metrics = self.metrics
    local wanted = metrics.padding + metrics.top + chipsBottom + pageHeight + metrics.pageBottom
    -- Reading the screen lays the page out, and a section measured for the first time
    -- fits the panel from inside this call with its real height: that fit stands and this
    -- earlier one is dropped.
    self.asked += 1
    local asked = self.asked
    local room = self:_room(chipsBottom)
    local pushed = self.W.panelPushed(panel)
    if self.asked ~= asked then
        return
    end
    local held = pushed or self.byHand
    if not held then
        self.held = math.min(wanted, self.ceiling, room)
    end

    -- The section scrolls when the panel cannot hold it.
    local showing = self.held
    if pushed then
        showing = panel.Size.Y.Offset
    end
    local canvasHeight = 0
    if wanted - showing > 1 then
        canvasHeight = pageHeight
    end
    self.host.CanvasSize = UDim2.new(0, 0, 0, canvasHeight)
    if held then
        return
    end

    local size = UDim2.new(0, panel.Size.X.Offset, 0, self.held)
    self:_stopTween()
    self.writing = true
    if animate and panel.Visible then
        local tween = TweenService:Create(panel, self.W.deckSlide(), { Size = size })
        self.tween = tween
        tween.Completed:Connect(function()
            if self.tween ~= tween then
                return
            end
            self.tween = nil
            self.writing = false
        end)
        tween:Play()
    else
        panel.Size = size
        self.writing = false
    end
end

function PanelFit:resized()
    if self.writing then
        return true
    end
    local panel = self.panel
    local height = panel.Size.Y.Offset
    if height == self.held then
        return false
    end
    if self.W.resizingAxis(panel) == "y" then
        -- The edge under the user's hand: the panel is theirs until they let go.
        self.ceiling = height
        self.held = height
        self.byHand = true
    end
    return false
end

function PanelFit:released()
    if not self.byHand then
        return false
    end
    self.byHand = false
    return true
end

return PanelFit
