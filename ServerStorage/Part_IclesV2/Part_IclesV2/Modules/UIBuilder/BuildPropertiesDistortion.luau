--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesDistortion - Properties panel section for Distortion, built by
-- BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesDistortion = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesDistortion.buildSection(scroll, refs)
    local dsDefs = {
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
        -- PropertyInputsDistortion shows the rows a field kind uses; PopulateDistortion
        -- reasserts it.
        {
            name = "Field",
            rows = {
                {
                    key = "FieldKind",
                    label = "Field",
                    type = "dropdown",
                    options = { "Ripple", "Wave", "Noise", "Bulge", "Pinch" },
                    default = "Ripple"
                },
                { key = "Amplitude", label = "Amplitude", type = "graph" },
                { key = "Wavelength", label = "Wavelength", type = "input", default = "1.5" },
                {
                    key = "Speed",
                    label = "Speed",
                    type = "input",
                    default = "3",
                    placeholder = "signed; negative reverses"
                },
                { key = "Direction", label = "Direction", type = "input", default = "0", placeholder = "degrees" },
                { key = "NoiseScale", label = "Noise Scale", type = "input", default = "2" },
                { key = "LensRadius", label = "Lens Radius", type = "input", default = "1.5" }
            }
        },
        {
            name = "Screen",
            rows = {
                {
                    key = "EpicenterMode",
                    label = "Epicenter",
                    type = "dropdown",
                    options = { "WorldPoint", "ScreenCenter" },
                    default = "WorldPoint"
                },
                { key = "Falloff", label = "Falloff", type = "input", default = "0", placeholder = "studs, 0=global" },
                { key = "Strength", label = "Strength", type = "input", default = "1" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                {
                    key = "Amplify",
                    label = "Amplify",
                    type = "input",
                    default = "0",
                    placeholder = "4-10 overdrive, 0=off"
                },
                { key = "AllowOverdrive", label = "Allow Overdrive", type = "toggle" },
                {
                    key = "Resolution",
                    label = "Resolution",
                    type = "input",
                    default = "24",
                    placeholder = "verts across; highest wins"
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
    refs.DistortionSection, refs.Distortion = W.buildTypeSection(scroll, "Distortions", dsDefs, 3)
    refs.DistortionSection.Visible = false
    appendEventsTo(refs.Distortion, refs.DistortionSection, "Distortion")
end

return BuildPropertiesDistortion
