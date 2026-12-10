--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Motion  -  the plugin UI's tween timings from the theme: speed, easing and reduced motion. Asked
    at each tween, so a theme change applies to the next one.
      Motion.reduced() -> whether motion is left out: the theme's `motion.reduce` or the viewer's
                          Roblox setting (GuiService.ReducedMotionEnabled)
      Motion.seconds(seconds) -> a duration at the theme's speed (`motion.speed` %), 0 when reduced
      Motion.info(seconds, style, direction) -> a TweenInfo in the theme's easing (`motion.easing`)
                          where it names one, else the caller's style
    A message shown for a time (the graph editor's action note) is not motion and keeps its own.
]]

local GuiService = game:GetService("GuiService")

local C = require(script.Parent.Constants)
local ThemeSchema = require(script.Parent.ThemeSchema)
local T = C.T

local Motion = {}

function Motion.reduced()
    if ThemeSchema.value(T.Doc, "motion.reduce") then
        return true
    end
    -- ReducedMotionEnabled is hidden and capability-gated: where it cannot be read,
    -- motion plays.
    local ok, reduced = pcall(function()
        return GuiService.ReducedMotionEnabled
    end)
    return ok and reduced == true
end

function Motion.seconds(seconds)
    if Motion.reduced() then
        return 0
    end
    return seconds * 100 / ThemeSchema.value(T.Doc, "motion.speed")
end

function Motion.info(seconds, style, direction)
    local easing = ThemeSchema.value(T.Doc, "motion.easing")
    -- ThemeSchema keeps `easing` to its choices, each an Enum.EasingStyle name but
    -- "Default".
    if easing ~= "Default" then
        style = Enum.EasingStyle[easing]
    end
    return TweenInfo.new(Motion.seconds(seconds), style, direction)
end

return Motion
