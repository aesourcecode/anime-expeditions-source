--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RandomizerBootstrap  -  Randomizer wiring entry point

    attach(deps) -> wiring: builds the state machine (kept on ctx.RandomizerWiring) and wires the
    toolbar toggle and the panel's Roll, Apply, Cancel and header X buttons.
    Every close path (Cancel, header X) goes through wiring.cancel(), which restores the preview.
    deps: ctx, UI, Connections, Randomizer (this barrel), PropertyCatalog, QOL, TypeRegistry,
    ChangeHistoryService, ToolPanels, Widgets, Theme.
]]

local Bootstrap = {}

function Bootstrap.attach(deps)
    local ctx = deps.ctx
    local UI = deps.UI
    local Connections = deps.Connections
    local Randomizer = deps.Randomizer

    local wiring = Randomizer.Wiring({
        ctx = ctx,
        panel = {
            panel = UI.RandomizerPanel,
            sectionList = UI.RandomizerSectionList,
            rollAllBtn = UI.RandomizerRollAllBtn,
            applyBtn = UI.RandomizerApplyBtn,
            cancelBtn = UI.RandomizerCancelBtn,
            headerCloseBtn = UI.RandomizerHeaderCloseBtn
        },
        PropertyCatalog = deps.PropertyCatalog,
        RandomizerRules = Randomizer.Rules,
        RandomizerWriter = Randomizer.Writer,
        QOL = deps.QOL,
        TypeRegistry = deps.TypeRegistry,
        ChangeHistoryService = deps.ChangeHistoryService,
        PE_SECTIONS = (deps.ToolPanels and deps.ToolPanels.PE_SECTIONS) or {},
        Widgets = deps.Widgets,
        Theme = deps.Theme
    })
    ctx.RandomizerWiring = wiring

    if UI.Randomize then
        Connections["RandomizeToggle"] = UI.Randomize.Activated:Connect(function()
            if wiring.isOpen() then
                wiring.cancel()
            else
                wiring.open()
            end
        end)
    end

    if UI.RandomizerRollAllBtn then
        Connections["RandomizeRoll"] = UI.RandomizerRollAllBtn.Activated:Connect(function()
            wiring.rollAll()
        end)
    end
    if UI.RandomizerApplyBtn then
        Connections["RandomizeApply"] = UI.RandomizerApplyBtn.Activated:Connect(function()
            wiring.apply()
        end)
    end
    if UI.RandomizerCancelBtn then
        Connections["RandomizeCancel"] = UI.RandomizerCancelBtn.Activated:Connect(function()
            wiring.cancel()
        end)
    end
    if UI.RandomizerHeaderCloseBtn then
        Connections["RandomizeHeaderClose"] = UI.RandomizerHeaderCloseBtn.Activated:Connect(function()
            wiring.cancel()
        end)
    end

    return wiring
end

return Bootstrap
