local Fusion = require("@packages/Fusion")

type ValidInput = string | { [any]: any }

local function stripRichText(input: string): string
    local s = tostring(input or "")
    return string.gsub(s, "</?[%w:]+%s-[^>]*>", "")
end

local function Length(
    scope: Fusion.Scope,
    inputState: Fusion.UsedAs<ValidInput?>,
    forceDict: boolean?
): Fusion.Computed<number>
    return scope:Computed(function(use, scope: typeof(scope))
        local inputState = use(inputState)
        local inputType = typeof(inputState)

        if inputType == "string" then
            return string.len(stripRichText(inputState))
        elseif inputType == "table" then
            if not forceDict and inputState[1] then
                -- Array
                return #inputState
            else
                -- Dict
                local count = 0
                for _ in inputState do
                    count += 1
                end
                return count
            end
        end
        return 0
    end)
end

return Length
