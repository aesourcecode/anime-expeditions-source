local Fusion = require("@packages/Fusion")

export type Context = {
    Active: Fusion.UsedAs<boolean>,
    Generation: Fusion.UsedAs<number>
}

local Key = table.freeze({})
local RenderContext = { Key = Key }

function RenderContext.get(scope: Fusion.Scope): Context?
    return scope[Key]
end

function RenderContext.attach(scope: Fusion.Scope, context: Context)
    -- Context belongs in inherited methods, not in the cleanup array. Clone both tables
    -- so attaching one view never changes its parent or sibling scopes.
    local metatable = table.clone(getmetatable(scope))
    local methods = table.clone(metatable.__index)
    methods[Key] = context
    metatable.__index = methods
    setmetatable(scope, metatable)
    return scope
end

return table.freeze(RenderContext)
