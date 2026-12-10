--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsSound: wires the Sound section. (deps) from PropertyInputs/init.

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange
    local wireConfigButtons = C.wireConfigButtons

    local SND = UI.Sound
    if not SND then
        return
    end
    local function ssnd()
        return ctx.selectedSounds
    end

    C.cToggle(SND, "Enabled", "Snd")
    C.cToggle(SND, "Looped", "Snd")
    C.cToggle(SND, "Local2D", "Snd")
    C.cInput(SND, "Rate", tonumber, "Snd")
    C.cInput(SND, "Lifetime", safeRange, "Snd")
    C.cInput(SND, "StartOffset", tonumber, "Snd")
    C.cInput(SND, "RollOffMin", tonumber, "Snd")
    C.cInput(SND, "RollOffMax", tonumber, "Snd")
    C.cInput(SND, "Keyframes", tonumber, "Snd", "TotalKeyFrames")

    for _, k in ipairs({ "Volume", "PlaybackSpeed", "Timescale" }) do
        C.cGraphDots(SND, k, ssnd, readProp, writeProp)
        C.cGraphInline(SND, k, ssnd, writeProp, "Snd_")
    end
    wireConfigButtons(SND, function()
        return ctx.selectedSounds
    end)
end
