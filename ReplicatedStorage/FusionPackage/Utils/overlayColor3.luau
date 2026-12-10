--[[

overlayColor3

Blends an overlay color into a base color, clamping opacity and output channels. The
concrete signature can be passed directly to reactive Output callbacks.

--]]

const defaultColor = Color3.new(1, 1, 1)

return function(baseColor: Color3, overlayColor: Color3?, opacity: number?): Color3
    const function blendChannel(base: number, overlay: number): number
        return (base < 0.5) and (2 * base * overlay) or (1 - 2 * (1 - base) * (1 - overlay))
    end

    const color = overlayColor or defaultColor
    const alpha = math.clamp(opacity or 1, 0, 1)
    const baseR, baseG, baseB = baseColor.R, baseColor.G, baseColor.B
    const overlayR, overlayG, overlayB = color.R, color.G, color.B
    const blendedR = blendChannel(baseR, overlayR)
    const blendedG = blendChannel(baseG, overlayG)
    const blendedB = blendChannel(baseB, overlayB)
    const resultR = baseR * (1 - alpha) + blendedR * alpha
    const resultG = baseG * (1 - alpha) + blendedG * alpha
    const resultB = baseB * (1 - alpha) + blendedB * alpha

    return Color3.new(math.clamp(resultR, 0, 1), math.clamp(resultG, 0, 1), math.clamp(resultB, 0, 1))
end
