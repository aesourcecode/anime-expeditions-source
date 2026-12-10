--[[

overlayGradient

Blends every gradient keypoint with the shared color helper. Results retain the original
gradient, overlay-color and clamped-opacity cache keys.

--]]

const overlayColor3 = require("./overlayColor3")
const defaultColor = Color3.new(1, 1, 1)
const defaultGradient = ColorSequence.new(defaultColor)
const cachedGradients: { [ColorSequence]: { [Color3]: { [number]: ColorSequence } } } = {}

return function(baseGradient: ColorSequence, overlayColor: Color3?, opacity: number?): ColorSequence
    const color = overlayColor or defaultColor
    const alpha = math.clamp(opacity or 1, 0, 1)
    local colorCache = cachedGradients[baseGradient]
    if not colorCache then
        colorCache = {}
        cachedGradients[baseGradient] = colorCache
    end

    local opacityCache = colorCache[color]
    if not opacityCache then
        opacityCache = {}
        colorCache[color] = opacityCache
    end

    local output = opacityCache[alpha]
    if baseGradient and not output then
        const newKeypoints = {}
        for index, keypoint in baseGradient.Keypoints do
            const value = overlayColor3(keypoint.Value, color, alpha)
            newKeypoints[index] = ColorSequenceKeypoint.new(keypoint.Time, value)
        end
        output = ColorSequence.new(newKeypoints)
        opacityCache[alpha] = output
    end
    return output or defaultGradient
end
