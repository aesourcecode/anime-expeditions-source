--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- BuildPropertiesBeamNative - property-panel section for BeamNative (directAccess plain
-- Beam).

local W = require(script.Parent.Widgets)
local BuildPropertiesBeamNative = {}

-- Hidden until SelectionHandler shows it for a BeamNative selection.
function BuildPropertiesBeamNative.buildSection(scroll, refs, order)
    local beamNativeDefs = {
        {
            name = "Emission",
            rows = {
                { key = "Enabled", label = "Enabled", type = "toggle" }
            }
        },
        {
            name = "Shape",
            rows = {
                {
                    key = "Attachment0",
                    label = "Attachment 0",
                    type = "path",
                    config = { kind = "instance-picker", directProperty = "Attachment0", validate = "Attachment" }
                },
                {
                    key = "Attachment1",
                    label = "Attachment 1",
                    type = "path",
                    config = { kind = "instance-picker", directProperty = "Attachment1", validate = "Attachment" }
                },
                { key = "Width0", label = "Width 0", type = "input", default = "1" },
                { key = "Width1", label = "Width 1", type = "input", default = "1" },
                { key = "CurveSize0", label = "CurveSize 0", type = "input", default = "0" },
                { key = "CurveSize1", label = "CurveSize 1", type = "input", default = "0" },
                { key = "Segments", label = "Segments", type = "input", default = "10" },
                { key = "FaceCamera", label = "FaceCamera", type = "toggle" }
            }
        },
        {
            name = "Appearance",
            rows = {
                { key = "Color", label = "Color", type = "color" },
                { key = "Brightness", label = "Brightness", type = "input", default = "1" },
                { key = "Transparency", label = "Transparency", type = "graph" },
                { key = "LightEmission", label = "Light Emission", type = "input", default = "0" },
                { key = "LightInfluence", label = "Light Influence", type = "input", default = "0" },
                { key = "ZOffset", label = "ZOffset", type = "input", default = "0" }
            }
        },
        {
            name = "Texture",
            rows = {
                {
                    key = "Texture",
                    label = "Texture",
                    type = "input",
                    default = "",
                    placeholder = "rbxassetid:// or ID"
                },
                { key = "TextureLength", label = "Tex. Length", type = "input", default = "1" },
                { key = "TextureSpeed", label = "Tex. Speed", type = "input", default = "1" },
                {
                    key = "TextureMode",
                    label = "Tex. Mode",
                    type = "dropdown",
                    options = { "Stretch", "Wrap", "Static" },
                    default = "Stretch"
                }
            }
        },
        {
            name = "Advanced",
            collapsed = true,
            rows = {
                { key = "PreloadTexture", label = "Preload Texture", type = "toggle" }
            }
        }
    }
    refs.BeamNativeSection, refs.BeamNative = W.buildTypeSection(scroll, "BeamNatives", beamNativeDefs, order or 3)
    refs.BeamNativeSection.Visible = false
end

return BuildPropertiesBeamNative
