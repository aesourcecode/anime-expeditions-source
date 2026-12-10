--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorMath  -  contrast and colour-space helpers for theme derivation. Pure; no requires.
    API: quantize, luminance, contrast, minContrast, mix, isLight, toOklch, fromOklch, turnHue,
    oklchWithContrast, solveTone, backOff, toHex, fromHex.
    Contrast is the ratio of relative luminances, 1 to 21. OKLCH keeps hue steady while lightness changes.
]]

local ColorMath = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- A panel brighter than this counts as a light theme.
local LIGHT_THEME_LUMINANCE = 0.18

local function channelToLinear(channel)
    if channel <= 0.04045 then
        return channel / 12.92
    end
    return ((channel + 0.055) / 1.055) ^ 2.4
end

local function linearToChannel(value)
    value = math.clamp(value, 0, 1)
    if value <= 0.0031308 then
        return 12.92 * value
    end
    return 1.055 * value ^ (1 / 2.4) - 0.055
end

-- Round each channel to 8 bits, the precision a saved theme keeps.
function ColorMath.quantize(color)
    local red = math.floor(color.R * 255 + 0.5)
    local green = math.floor(color.G * 255 + 0.5)
    local blue = math.floor(color.B * 255 + 0.5)
    return Color3.fromRGB(red, green, blue)
end

-- Relative luminance, 0 to 1.
function ColorMath.luminance(color)
    return 0.2126 * channelToLinear(color.R) + 0.7152 * channelToLinear(color.G) + 0.0722 * channelToLinear(color.B)
end

-- Contrast ratio between two colours, 1 to 21.
function ColorMath.contrast(first, second)
    local firstLuminance = ColorMath.luminance(first)
    local secondLuminance = ColorMath.luminance(second)
    local brighter = math.max(firstLuminance, secondLuminance)
    local darker = math.min(firstLuminance, secondLuminance)
    return (brighter + 0.05) / (darker + 0.05)
end

function ColorMath.minContrast(color, backgrounds)
    local lowest = math.huge
    for _, background in ipairs(backgrounds) do
        lowest = math.min(lowest, ColorMath.contrast(color, background))
    end
    return lowest
end

-- sRGB blend of `from` toward `to`, rounded to 8 bits.
function ColorMath.mix(from, to, amount)
    return ColorMath.quantize(from:Lerp(to, amount))
end

function ColorMath.isLight(color)
    return ColorMath.luminance(color) > LIGHT_THEME_LUMINANCE
end

-- Returns lightness (0 to 1), chroma and hue (degrees).
function ColorMath.toOklch(color)
    local red = channelToLinear(color.R)
    local green = channelToLinear(color.G)
    local blue = channelToLinear(color.B)

    local long = (0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue) ^ (1 / 3)
    local medium = (0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue) ^ (1 / 3)
    local short = (0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue) ^ (1 / 3)

    local lightness = 0.2104542553 * long + 0.7936177850 * medium - 0.0040720468 * short
    local greenRed = 1.9779984951 * long - 2.4285922050 * medium + 0.4505937099 * short
    local blueYellow = 0.0259040371 * long + 0.7827717662 * medium - 0.8086757660 * short

    local chroma = math.sqrt(greenRed * greenRed + blueYellow * blueYellow)
    local hue = math.deg(math.atan2(blueYellow, greenRed)) % 360
    return lightness, chroma, hue
end

-- Linear sRGB channels for an OKLCH colour; values outside 0..1 are out of gamut.
local function oklchToLinear(lightness, chroma, hue)
    local greenRed = chroma * math.cos(math.rad(hue))
    local blueYellow = chroma * math.sin(math.rad(hue))

    local long = (lightness + 0.3963377774 * greenRed + 0.2158037573 * blueYellow) ^ 3
    local medium = (lightness - 0.1055613458 * greenRed - 0.0638541728 * blueYellow) ^ 3
    local short = (lightness - 0.0894841775 * greenRed - 1.2914855480 * blueYellow) ^ 3

    local red = 4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short
    local green = -1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short
    local blue = -0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short
    return red, green, blue
end

local function inGamut(value)
    return value >= -0.0001 and value <= 1.0001
end

-- OKLCH to an 8-bit colour. Out-of-gamut colours lose chroma until they fit.
function ColorMath.fromOklch(lightness, chroma, hue)
    local reduced = chroma
    for _ = 1, 60 do
        local red, green, blue = oklchToLinear(lightness, reduced, hue)
        if inGamut(red) and inGamut(green) and inGamut(blue) then
            return ColorMath.quantize(Color3.new(linearToChannel(red), linearToChannel(green), linearToChannel(blue)))
        end
        reduced *= 0.95
    end
    local red, green, blue = oklchToLinear(lightness, 0, hue)
    return ColorMath.quantize(Color3.new(linearToChannel(red), linearToChannel(green), linearToChannel(blue)))
end

-- `color` turned `degrees` around the OKLCH hue circle, lightness and chroma kept (a grey
-- stays grey): the Theme Editor's Hue. An HSV turn would make a yellow bright and a blue
-- dark.
function ColorMath.turnHue(color, degrees)
    local lightness, chroma, hue = ColorMath.toOklch(color)
    if chroma < 0.0005 or degrees % 360 == 0 then
        return color
    end
    return ColorMath.fromOklch(lightness, chroma, (hue + degrees) % 360)
end

-- OKLCH colour whose lightness moves away from the backgrounds until `floor` contrast
-- holds.
function ColorMath.oklchWithContrast(lightness, chroma, hue, backgrounds, floor, light)
    local step = light and -0.02 or 0.02
    local current = lightness
    local color = ColorMath.fromOklch(current, chroma, hue)
    while ColorMath.minContrast(color, backgrounds) < floor and current > 0.02 and current < 0.98 do
        current += step
        color = ColorMath.fromOklch(current, chroma, hue)
    end
    -- A mid-tone background can be out of reach for a tinted colour; plain black or white
    -- is the most it allows.
    if ColorMath.minContrast(color, backgrounds) < floor then
        return light and BLACK or WHITE
    end
    return color
end

-- True when `color` sits on the far side of every background and reaches `target` against
-- each.
local function reaches(color, backgrounds, target, light)
    local colorLuminance = ColorMath.luminance(color)
    for _, background in ipairs(backgrounds) do
        local backgroundLuminance = ColorMath.luminance(background)
        if light and colorLuminance >= backgroundLuminance then
            return false
        end
        if not light and colorLuminance <= backgroundLuminance then
            return false
        end
        if ColorMath.contrast(color, background) < target then
            return false
        end
    end
    return true
end

local function fromHsv(hue, saturation, value)
    return ColorMath.quantize(Color3.fromHSV(hue, saturation, value))
end

-- The least extreme HSV value that reaches `target` against every background at the given
-- hue. Saturation drops in steps of 0.05 when full value (or zero, for light themes)
-- misses.
function ColorMath.solveTone(hue, saturation, backgrounds, target, light)
    local current = saturation
    while current >= -0.001 do
        local used = math.max(0, current)
        local extreme = light and 0 or 1
        if reaches(fromHsv(hue, used, extreme), backgrounds, target, light) then
            -- Bisection: 30 halvings resolve value far below 1/255.
            local low = 0
            local high = 1
            for _ = 1, 30 do
                local middle = (low + high) / 2
                local passes = reaches(fromHsv(hue, used, middle), backgrounds, target, light)
                if passes == light then
                    low = middle
                else
                    high = middle
                end
            end
            if light then
                return fromHsv(hue, used, low)
            end
            local value = high
            local color = fromHsv(hue, used, value)
            -- 8-bit rounding can land just under the target; step up until it holds.
            while not reaches(color, backgrounds, target, light) and value < 1 do
                value = math.min(1, value + 0.004)
                color = fromHsv(hue, used, value)
            end
            return color
        end
        current -= 0.05
    end
    return light and BLACK or WHITE
end

-- `from` pulled toward `to` by `pull`, easing back in steps of 0.01 until `floor` holds.
function ColorMath.backOff(from, to, pull, floor, backgrounds)
    local amount = pull
    while amount > 0 and ColorMath.minContrast(ColorMath.mix(from, to, amount), backgrounds) < floor do
        amount = math.floor((amount - 0.01) * 100 + 0.5) / 100
    end
    return ColorMath.mix(from, to, amount)
end

function ColorMath.toHex(color)
    return string.format(
        "#%02X%02X%02X",
        math.floor(color.R * 255 + 0.5),
        math.floor(color.G * 255 + 0.5),
        math.floor(color.B * 255 + 0.5)
    )
end

-- A colour from "RGB" or "RRGGBB", with or without its "#"; nil when it is not one.
function ColorMath.fromHex(hex)
    hex = string.gsub(hex, "#", "")
    if #hex == 3 then
        hex = string.rep(string.sub(hex, 1, 1), 2)
            .. string.rep(string.sub(hex, 2, 2), 2)
            .. string.rep(string.sub(hex, 3, 3), 2)
    end
    if #hex ~= 6 then
        return nil
    end
    local red, green, blue =
        tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5, 6), 16)
    if not red or not green or not blue then
        return nil
    end
    return Color3.fromRGB(red, green, blue)
end

return ColorMath
