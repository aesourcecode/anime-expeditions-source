--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsContainer: wires the Container section. (deps) from PropertyInputs/init.

local GRAPH_KEYS = {
    "DriveRate",
    "DriveScale",
    "DriveTimescale",
    "DriveBrightness",
    "DriveLightInfluence",
    "DriveLightEmission",
    "DriveTransparency"
}
-- TypeDataContainer.MODES and COLOR_MODES, as the two dropdowns list them.
local MODES = { Absolute = true, Relative = true, ["Relative Lifetime"] = true, ["Relative Span"] = true }
local COLOR_MODES = { Recolor = true, Colorize = true, Shift = true, Tint = true }
-- TypeDataContainer.APPLY_KINDS, as the "Apply to" popup names them: short, four fit a
-- row.
local KIND_LABELS = {
    Emitter = "Emitters",
    Mesh = "Meshes",
    Beam = "Beams",
    Trail = "Trails",
    Reactor = "Reactors",
    Part = "Parts",
    Effect = "Effects"
}
local CONFIG_NAME = "PartIcleProperties"

-- The kinds listed in a row's Skip attribute, as { [kind] = true }.
local function skippedKinds(item, rowKey)
    local skipped = {}
    local config = item:FindFirstChild(CONFIG_NAME)
    local text = config and config:GetAttribute(rowKey .. "Skip")
    if type(text) == "string" then
        for kind in string.gmatch(text, "[^,%s]+") do
            skipped[kind] = true
        end
    end
    return skipped
end

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange

    local CT = UI.Container
    if not CT then
        return
    end
    local function selectedContainers()
        return ctx.selectedContainers
    end

    C.cInput(CT, "Rate", tonumber, "CT")
    C.cInput(CT, "Lifetime", safeRange, "CT")
    C.cToggle(CT, "Enabled", "CT")

    local function wireStringDropdown(ref, key, allowed)
        if not ref or not ref.setOnChanged then
            return
        end
        ref.setOnChanged(function()
            local items = { table.unpack(ctx.selectedContainers) }
            task.defer(function()
                local text = ref.dropdown.Text
                if not allowed[text] then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Container " .. key)
                for _, item in ipairs(items) do
                    writeProp(item, key, text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Container " .. key)
            end)
        end)
    end
    wireStringDropdown(CT.Mode, "Mode", MODES)
    wireStringDropdown(CT.ColorMode, "ColorMode", COLOR_MODES)

    for _, key in ipairs(GRAPH_KEYS) do
        C.cGraphDots(CT, key, selectedContainers, readProp, writeProp)
        C.cGraphInline(CT, key, selectedContainers, writeProp, "CT_")
    end
    -- One row, X and Y pills, stored as DriveSpreadX / DriveSpreadY.
    deps.wireAxisGraphSelect(CT, "DriveSpread", selectedContainers, "CT")
    C.cColorDots(CT, "DriveColor", selectedContainers, readProp, writeProp)
    C.cColorInline(CT, "DriveColor", selectedContainers, writeProp, "CT_")
    C.cColorSwatch(CT, "DriveColor", selectedContainers, readProp, writeProp)

    -- A row's asterisk: "Apply to" for the Drive rows (<row>Skip lists the kinds left
    -- out, read by GetDataRig.readContainer), the shared config popups for the rest.
    local function wireApplyTo(rowKey, ref)
        ref.configBtn.Activated:Connect(function()
            local items = { table.unpack(ctx.selectedContainers) }
            local panel = ctx.configPanel
            if #items == 0 or not panel or not panel.openApplyPanel then
                return
            end
            local skipped = skippedKinds(items[1], rowKey)
            local kinds = {}
            local applies = {}
            for _, kind in ipairs(ref.configKind.kinds) do
                table.insert(kinds, { key = kind, label = KIND_LABELS[kind] or kind })
                applies[kind] = not skipped[kind]
            end
            panel.openApplyPanel({
                title = "Apply to",
                context = rowKey,
                kinds = kinds,
                applies = applies,
                onSet = function(chosen)
                    local left = {}
                    for _, kind in ipairs(ref.configKind.kinds) do
                        if chosen[kind] == false then
                            table.insert(left, kind)
                        end
                    end
                    local stored = nil
                    if #left > 0 then
                        stored = table.concat(left, ",")
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Apply To")
                    for _, item in ipairs(items) do
                        local config = item:FindFirstChild(CONFIG_NAME)
                        if config then
                            config:SetAttribute(rowKey .. "Skip", stored)
                        end
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set Apply To")
                    ref.configBtn.Text = stored and "-" or "*"
                end
            })
        end)
    end
    for key, ref in pairs(CT) do
        if type(ref) == "table" and ref.configBtn then
            if type(ref.configKind) == "table" and ref.configKind.kind == "apply-to" then
                wireApplyTo(key, ref)
            else
                C.cConfigButton(ref, selectedContainers, key)
            end
        end
    end
end
