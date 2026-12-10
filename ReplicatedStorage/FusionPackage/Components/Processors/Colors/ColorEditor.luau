local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

type Properties = {
    InitialColor: Fusion.UsedAs<Color3?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local initialColor = peek(props.InitialColor) or Colors.White
    local h0, s0, v0 = initialColor:ToHSV()
    local r0, g0, b0 = initialColor.R, initialColor.G, initialColor.B

    -- States
    local hue, saturation, value = scope:Value(h0), scope:Value(s0), scope:Value(v0)
    local color = scope:Computed(function(use, scope: typeof(scope))
        local h = use(hue) or 1
        local s = use(saturation) or 1
        local v = use(value) or 1
        h = math.clamp(h, 0, 1)
        s = math.clamp(s, 0, 1)
        v = math.clamp(v, 0, 1)
        return Color3.fromHSV(h, s, v)
    end)

    local r, g, b = scope:KeyOf(color, "R"), scope:KeyOf(color, "G"), scope:KeyOf(color, "B")
    local hex = scope:Computed(function(use, scope: typeof(scope))
        local color = use(color)
        return color:ToHex()
    end)

    scope:Observer(props.InitialColor):onChange(function()
        initialColor = peek(props.InitialColor) or Colors.White
        h0, s0, v0 = initialColor:ToHSV()
        r0, g0, b0 = initialColor.R, initialColor.G, initialColor.B

        hue:set(h0)
        saturation:set(s0)
        value:set(v0)
    end)

    return {
        Hue = hue,
        Saturation = saturation,
        Value = value,
        H = hue,
        S = saturation,
        V = value,

        Red = r,
        Green = g,
        Blue = b,
        R = r,
        G = g,
        B = b,

        InitialColor = initialColor,
        Color = color,
        Hex = hex
    }
end

export type State = typeof(processor())
return processor
