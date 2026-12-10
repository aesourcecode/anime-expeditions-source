--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The AutoEmit toggle and its repeat-emit loop, behind ctx.UI.toggleAutoEmit (toolbar and shortcut).
    teardown() in init.server.lua stops the loop with ctx.AutoEmitActive = false.
      require(AutoEmitLoop)(ctx, UI, Connections, { doEmitOnce, UIBuilder })
]]

return function(ctx, UI, Connections, deps)
    local _doEmitOnce = deps.doEmitOnce
    local UIBuilder = deps.UIBuilder

    local function toggleAutoEmit()
        ctx.AutoEmitActive = not ctx.AutoEmitActive
        UI.setAutoEmitLit(ctx.AutoEmitActive)
        if UI.StatusDot then
            UI.StatusDot.BackgroundColor3 = ctx.AutoEmitActive and UIBuilder.Theme.BrightGold
                or UIBuilder.Theme.DarkGold
        end
        if ctx.AutoEmitActive then
            -- Emits the selection taken now through doEmitOnce, as the Emit button does.
            -- "After": cycles wait cycleEmitTime + AutoEmitDelay. "Every": AutoEmitDelay
            -- alone, so they overlap.
            local snap = {}
            for k, v in pairs(ctx.currentValidParents) do
                snap[k] = v
            end
            local peSnap = { table.unpack(ctx.selectedPEs) }
            local trailSnap = { table.unpack(ctx.selectedTrails) }
            local beamNativeSnap = { table.unpack(ctx.selectedBeamNatives or {}) }
            ctx._autoEmitThread = task.spawn(function()
                while ctx.AutoEmitActive do
                    local activeParents, activePEs, activeTrails, activeBeams = {}, {}, {}, {}
                    for k, v in pairs(snap) do
                        if v.Parent then
                            activeParents[k] = v
                        end
                    end
                    for _, pe in ipairs(peSnap) do
                        if pe.Parent then
                            table.insert(activePEs, pe)
                        end
                    end
                    for _, tr in ipairs(trailSnap) do
                        if tr.Parent then
                            table.insert(activeTrails, tr)
                        end
                    end
                    for _, bn in ipairs(beamNativeSnap) do
                        if bn.Parent then
                            table.insert(activeBeams, bn)
                        end
                    end
                    local cycleEmitTime = _doEmitOnce(activeParents, activePEs, activeTrails, activeBeams)
                    -- "Every": the delay is the time from emit to emit, however long the
                    -- effect plays.
                    if ctx.AutoEmitMode == "Every" then
                        task.wait(ctx.AutoEmitDelay)
                    else
                        task.wait(cycleEmitTime + ctx.AutoEmitDelay)
                    end
                end
            end)
        else
            if ctx._autoEmitThread then
                task.cancel(ctx._autoEmitThread)
                ctx._autoEmitThread = nil
            end
        end
    end
    UI.toggleAutoEmit = toggleAutoEmit
    Connections["AutoEmit"] = UI.AutoEmitButton.Activated:Connect(toggleAutoEmit)
end
