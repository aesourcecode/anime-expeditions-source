--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesCameraShake - Properties panel section for CameraShake, built by
-- BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesCameraShake = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesCameraShake.buildSection(scroll, refs)
    local csDefs = {
        {
            name = "Emission",
            rows = {
                {
                    key = "EmissionMode",
                    label = "Mode",
                    type = "dropdown",
                    options = { "Emit", "Animate" },
                    default = "Emit"
                },
                { key = "AnimateLoop", label = "Loop", type = "toggle" },
                { key = "Enabled", label = "Enabled", type = "toggle" },
                {
                    key = "EmitMode",
                    label = "Type",
                    type = "dropdown",
                    options = { "Auto", "Burst" },
                    default = "Auto"
                },
                { key = "Rate", label = "Rate", type = "input", default = "10" },
                {
                    key = "Lifetime",
                    label = "Lifetime",
                    type = "input",
                    default = "0.5, 0.5",
                    placeholder = "min, max"
                },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        -- Amplitudes are envelopes over life; noise spans about ±0.5, so the peak offset
        -- is about half.
        {
            name = "Shake",
            rows = {
                { key = "ShakeAmplitude", label = "Amplitude", type = "graph" },
                { key = "ShakeRotAmplitude", label = "Rot. Amplitude", type = "graph" },
                { key = "ShakeFrequency", label = "Frequency", type = "graph" },
                {
                    key = "ShakeFalloff",
                    label = "Falloff",
                    type = "input",
                    default = "0",
                    placeholder = "studs, 0=global"
                }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "Keyframes", label = "Anim. Steps", type = "input", default = "100" }
            }
        }
    }
    refs.CameraShakeSection, refs.CameraShake = W.buildTypeSection(scroll, "Camera Shakes", csDefs, 3)
    refs.CameraShakeSection.Visible = false
    appendEventsTo(refs.CameraShake, refs.CameraShakeSection, "CameraShake")
end

return BuildPropertiesCameraShake
