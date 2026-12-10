--[[

overlay

Dispatches color and gradient overlays while preserving the input datatype. Reactive
callbacks can use the specialized helpers to retain a concrete return signature.

--]]

const overlayColor3 = require("./overlayColor3")
const overlayGradient = require("./overlayGradient")
type Overlay = <T>(input: T & (Color3 | ColorSequence), overlayColor: Color3?, opacity: number?) -> T

const function overlay(
    input: Color3 | ColorSequence,
    overlayColor: Color3?,
    opacity: number?
): (Color3 | ColorSequence)?
    if typeof(input) == "Color3" then
        return overlayColor3(input, overlayColor, opacity)
    elseif typeof(input) == "ColorSequence" then
        return overlayGradient(input, overlayColor, opacity)
    end
    return nil
end

return overlay :: Overlay
