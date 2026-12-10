local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek

local function deepPeek(state: Fusion.Value<any>)
    local rawState = state

    repeat
        rawState = peek(rawState)
    until xtypeof(rawState) ~= "State"

    if typeof(rawState) == "table" then
        local output = {}
        for key, value in rawState do
            output[key] = deepPeek(value)
        end
        return output
    end
    return rawState
end

return deepPeek
