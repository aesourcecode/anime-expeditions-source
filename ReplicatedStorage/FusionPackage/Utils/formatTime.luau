local splitTime = require(script.Parent.splitTime)

local formats = {
    Default = { "second", "minute", "hour", "day" },
    Short = { "s", "m", "h", "d" }
}

return function(time: number, maxUnits: number?, format: ("Default" | "Short")?): string
    local split = { splitTime(time) }
    local output = ""
    local unitCount = 0
    maxUnits = maxUnits or 3

    for index = #split, 1, -1 do
        local value = split[index]
        if value > 0 then -- or index == 1 then
            local units = formats[format] or formats.Default
            local unit = units[index]
            local spacing = if format ~= "Short" then " " else ""
            local str = `{value}{spacing}{unit}`

            if format ~= "Short" and value ~= 1 then
                str ..= "s"
            end
            if unitCount > 0 then
                str = `, {str}`
            end

            output ..= str
            unitCount += 1

            if unitCount >= maxUnits then
                break
            end
        end
    end

    return output
end
