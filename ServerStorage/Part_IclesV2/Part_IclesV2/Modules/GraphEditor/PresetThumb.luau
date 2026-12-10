--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PresetThumb  -  draws one preset's curve as short line segments inside a frame.
      PresetThumb.draw(parent, preset, width, height, T, trackColor, zIndex, inset)
        width, height: the frame's size in offsets; segment lengths are fixed for it.
        trackColor(line, "BackgroundColor3", "Gold") registers each segment for theme changes.
        inset: { Left, Width, Top, Height } as shares of the frame, the box the curve is drawn
        in. Default: a small margin and the upper 75%, which leaves the bottom for a name label.
]]

local U = require(script.Parent.Util)

local STRIP_INSET = { Left = 0.06, Width = 0.88, Top = 0.05, Height = 0.7 }

local PresetThumb = {}

function PresetThumb.draw(parent, preset, width, height, T, trackColor, zIndex, inset)
    inset = inset or STRIP_INSET
    if preset.handles then
        -- Bezier presets: the cubic sampled at sampleCount + 1 points; the margins keep
        -- the curve off the thumb's rounded corners.
        local kpData = preset.kps
        local p0t, p0v = kpData[1][1], kpData[1][2]
        local p1t, p1v = kpData[2][1], kpData[2][2]
        local hOutX = kpData[1].hOutX or 0
        local hOutY = kpData[1].hOutY or 0
        local hInX = kpData[2].hInX or 0
        local hInY = kpData[2].hInY or 0
        local sampleCount = 16
        local prevNx, prevNy
        for si = 0, sampleCount do
            local st = si / sampleCount
            local ct = U.cubicBez(st, p0t, p0t + hOutX, p1t + hInX, p1t)
            local cv = U.cubicBez(st, p0v, p0v + hOutY, p1v + hInY, p1v)
            local snx = inset.Left + ct * inset.Width
            local sny = inset.Top + (1 - cv) * inset.Height
            if prevNx then
                local line = U.drawLineStatic(parent, prevNx, prevNy, snx, sny, T.Gold, 1.5, 0.2, width, height, 1)
                if line then
                    line.ZIndex = zIndex
                    trackColor(line, "BackgroundColor3", "Gold")
                end
            end
            prevNx, prevNy = snx, sny
        end
    else
        for j = 1, #preset.kps - 1 do
            local k1t, k1v = preset.kps[j][1], preset.kps[j][2]
            local k2t, k2v = preset.kps[j + 1][1], preset.kps[j + 1][2]
            local subSegs = 8
            for si = 0, subSegs - 1 do
                local a1, a2 = si / subSegs, (si + 1) / subSegs
                local nx1 = inset.Left + (k1t + (k2t - k1t) * a1) * inset.Width
                local ny1 = inset.Top + (1 - (k1v + (k2v - k1v) * a1)) * inset.Height
                local nx2 = inset.Left + (k1t + (k2t - k1t) * a2) * inset.Width
                local ny2 = inset.Top + (1 - (k1v + (k2v - k1v) * a2)) * inset.Height
                local line = U.drawLineStatic(parent, nx1, ny1, nx2, ny2, T.Gold, 1.5, 0.2, width, height, 1)
                if line then
                    line.ZIndex = zIndex
                    trackColor(line, "BackgroundColor3", "Gold")
                end
            end
        end
    end
end

return PresetThumb
