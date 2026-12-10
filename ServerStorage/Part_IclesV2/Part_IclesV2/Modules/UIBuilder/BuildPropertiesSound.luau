--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesSound - Properties panel section for Sound, built by BuildProperties.

local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local BuildPropertiesSound = {}

local function appendEventsTo(typeRefs, section, typeName)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, 100)
end

function BuildPropertiesSound.buildSection(scroll, refs)
    local sndDefs = {
        {
            name = "Emission",
            rows = {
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
                    default = "0, 0",
                    placeholder = "min, max (0 = clip length)"
                },
                {
                    key = "StartOffset",
                    label = "Start At",
                    type = "input",
                    default = "0",
                    placeholder = "seconds into the clip"
                },
                { key = "Looped", label = "Looped", type = "toggle" },
                { key = "Local2D", label = "2D (local)", type = "toggle" },
                { key = "Timescale", label = "Timescale", type = "graph" }
            }
        },
        {
            name = "Sound",
            rows = {
                { key = "Volume", label = "Volume", type = "graph" },
                { key = "PlaybackSpeed", label = "Speed", type = "graph" },
                { key = "RollOffMin", label = "Roll-off Min", type = "input", default = "10", placeholder = "studs" },
                {
                    key = "RollOffMax",
                    label = "Roll-off Max",
                    type = "input",
                    default = "10000",
                    placeholder = "studs"
                }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "Keyframes", label = "Anim. Steps", type = "input", default = "100" },
                {
                    key = "EmitParent",
                    label = "Emit Into",
                    type = "path",
                    config = { kind = "instance-picker", objectValue = "EmitParent", acceptAnyInstance = true }
                }
            }
        }
    }
    refs.SoundSection, refs.Sound = W.buildTypeSection(scroll, "Sounds", sndDefs, 3)
    refs.SoundSection.Visible = false
    appendEventsTo(refs.Sound, refs.SoundSection, "Sound")
end

return BuildPropertiesSound
