--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsCameraShake: wires the CameraShake section. (deps) from
-- PropertyInputs/init.

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange
    local wireEmissionMode = deps.wireEmissionMode
    local wireConfigButtons = C.wireConfigButtons

    local CS = UI.CameraShake
    if not CS then
        return
    end
    local function scs()
        return ctx.selectedCameraShakes
    end

    wireEmissionMode(CS, function()
        return ctx.selectedCameraShakes
    end, "CS")
    C.cToggle(CS, "Enabled", "CS")
    C.cInput(CS, "Rate", tonumber, "CS")
    C.cInput(CS, "Lifetime", safeRange, "CS")
    C.cInput(CS, "ShakeFalloff", tonumber, "CS")
    C.cInput(CS, "Keyframes", tonumber, "CS", "TotalKeyFrames")

    for _, k in ipairs({ "ShakeAmplitude", "ShakeRotAmplitude", "ShakeFrequency", "Timescale" }) do
        C.cGraphDots(CS, k, scs, readProp, writeProp)
        C.cGraphInline(CS, k, scs, writeProp, "CS_")
    end
    wireConfigButtons(CS, function()
        return ctx.selectedCameraShakes
    end)
end
