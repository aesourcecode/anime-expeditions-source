local Package = script:FindFirstAncestor("FusionPackage")
local roundNumber = require(Package.Utils.roundNumber)

return function(number: number, decimals: number?): string
    if math.isinf(number) then
        return "∞"
    end
    if not math.isfinite(number) then
        return "???"
    end

    local roundedNumber = roundNumber(number, decimals)
    local _, _, minus, int, fraction = tostring(roundedNumber):find("([-]?)(%d+)([.]?%d*)")

    -- reverse the int-string and append a comma to all blocks of 3 digits
    int = int:reverse():gsub("(%d%d%d)", "%1,")

    -- reverse the int-string back remove an optional comma and put the optional minus and
    -- fractional part back
    return minus .. int:reverse():gsub("^,", "") .. fraction
end
