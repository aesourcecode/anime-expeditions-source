--[=[
        @function CombineProps
        @within Util

        @param Source Fusion.PropertyTable
        @param Target Fusion.PropertyTable
        @param ExcludedKeys { any }?
        @return Fusion.PropertyTable

        Combines two sets of props for easy passthrough, adding `Source`'s props to `Target`. If a prop is already in `Target`, it will be overridden.
]=]

local Fusion = require("@packages/Fusion")

local function combineProps(
    source: Fusion.PropertyTable,
    target: Fusion.PropertyTable,
    excludedKeys: { any }?
): Fusion.PropertyTable
    for key, value in pairs(source) do
        if (excludedKeys ~= nil) and (table.find(excludedKeys, key) ~= nil) then
            continue
        end

        target[key] = value
    end

    return target
end

return combineProps
