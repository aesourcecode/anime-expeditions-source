local Package = script:FindFirstAncestor("FusionPackage")
local roundNumber = require(Package.Utils.roundNumber)

local suffixes = { "k", "M", "B", "T", "Qd", "Qn", "Sx", "Sp" }

return function(number: number, decimals: number?): string
    local prefix = number < 0 and "-" or ""
    number = math.abs(number)

    if number < 1000 then
        return prefix .. tostring(roundNumber(number, decimals))
    end

    for i, suffix in suffixes do
        if number < 10 ^ (3 * (i + 1)) then
            local scaledNumber = number / 10 ^ (3 * i)

            -- Keep up to three significant digits.
            local decimalPlaces = if scaledNumber < 10 then 2 elseif scaledNumber < 100 then 1 else 0

            local multiplier = 10 ^ decimalPlaces
            local truncatedNumber = math.floor(scaledNumber * multiplier) / multiplier

            return prefix .. tostring(truncatedNumber) .. suffix
        end
    end

    return prefix .. tostring(roundNumber(number, decimals))
end
