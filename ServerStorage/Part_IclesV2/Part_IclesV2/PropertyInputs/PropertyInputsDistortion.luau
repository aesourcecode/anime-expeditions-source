--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsDistortion: wires the Distortion section. (deps) from
-- PropertyInputs/init.

-- The rows each FieldKind shows; PopulateDistortion applies the same on a fill.
local ROW_GATES = {
    Wavelength = { Ripple = true, Wave = true },
    Speed = { Ripple = true, Wave = true, Noise = true },
    Direction = { Wave = true, Noise = true },
    NoiseScale = { Noise = true },
    LensRadius = { Bulge = true, Pinch = true }
}

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange
    local wireEmissionMode = deps.wireEmissionMode
    local wireConfigButtons = C.wireConfigButtons

    local DS = UI.Distortion
    if not DS then
        return
    end
    local function sds()
        return ctx.selectedDistortions
    end

    wireEmissionMode(DS, function()
        return ctx.selectedDistortions
    end, "DS")
    C.cToggle(DS, "Enabled", "DS")
    C.cToggle(DS, "AllowOverdrive", "DS")
    C.cInput(DS, "Rate", tonumber, "DS")
    C.cInput(DS, "Lifetime", safeRange, "DS")
    C.cInput(DS, "Wavelength", tonumber, "DS")
    C.cInput(DS, "Speed", tonumber, "DS")
    C.cInput(DS, "Direction", tonumber, "DS")
    C.cInput(DS, "NoiseScale", tonumber, "DS")
    C.cInput(DS, "LensRadius", tonumber, "DS")
    C.cInput(DS, "Falloff", tonumber, "DS")
    C.cInput(DS, "Strength", tonumber, "DS")
    C.cInput(DS, "Amplify", tonumber, "DS")
    C.cInput(DS, "Resolution", tonumber, "DS")
    C.cInput(DS, "Keyframes", tonumber, "DS", "TotalKeyFrames")

    if DS.FieldKind and DS.FieldKind.setOnChanged then
        DS.FieldKind.setOnChanged(function()
            local items = { table.unpack(ctx.selectedDistortions) }
            task.defer(function()
                local text = DS.FieldKind.dropdown.Text
                if
                    not (text == "Ripple" or text == "Wave" or text == "Noise" or text == "Bulge" or text == "Pinch")
                then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set FieldKind")
                for _, item in ipairs(items) do
                    writeProp(item, "FieldKind", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set FieldKind")
                for key, kinds in pairs(ROW_GATES) do
                    if DS[key] and DS[key].row then
                        DS[key].row.Visible = kinds[text] == true
                    end
                end
            end)
        end)
    end

    -- No rows to gate: Falloff applies in both.
    if DS.EpicenterMode and DS.EpicenterMode.setOnChanged then
        DS.EpicenterMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedDistortions) }
            task.defer(function()
                local text = DS.EpicenterMode.dropdown.Text
                if text ~= "WorldPoint" and text ~= "ScreenCenter" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set EpicenterMode")
                for _, item in ipairs(items) do
                    writeProp(item, "EpicenterMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set EpicenterMode")
            end)
        end)
    end

    for _, k in ipairs({ "Amplitude", "Transparency", "Timescale" }) do
        C.cGraphDots(DS, k, sds, readProp, writeProp)
        C.cGraphInline(DS, k, sds, writeProp, "DS_")
    end
    wireConfigButtons(DS, function()
        return ctx.selectedDistortions
    end)
end
