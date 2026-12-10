--[[

HookDispatch

Registers unit callbacks and dispatches them in live array order. Callback failures warn
without stopping later hooks, and disposal retains the existing first-match behavior.

--]]

const t = require("@packages/t")
const ADAPTER_CHECK = t.interface({ AddHook = t.callback })
const HOST_CHECK = t.interface({ Hooks = t.table })
const HookDispatch = {}

function HookDispatch.add(self: any, hook: string, callback: (...any) -> ...any)
    assert(HOST_CHECK(self))
    assert(t.string(hook))
    assert(t.callback(callback))

    local hookArray = self.Hooks[hook]
    if not hookArray then
        hookArray = {}
        self.Hooks[hook] = hookArray
    end
    table.insert(hookArray, callback)

    return function()
        const index = table.find(hookArray, callback)
        if index then
            table.remove(hookArray, index)
        end
    end
end

function HookDispatch.beforeBuffReceived(self: any, callback: (...any) -> ...any)
    assert(ADAPTER_CHECK(self))
    assert(t.callback(callback))

    return self:AddHook("BeforeBuffReceived", callback)
end

function HookDispatch.beforeDamageDealt(self: any, callback: (...any) -> ...any)
    assert(ADAPTER_CHECK(self))
    assert(t.callback(callback))

    return self:AddHook("BeforeDamageDealt", callback)
end

function HookDispatch.fire(self: any, hook: string, ...)
    assert(HOST_CHECK(self))
    assert(t.string(hook))

    const hookArray = self.Hooks[hook]
    if hookArray then
        for _, callback in hookArray do
            const success, result = pcall(callback, ...)
            if not success then
                warn(`Hook {hook} failed!\n{result}`)
            end
        end
    end
end

return HookDispatch
