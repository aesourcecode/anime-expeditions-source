local Fusion = require("@packages/Fusion")

type Cases<K, V> = Fusion.UsedAs<{
    [K]: Fusion.UsedAs<V>,
    Default: Fusion.UsedAs<V>?
}>

local AllowedTypes = {
    table = true,
    Enum = true,
    EnumItem = true,
    Color3 = true,
    ColorSequence = true,
    ColorSequenceKeypoint = true,
    Vector2 = true,
    Vector3 = true
}

local function Switch<K, V>(scope: Fusion.Scope, inputState: Fusion.UsedAs<K?>)
    return function(cases: Cases<K, V>, default: V?): Fusion.Computed<V?>
        const caseValues = cases or {}

        return scope:Computed(function(use)
            const resolvedCases = use(caseValues) or {}
            const fallback = if default ~= nil then default else resolvedCases.Default
            const input = use(inputState)
            local output

            if input ~= nil then
                const casesType = typeof(resolvedCases)

                if AllowedTypes[casesType] then
                    output = use(resolvedCases[input])
                end
            end
            if output == nil then
                output = use(fallback)
            end
            return output
        end)
    end
end

return Switch
