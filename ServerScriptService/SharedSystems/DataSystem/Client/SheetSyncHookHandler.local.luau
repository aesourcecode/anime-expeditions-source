local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local scoped = Fusion.scoped
local peek = Fusion.peek

local throttleTime = 1 / 5
local deferred = {}

-- Defer updates
local function defer(callback: (...any) -> nil, key: any)
    if deferred[key] then
        return
    end

    deferred[key] = true

    task.delay(throttleTime, function()
        deferred[key] = false
        callback()
    end)
end

Nodes.HOOK_SHEET_SYNCED_MODULE_TO_STATE:Connect(function(
    module: ModuleScript,
    state: Fusion.Value<any>,
    mutator: ((any) -> any)?
)
    local success, result = pcall(require, module)
    if success then
        local moduleData = result
        local scope = scoped(Fusion)

        local function updateState()
            if mutator then
                state:set(mutator(moduleData))
            else
                state:set(moduleData)
            end
        end
        updateState()

        table.insert(
            scope,
            Nodes.SHEET_SYNCED_CHANGES:Connect(function(changed: { [ModuleScript]: any })
                if changed[module] ~= nil then
                    moduleData = changed[module]
                    updateState()
                end
            end)
        )

        return function()
            state:set(nil)
            scope:doCleanup()
        end
    else
        warn(`[LiveSync] Unable to hook module {module.Name}`)
        warn(result)
    end
end)

Nodes.HOOK_SHEET_SYNCED_MODULE_TO_STATE_KEY:Connect(function(
    module: ModuleScript,
    state: Fusion.Value<any>,
    key: any,
    mutator: ((any) -> any)?
)
    local success, result = pcall(require, module)
    if success then
        local moduleData = result
        local scope = scoped(Fusion)
        local value = scope:Value()

        -- Add module value to state
        local currentState = peek(state) or {}
        currentState[key] = value

        defer(function()
            state:set(currentState)
        end, state)

        local function updateState()
            if mutator then
                value:set(mutator(moduleData))
            else
                value:set(moduleData)
            end
        end
        updateState()

        table.insert(
            scope,
            Nodes.SHEET_SYNCED_CHANGES:Connect(function(changed: { [ModuleScript]: any })
                if changed[module] ~= nil then
                    moduleData = changed[module]
                    updateState()
                end
            end)
        )

        return function()
            currentState[key] = nil

            -- Remove from state
            defer(function()
                state:set(currentState)
                scope:doCleanup()
            end, state, throttleTime)
        end
    else
        warn(`[LiveSync] Unable to hook module {module.Name}`)
        warn(result)
    end
end)
