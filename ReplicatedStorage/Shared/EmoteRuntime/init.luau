-- Definitions are the single source of behavior for gameplay, followers, and UI previews.
local Types = require(script.Types)
local Runtime = {}
local loadDefinition: (ModuleScript) -> Types.Definition = require

function Runtime.GetDefinition(name: string, assets: Instance?): Types.Definition?
    local module = script.Definitions:FindFirstChild(name)
    if not module and assets and assets:IsA("ModuleScript") then
        module = assets
    end
    if not module or not module:IsA("ModuleScript") then
        return nil
    end
    local definition = loadDefinition(module)
    assert(
        type(definition) == "table" and type(definition.Play) == "function",
        `Emote {name} must use the shared context template`
    )
    assert(type(definition.Information) == "table", `Emote {name} is missing Information`)
    return definition :: Types.Definition
end

function Runtime.Play(definition: Types.Definition, options: Types.Options): Types.Context
    -- Keep server metadata reads independent of client UI/services.
    local createContext = require(script.Context)
    local context = createContext(definition.Information, options)
    context:Spawn(function()
        -- xpcall cannot infer the optional/thread traceback overloads.
        const traceback: (string?) -> string = debug.traceback :: any
        local success, message = xpcall(function(): nil
            definition.Play(context)
            if context:IsAlive() and options.OnReady then
                options.OnReady()
            end
            return nil
        end, traceback)
        if not success then
            context:Destroy()
            if options.OnError then
                options.OnError(tostring(message))
            end
            warn(`Emote {options.Assets.Name}: {message}`)
        end
    end)
    return context
end

return Runtime
