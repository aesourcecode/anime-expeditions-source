local Fusion = require("@packages/Fusion")
local Children = Fusion.Children

export type OnConstruct = (scope: Fusion.Scope, guiObject: GuiObject) -> Fusion.Child?
export type Properties = {
    OnConstruct: OnConstruct?,
    [any]: any
}

return function(scope: Fusion.Scope, module: Fusion.UsedAs<ModuleScript?>, props: Fusion.UsedAs<Properties>?)
    return scope:Computed(function(use, scope: typeof(scope))
        local module = use(module)
        if not module then
            return
        end

        local constructor

        if typeof(module) == "function" then
            constructor = module
        else
            local success, result = pcall(require, module)
            if success then
                constructor = result
            else
                warn(result)
                return
            end
        end

        local props = use(props) or {}
        props[Children] = nil

        local success, result = pcall(constructor, scope, props)
        if not success then
            warn(result)
        end

        if props.OnConstruct then
            local success, result = pcall(props.OnConstruct, scope, result)
            if not success then
                warn(result)
            end
        end
        return result
    end)
end
