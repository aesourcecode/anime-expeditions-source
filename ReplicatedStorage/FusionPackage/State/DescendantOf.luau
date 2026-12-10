local DescendantsOf = require(script.Parent.DescendantsOf)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, query: Fusion.UsedAs<string>?)
    return DescendantsOf(scope, input, query, true)
end
