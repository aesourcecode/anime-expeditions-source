--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The QMenu "Convert from Forge" button. Converts the selection with ForgeConverter in one
    undo step, shows a toast and prints the report to Output.
    (ctx, deps), required from init.server.lua.
]]

local Log = require(script.Parent.Modules.Part.Log)

return function(ctx, deps)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local selection = ctx.Selection
    local ChangeHistoryService = ctx.ChangeHistoryService
    local ForgeConverter = deps.ForgeConverter
    local Widgets = deps.Widgets

    if not UI.ForgeConvert then
        return
    end

    Connections["ForgeConvert"] = UI.ForgeConvert.Activated:Connect(function()
        local sel = selection:Get()
        if #sel == 0 then
            Widgets.showToast("Select Forge VFX (Model or Folder) to convert.", "warn", 4)
            return
        end

        ChangeHistoryService:SetWaypoint("Part-Icles: Before Forge Convert")
        local converter = ForgeConverter(ctx)
        local converted, totalSuccess, totalApprox, totalSkipped = {}, 0, 0, 0
        local allWarnings = {}

        for _, source in ipairs(sel) do
            -- Any instance: the converter walks its descendants; nothing convertible
            -- gives a warning.
            local out, report = converter.convert(source)
            totalSuccess += report.successCount
            totalApprox += report.approxCount
            totalSkipped += report.skippedCount
            for _, w in ipairs(report.warnings) do
                table.insert(allWarnings, w)
            end
            if out then
                table.insert(converted, out)
            end
        end

        ChangeHistoryService:SetWaypoint("Part-Icles: Forge Convert")

        if #converted == 0 then
            Widgets.showToast("Nothing convertible found in selection.", "warn", 5)
            for _, w in ipairs(allWarnings) do
                Log.warn("[Part-Icles Forge Converter] " .. w)
            end
            return
        end

        selection:Set(converted)
        local msg = string.format(
            "Converted %d effect%s from %d source%s (%d approx, %d skipped). See Output for details.",
            totalSuccess,
            totalSuccess == 1 and "" or "s",
            #converted,
            #converted == 1 and "" or "s",
            totalApprox,
            totalSkipped
        )
        Widgets.showToast(msg, totalSkipped > 0 and "warn" or "info", 6)
        Log.print(
            "[Part-Icles Forge Converter] Processed "
                .. #sel
                .. " selection(s); produced "
                .. #converted
                .. " converted root(s)."
        )
        Log.print(
            string.format("  Success: %d | Approximated: %d | Skipped: %d", totalSuccess, totalApprox, totalSkipped)
        )
        for _, w in ipairs(allWarnings) do
            Log.print("  - " .. w)
        end
    end)
end
