--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildPlot: the graph editor's plot: its frame, axis, line, keypoint and ghost layers, the hover
    tooltip, the box-select rectangle and the action toast. Both views build their plot here.
      buildPlot(panel, T, track, place) -> refs
        track: { blob, stroke, color }  theme-ref registration functions of the view
        place: { position, size, sunken, bleed, header, rightPad }
          sunken    an opaque plot in the theme's Sunken colour
          bleed     how far outside their rectangle the curve and keypoint layers clip, so points
                    on the edge of the range draw whole
          header    height of a band along the top for the view to fill (refs.plotHeader)
          rightPad  room right of the curve in place of Constants.DRAW_PAD.right
    refs.plotSurface carries the background and outline: the plot, or the frame around band and plot.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)

local DRAW_PAD = C.DRAW_PAD

local function buildPlot(panel, T, track, place)
    local trackBlob, trackStroke, trackColor = track.blob, track.stroke, track.color

    local gf = Instance.new("Frame")
    gf.Name = "GF"
    gf.BorderSizePixel = 0
    gf.ClipsDescendants = true
    gf.Active = true
    gf.ZIndex = 2

    local surface = gf
    local header = nil
    if place.header then
        surface = Instance.new("Frame")
        surface.Name = "Plot"
        surface.BorderSizePixel = 0
        surface.ZIndex = 2

        header = Instance.new("Frame")
        header.Name = "Header"
        header.BackgroundTransparency = 1
        header.Size = UDim2.new(1, 0, 0, place.header)
        header.ZIndex = 3
        header.Parent = surface

        gf.BackgroundTransparency = 1
        gf.Position = UDim2.new(0, 0, 0, place.header)
        gf.Size = UDim2.new(1, 0, 1, -place.header)
        gf.Parent = surface
    end

    surface.BackgroundColor3 = T.GraphBg or Color3.fromRGB(16, 10, 5)
    trackColor(surface, "BackgroundColor3", "GraphBg")
    surface.BackgroundTransparency = 0.15
    if place.sunken then
        -- The plot is the one sunken surface of the panel.
        surface.BackgroundColor3 = T.GraphBg or T.Sunken or surface.BackgroundColor3
        surface.BackgroundTransparency = 0
    end
    surface.Size = place.size
    surface.Position = place.position
    surface.Parent = panel
    U.ac(surface, UDim.new(0, 4))
    trackStroke(U.addStroke(surface, T))

    local axisLayer = Instance.new("Frame")
    axisLayer.Name = "Axis"
    axisLayer.BackgroundTransparency = 1
    axisLayer.Size = UDim2.new(1, 0, 1, 0)
    axisLayer.ZIndex = 2
    axisLayer.ClipsDescendants = true
    axisLayer.Parent = gf

    local layerPos = UDim2.new(0, DRAW_PAD.left, 0, DRAW_PAD.top)
    local padRight = place.rightPad or DRAW_PAD.right
    local layerSz = UDim2.new(1, -(DRAW_PAD.left + padRight), 1, -(DRAW_PAD.top + DRAW_PAD.bottom))

    local lineLayer = Instance.new("Frame")
    lineLayer.Name = "Lines"
    lineLayer.BackgroundTransparency = 1
    lineLayer.ClipsDescendants = true
    lineLayer.Position = layerPos
    lineLayer.Size = layerSz
    lineLayer.ZIndex = 3
    lineLayer.Parent = gf

    -- `da` holds dots, handles and envelope stems, clipped to the drawing area so dragged
    -- ones stop at the edge; ghost stays unclipped for the tooltip.
    local da = Instance.new("Frame")
    da.Name = "DA"
    da.BackgroundTransparency = 1
    da.ClipsDescendants = true
    da.Position = layerPos
    da.Size = layerSz
    da.ZIndex = 4
    da.Parent = gf

    -- The layers keep their exact rectangle (the mixins measure the plot from it); only
    -- the clipping moves outward, to a parent of each.
    local function clipWithBleed(layer, bleed)
        local clip = Instance.new("Frame")
        clip.Name = layer.Name .. "Clip"
        clip.BackgroundTransparency = 1
        clip.ClipsDescendants = true
        clip.Position = layerPos - UDim2.fromOffset(bleed, bleed)
        clip.Size = layerSz + UDim2.fromOffset(bleed * 2, bleed * 2)
        clip.ZIndex = layer.ZIndex
        clip.Parent = gf
        layer.ClipsDescendants = false
        layer.Position = UDim2.fromOffset(bleed, bleed)
        layer.Size = UDim2.new(1, -bleed * 2, 1, -bleed * 2)
        layer.Parent = clip
    end
    if place.bleed then
        clipWithBleed(lineLayer, place.bleed)
        clipWithBleed(da, place.bleed)
    end

    local ghost = Instance.new("Frame")
    ghost.Name = "Ghost"
    ghost.BackgroundTransparency = 1
    ghost.ClipsDescendants = false
    ghost.Position = layerPos
    ghost.Size = layerSz
    ghost.ZIndex = 5
    ghost.Parent = gf

    local boxRect = Instance.new("Frame")
    boxRect.Name = "BoxSel"
    boxRect.BackgroundColor3 = T.Gold
    boxRect.BackgroundTransparency = 0.85
    boxRect.BorderSizePixel = 0
    boxRect.Visible = false
    boxRect.ZIndex = 6
    boxRect.Parent = ghost
    trackColor(boxRect, "BackgroundColor3", "Gold")
    local boxStroke = Instance.new("UIStroke", boxRect)
    boxStroke.Color = T.Gold
    boxStroke.Transparency = 0.5
    boxStroke.Thickness = 1
    trackColor(boxStroke, "Color", "Gold")

    -- On the unclipped ghost layer, so the readout above a top keypoint is not cut off.
    local tooltip = Instance.new("Frame")
    tooltip.Name = "Tooltip"
    tooltip.BackgroundColor3 = T.BlobBg
    tooltip.BackgroundTransparency = T.BlobAlpha
    trackBlob(tooltip)
    tooltip.BorderSizePixel = 0
    tooltip.Size = UDim2.new(0, 180, 0, 16)
    tooltip.Visible = false
    tooltip.ZIndex = 10
    tooltip.Active = false
    tooltip.AnchorPoint = Vector2.new(0.5, 1)
    tooltip.Parent = ghost
    U.ac(tooltip, UDim.new(0, 3))
    trackBlob(tooltip)
    local tipLabel = Instance.new("TextLabel")
    tipLabel.BackgroundTransparency = 1
    tipLabel.Text = ""
    tipLabel.TextColor3 = T.BrightGold
    tipLabel.Font = T.Font
    tipLabel.TextSize = 8
    tipLabel.Size = UDim2.new(1, -4, 1, 0)
    tipLabel.Position = UDim2.new(0, 2, 0, 0)
    tipLabel.TextXAlignment = Enum.TextXAlignment.Center
    tipLabel.ZIndex = 11
    tipLabel.Parent = tooltip
    trackColor(tipLabel, "TextColor3", "BrightGold")

    -- Ghost instances, built once.
    local ghostDot = Instance.new("Frame")
    ghostDot.Name = "GDot"
    ghostDot.BackgroundTransparency = 1
    ghostDot.AnchorPoint = Vector2.new(0.5, 0.5)
    ghostDot.Size = UDim2.new(0, C.GHOST_DOT_PX, 0, C.GHOST_DOT_PX)
    ghostDot.Visible = false
    ghostDot.ZIndex = 6
    ghostDot.Parent = ghost
    Instance.new("UICorner", ghostDot).CornerRadius = UDim.new(0, math.ceil(C.GHOST_DOT_PX / 2))
    local gs = Instance.new("UIStroke", ghostDot)
    gs.Color = T.Gold
    gs.Transparency = C.GHOST_ALPHA
    gs.Thickness = 1.5
    gs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    trackColor(gs, "Color", "Gold")

    local ghostLineL = Instance.new("Frame")
    ghostLineL.Name = "GL"
    ghostLineL.BackgroundColor3 = T.MutedGold
    ghostLineL.BackgroundTransparency = C.GHOST_LINE_ALPHA
    ghostLineL.BorderSizePixel = 0
    ghostLineL.AnchorPoint = Vector2.new(0.5, 0.5)
    ghostLineL.Visible = false
    ghostLineL.ZIndex = 2
    ghostLineL.Parent = ghost
    trackColor(ghostLineL, "BackgroundColor3", "MutedGold")

    local ghostLineR = Instance.new("Frame")
    ghostLineR.Name = "GR"
    ghostLineR.BackgroundColor3 = T.MutedGold
    ghostLineR.BackgroundTransparency = C.GHOST_LINE_ALPHA
    ghostLineR.BorderSizePixel = 0
    ghostLineR.AnchorPoint = Vector2.new(0.5, 0.5)
    ghostLineR.Visible = false
    ghostLineR.ZIndex = 2
    ghostLineR.Parent = ghost
    trackColor(ghostLineR, "BackgroundColor3", "MutedGold")

    local actionLabel = Instance.new("TextLabel")
    actionLabel.Name = "ActionPopup"
    actionLabel.BackgroundTransparency = 1
    actionLabel.BorderSizePixel = 0
    actionLabel.Text = ""
    actionLabel.TextColor3 = T.BrightGold
    trackColor(actionLabel, "TextColor3", "BrightGold")
    actionLabel.Font = T.Font
    actionLabel.TextSize = 9
    actionLabel.Size = UDim2.new(0, 200, 0, 14)
    actionLabel.AnchorPoint = Vector2.new(1, 0)
    actionLabel.Position = UDim2.new(1, -4, 0, 4)
    actionLabel.TextXAlignment = Enum.TextXAlignment.Right
    actionLabel.ZIndex = 10
    actionLabel.Visible = false
    actionLabel.Parent = da

    return {
        graphFrame = gf,
        plotSurface = surface,
        plotHeader = header,
        axisLayer = axisLayer,
        lineLayer = lineLayer,
        drawArea = da,
        ghostFrame = ghost,
        ghostDot = ghostDot,
        ghostLineL = ghostLineL,
        ghostLineR = ghostLineR,
        actionLabel = actionLabel,
        boxRect = boxRect,
        tooltip = tooltip,
        tipLabel = tipLabel
    }
end

return buildPlot
