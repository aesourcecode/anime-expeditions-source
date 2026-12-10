--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Bootstrap  -  ShortcutKey wiring entry point

    attach(deps) -> wiring, in this order:
      1. builds the Shortcuts panel's state machine (ctx.ShortcutsWiring);
      2. wiring.ensureSettings() loads the saved bindings, before Runtime builds its first index;
      3. creates the Dispatcher (ctx.ShortcutsDispatcher) and starts Runtime with it (ctx.ShortcutsRuntime);
      4. wires the Settings panel's Shortcuts button (toggle) and the panel's header X (close).
    deps: ctx (plugin, Actions), UI (the Shortcuts panel's parts and the Settings button), Connections
    (the shared ConnectionManager), Shortcuts (this barrel), Widgets, Theme.
]]

local Bootstrap = {}

function Bootstrap.attach(deps)
    local ctx = deps.ctx
    local UI = deps.UI
    local Connections = deps.Connections
    local Shortcuts = deps.Shortcuts

    local wiring = Shortcuts.Wiring({
        ctx = ctx,
        panel = {
            panel = UI.ShortcutPanel,
            scrollList = UI.ShortcutsList,
            searchBox = UI.ShortcutsSearch,
            resetBtn = UI.ShortcutsReset,
            headerCloseBtn = UI.ShortcutsHeaderClose,
            leaderLabel = UI.ShortcutsLeaderLabel,
            leaderSetBtn = UI.ShortcutsLeaderSet,
            leaderClearBtn = UI.ShortcutsLeaderClear
        },
        Bindings = Shortcuts.Bindings,
        Connections = Connections,
        Widgets = deps.Widgets,
        Theme = deps.Theme
    })
    ctx.ShortcutsWiring = wiring

    wiring.ensureSettings()

    local dispatcher = Shortcuts.Dispatcher.create(ctx)
    ctx.ShortcutsDispatcher = dispatcher

    -- Runtime rebuilds its index on every save through wiring.setOnChanged.
    local runtime = Shortcuts.Runtime.start({
        ctx = ctx,
        wiring = wiring,
        Bindings = Shortcuts.Bindings,
        Connections = Connections,
        dispatcher = dispatcher,
        workspacesLabel = UI.WorkspacesLabel
    })
    ctx.ShortcutsRuntime = runtime

    -- A no-op (see PluginActions).
    if ctx.plugin then
        ctx.ShortcutsPluginActions = Shortcuts.PluginActions.register(ctx.plugin, ctx, wiring, dispatcher)
    end

    if UI.ShortcutsButton then
        Connections["ShortcutsToggle"] = UI.ShortcutsButton.Activated:Connect(function()
            if wiring.isOpen() then
                wiring.close()
            else
                wiring.open()
            end
        end)
    end

    -- close(), so the key capture stops.
    if UI.ShortcutsHeaderClose then
        Connections["ShortcutsHeaderClose"] = UI.ShortcutsHeaderClose.Activated:Connect(function()
            wiring.close()
        end)
    end

    return wiring
end

return Bootstrap
