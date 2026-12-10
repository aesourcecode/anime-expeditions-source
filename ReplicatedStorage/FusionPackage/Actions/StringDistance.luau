return function(a: string, b: string, maxDistance: number?): number
    if a == b then
        return 0
    end

    local lenA = #a
    local lenB = #b
    local limit = maxDistance or math.huge

    if lenA == 0 then
        return lenB
    end

    if lenB == 0 then
        return lenA
    end

    if math.abs(lenA - lenB) > limit then
        return limit + 1
    end

    if lenA > lenB then
        a, b = b, a
        lenA, lenB = lenB, lenA
    end

    local previous = table.create(lenA + 1)
    local current = table.create(lenA + 1)

    for i = 0, lenA do
        previous[i] = i
    end

    for j = 1, lenB do
        current[0] = j
        local byteB = string.byte(b, j)
        local minInRow = current[0]

        local startI = math.max(1, j - limit)
        local endI = math.min(lenA, j + limit)

        for i = 1, startI - 1 do
            current[i] = limit + 1
        end

        for i = startI, endI do
            local cost = if string.byte(a, i) == byteB then 0 else 1

            local deletion = previous[i] + 1
            local insertion = current[i - 1] + 1
            local substitution = previous[i - 1] + cost

            local value = math.min(deletion, insertion, substitution)
            current[i] = value

            if value < minInRow then
                minInRow = value
            end
        end

        for i = endI + 1, lenA do
            current[i] = limit + 1
        end

        if minInRow > limit then
            return limit + 1
        end

        previous, current = current, previous
    end

    return previous[lenA]
end
