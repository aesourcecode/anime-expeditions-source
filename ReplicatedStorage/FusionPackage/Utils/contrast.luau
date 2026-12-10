local function getRelativeLuminance(color: Color3): number
    local function toLinear(channelValue: number): number
        if channelValue <= 0.03928 then
            return channelValue / 12.92
        else
            return ((channelValue + 0.055) / 1.055) ^ 2.4
        end
    end

    local linR = toLinear(color.R)
    local linG = toLinear(color.G)
    local linB = toLinear(color.B)

    local luminance = 0.2126 * linR + 0.7152 * linG + 0.0722 * linB
    return luminance
end

local function getContrastColor(color: Color3): Color3
    local luminance = getRelativeLuminance(color)

    if luminance < 0.05 then
        return Color3.new(1, 1, 1)
    else
        return Color3.new(0, 0, 0)
    end
end
return getContrastColor
