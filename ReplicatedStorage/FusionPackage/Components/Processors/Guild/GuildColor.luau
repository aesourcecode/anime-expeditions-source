local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Color: Fusion.UsedAs<Color3?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local visibleColor = scope:Computed(function(use, scope: typeof(scope))
        local primaryColor: Color3 = use(props.Color) or Colors.DeepBlue
        local h, s, v = primaryColor:ToHSV()
        return Color3.fromHSV(h, s, math.max(v, 0.1))
    end)
    local overlayColor = scope:Output(Utils.overlay, visibleColor, Colors.White, 0.5)

    local gradient = scope:Computed(function(use, scope: typeof(scope))
        local visibleColor = use(visibleColor)
        local overlayColor = use(overlayColor)
        return ColorSequence.new(overlayColor, visibleColor)
    end)

    local contrastColor = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local overlayColor = use(overlayColor)
            local luminance = Utils.getLuminance(overlayColor)

            if luminance < 0.05 then
                local primaryColor: Color3 = use(props.Color) or Colors.DeepBlue
                local h, s, v = primaryColor:ToHSV()
                return Color3.fromHSV(h, s, math.max(v, 0.9))
            end
            return Colors.Black
        end),
        20
    )
    local glowGradient = scope:Computed(function(use, scope: typeof(scope))
        local overlayColor = use(overlayColor)
        local luminance = Utils.getLuminance(overlayColor)

        if luminance < 0.05 then
            return ColorSequence.new(use(contrastColor))
        end
        return ColorSequence.new(overlayColor)
    end)
    local brightGradient = scope:Computed(function(use, scope: typeof(scope))
        local overlayColor = use(overlayColor)
        local luminance = Utils.getLuminance(overlayColor)

        if luminance < 0.05 then
            local contrastColor = use(contrastColor)
            local overlayColor = Utils.overlay(contrastColor, Colors.White, 0.5)
            return ColorSequence.new(overlayColor, contrastColor)
        end
        return use(gradient)
    end)

    return {
        PrimaryColor = props.Color,
        HighlightColor = overlayColor,
        StrokeColor = scope:Fallback(contrastColor, Colors.Black),
        Gradient = gradient,
        BrightGradient = brightGradient,
        GlowGradient = glowGradient
    }
end

export type State = typeof(processor())
return processor
