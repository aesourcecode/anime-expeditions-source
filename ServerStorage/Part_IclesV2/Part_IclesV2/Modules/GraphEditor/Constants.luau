--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    GraphEditor Constants: shared sizes, tween infos and the preset curves.
]]

local UIConstants = require(script.Parent.Parent.UIBuilder.Constants)

local C = {}

-- Panel dimensions: screen pixels at 1.00x on the header slider and 100% UI scale.
C.PANEL_W = 580
C.PANEL_H = 440
C.HEADER_H = 24
-- Header scale slider range (saved as "GraphEditorScale").
C.PANEL_SCALE_MIN = 0.4
C.PANEL_SCALE_MAX = 1.9
-- The whole UI draws BASE_UI_SCALE times larger than its offsets; the panel's UIScale is
-- the slider value times this, taking that back out, so the sizes above stand as they
-- are.
C.PANEL_BASE_SCALE = 1 / UIConstants.BASE_UI_SCALE
C.PRESET_STRIP_H = 72
C.STATUS_BAR_H = 22
C.FOOTER_H = 22
C.PRESET_BAR_COLLAPSED_H = 14

C.EDITPANEL_W = 160
C.EDITPANEL_ROW_H = 22
C.EDITPANEL_GAP = 2
C.EDITPANEL_PAD = 6

C.DOT_PX = 10
C.DOT_SEL_PX = 12
C.DOT_MULTI_PX = 11
C.DOT_HOVER_PX = 13
C.SEL_RING_PX = 18
C.HANDLE_PX = 10
C.ENV_BAR_W = 14
C.ENV_BAR_SEL_W = 18
C.ENV_BAR_H = 4
C.ENV_ZERO_BAR_W = 10
C.GHOST_DOT_PX = 9

C.CURVE_PX = 2
C.GRID_ALPHA = 0.88
C.GRID_ZERO_ALPHA = 0.55
C.BEZIER_SEGS = 120
C.PREVIEW_INTERVAL = 0.05
-- Smallest handle X offset (fraction of the 0..1 time range) for a fresh bezier handle,
-- so it can be grabbed apart from its keypoint; smaller when the neighbouring gap is,
-- keeping X monotonic.
C.MIN_HANDLE_FRAC = 0.03

C.HIT_LIMIT_PX = 34
C.ENV_HIT_PX = 30
C.HANDLE_HIT_PX = 32

C.GHOST_ALPHA = 0.45
C.GHOST_LINE_ALPHA = 0.55

C.DRAW_PAD = { left = 40, right = 10, top = 8, bottom = 20 }
C.ENV_STRIPS_PER_SEG = 60
C.LINE_CLAMP_MARGIN = 0.05

C.BOX_SELECT_THRESHOLD = 0.02

C.GRID_LABEL_SIZE = 10
C.GRID_LABEL_Y_W = 36

C.ENV_ZERO_DOT_PX = 10
C.ENV_ZERO_OFFSET = 0.10

C.UNDO_LIMIT = 50
C.SLOPE_THRESHOLD = 0.001
C.DOUBLE_CLICK_TIME = 0.35
-- Engine limit: NumberSequence and ColorSequence constructors throw above 20 keypoints.
C.MAX_KEYPOINTS = 20

C.PRESET_THUMB_W = 44
C.PRESET_THUMB_H = 46
C.PRESET_GAP = 3

C.ACTION_FADE_TWEEN = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

-- Presets: kps entries are {time, value} plus hOutX / hOutY / hInX / hInY, bezier handle
-- offsets relative to the keypoint. Rendering's preset loader maps them to handleOutX /
-- handleInX ...

C.PRESETS = {
    -- Linear (handles off)
    { name = "Linear", handles = false, kps = { { 0, 0 }, { 1, 1 } } },
    { name = "Ramp Down", handles = false, kps = { { 0, 1 }, { 1, 0 } } },
    { name = "Constant", handles = false, kps = { { 0, 1 }, { 1, 1 } } },
    { name = "Bell", handles = false, kps = { { 0, 0 }, { 0.25, 0.65 }, { 0.5, 1 }, { 0.75, 0.65 }, { 1, 0 } } },
    { name = "Inv Bell", handles = false, kps = { { 0, 1 }, { 0.25, 0.35 }, { 0.5, 0 }, { 0.75, 0.35 }, { 1, 1 } } },
    { name = "Step", handles = false, kps = { { 0, 0 }, { 0.499, 0 }, { 0.5, 1 }, { 1, 1 } } },
    {
        name = "Bounce",
        handles = false,
        kps = {
            { 0, 0 },
            { 0.2, 0.8 },
            { 0.35, 0 },
            { 0.55, 0.6 },
            { 0.7, 0 },
            {
                0.85,
                0.3
            },
            {
                1,
                0
            }
        }
    },

    -- Bezier: Sine
    {
        name = "InSine",
        handles = true,
        kps = { { 0, 0, hOutX = 0.47, hOutY = 0 }, { 1, 1, hInX = -0.16, hInY = -0.16 } }
    },
    {
        name = "OutSine",
        handles = true,
        kps = { { 0, 0, hOutX = 0.16, hOutY = 0.16 }, { 1, 1, hInX = -0.47, hInY = 0 } }
    },
    {
        name = "InOutSine",
        handles = true,
        kps = { { 0, 0, hOutX = 0.45, hOutY = 0 }, { 1, 1, hInX = -0.45, hInY = 0 } }
    },

    -- Quad
    {
        name = "InQuad",
        handles = true,
        kps = { { 0, 0, hOutX = 0.55, hOutY = 0 }, { 1, 1, hInX = -0.2, hInY = -0.2 } }
    },
    {
        name = "OutQuad",
        handles = true,
        kps = { { 0, 0, hOutX = 0.2, hOutY = 0.2 }, { 1, 1, hInX = -0.55, hInY = 0 } }
    },
    {
        name = "InOutQuad",
        handles = true,
        kps = { { 0, 0, hOutX = 0.45, hOutY = 0 }, { 1, 1, hInX = -0.45, hInY = 0 } }
    },

    -- Cubic
    {
        name = "InCubic",
        handles = true,
        kps = { { 0, 0, hOutX = 0.55, hOutY = 0 }, { 1, 1, hInX = -0.1, hInY = -0.33 } }
    },
    {
        name = "OutCubic",
        handles = true,
        kps = { { 0, 0, hOutX = 0.1, hOutY = 0.33 }, { 1, 1, hInX = -0.55, hInY = 0 } }
    },
    {
        name = "InOutCubic",
        handles = true,
        kps = { { 0, 0, hOutX = 0.65, hOutY = 0 }, { 1, 1, hInX = -0.65, hInY = 0 } }
    },

    -- Expo
    {
        name = "InExpo",
        handles = true,
        kps = { { 0, 0, hOutX = 0.7, hOutY = 0 }, { 1, 1, hInX = -0.05, hInY = -0.4 } }
    },
    {
        name = "OutExpo",
        handles = true,
        kps = { { 0, 0, hOutX = 0.05, hOutY = 0.4 }, { 1, 1, hInX = -0.7, hInY = 0 } }
    },
    { name = "InOutExpo", handles = true, kps = { { 0, 0, hOutX = 0.7, hOutY = 0 }, { 1, 1, hInX = -0.7, hInY = 0 } } },

    -- Smooth
    {
        name = "Smooth",
        handles = true,
        kps = { { 0, 0, hOutX = 0.33, hOutY = 0.33 }, { 1, 1, hInX = -0.33, hInY = -0.33 } }
    }
}

return table.freeze(C)
