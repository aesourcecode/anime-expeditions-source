return function(input: number?, decimals: number?)
    if not input then
        return input
    end

    if decimals then
        local mult = math.pow(10, decimals)
        return math.round(input * mult) / mult
    end
    return math.round(input)
end
