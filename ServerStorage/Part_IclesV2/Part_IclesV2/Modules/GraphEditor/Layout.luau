--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Layout: sizes and positions of the regions of the graph editor's Classic view (ViewClassic).
      Layout.CLASSIC                    the region sizes
      Layout.stripY(L)                  top of the preset bar
      Layout.graphY(L, presetsOpen)     top of the plot
      Layout.graphH(L, presetsOpen)     height of the plot
      Layout.statusY(L), Layout.footerY(L)
    BuildUI, BuildUIControls, ViewClassic and EditMode (_positionEditPanel) all place regions from this
    table, so they stay in step. ViewCompact anchors its regions and needs none.
]]

local C = require(script.Parent.Constants)

local Layout = {}

-- side / top / bottom: panel margins. gap: space between regions. presetCollapsedH is
-- also the height of the preset bar's own title row.
Layout.CLASSIC = table.freeze({
    panelW = C.PANEL_W,
    panelH = C.PANEL_H,
    side = 6,
    top = 4,
    bottom = 4,
    gap = 4,
    headerH = C.HEADER_H,
    headerGap = 2,
    buttonY = 3,
    buttonH = 18,
    presetH = C.PRESET_STRIP_H,
    presetCollapsedH = C.PRESET_BAR_COLLAPSED_H,
    presetsOpen = false,
    statusH = C.STATUS_BAR_H,
    footerH = C.FOOTER_H
})

function Layout.stripY(L)
    return L.top + L.headerH + L.headerGap
end

function Layout.graphY(L, presetsOpen)
    local stripH = presetsOpen and L.presetH or L.presetCollapsedH
    return Layout.stripY(L) + stripH + L.gap
end

function Layout.footerY(L)
    return L.panelH - L.footerH - L.bottom
end

function Layout.statusY(L)
    return Layout.footerY(L) - L.gap - L.statusH
end

function Layout.graphH(L, presetsOpen)
    return Layout.statusY(L) - L.gap - Layout.graphY(L, presetsOpen)
end

return Layout
