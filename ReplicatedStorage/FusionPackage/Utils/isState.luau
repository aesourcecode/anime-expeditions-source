--[[
    Returns true if the given value can be assumed to be a valid state object.
]]

local function isState(target: any): boolean
    return typeof(target) == "table" and target.type == "State"
end

return isState
