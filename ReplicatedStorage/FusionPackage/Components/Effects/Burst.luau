local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = require("@packages/Fusion").peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Lifetime: Fusion.UsedAs<number>?,
    Rotate: boolean?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()
local sizes = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3 }

local abs, sin, cos, pi, clamp, max, min, rad, floor =
    math.abs, math.sin, math.cos, math.pi, math.clamp, math.max, math.min, math.rad, math.floor

local LUT_STEPS = 200
local ProgressLUT, DotTLUT, GlowTLUT =
    table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1)
do
    for i = 0, LUT_STEPS do
        local a = i / LUT_STEPS
        local e = TweenService:GetValue(a, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
        ProgressLUT[i] = e
        DotTLUT[i] = 1 - sin(e * pi)
        GlowTLUT[i] = 1 - (sin(e * pi) * 0.2)
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local color = props.Color
    local gradient = props.Gradient
    local rotateFlag = props.Rotate
    local lifetimeState = props.Lifetime

    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 60)

    local alphaIndex = scope:Computed(function(use, scope: typeof(scope))
        local life = use(lifetimeState) or 1
        local a = clamp((use(osClock) - startTime) / life, 0, 1)
        return floor(a * LUT_STEPS + 0.5)
    end)

    local progressTween = scope:Computed(function(use, scope: typeof(scope))
        return ProgressLUT[use(alphaIndex)] or 0
    end)

    local dotTState = scope:Computed(function(use, scope: typeof(scope))
        return DotTLUT[use(alphaIndex)] or 0
    end)

    local glowTState = scope:Computed(function(use, scope: typeof(scope))
        return GlowTLUT[use(alphaIndex)] or 0
    end)

    local rawDotSet = table.create(peek(props.Count), true)
    do
        for i in rawDotSet do
            local distance = 0.25
            local deg = random:NextNumber(-360, 360)
            local r = rad(deg)
            local x = sin(r) * distance + 0.5
            local y = cos(r) * distance + 0.5
            rawDotSet[i] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                FinalX = x,
                FinalY = y,
                FinalRot = deg,
                SpeedMul = random:NextNumber(0.5, 1)
            }
        end
    end

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(gradient)) == "ColorSequence"
    end)

    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, max(s - 0.2, 0), min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, min(s + 0.6, 1), min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local half = 0.5
    local initX, initY = half, half

    local component = scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(half, half),
        AnchorPoint = props.AnchorPoint or Vector2.new(half, half),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawDotSet), function(use, scope: Fusion.Scope, index: number, p)
                local px, py, prot, psz = p.FinalX, p.FinalY, p.FinalRot, p.Size

                local posState = scope:Computed(function(use, scope: typeof(scope))
                    local t = use(progressTween)
                    local x = initX + (px - initX) * t * p.SpeedMul
                    local y = initY + (py - initY) * t * p.SpeedMul
                    return UDim2.fromScale(x, y)
                end)

                local rotState = (rotateFlag ~= false)
                        and scope:Computed(function(use, scope: typeof(scope))
                            return (use(progressTween) * prot)
                        end)
                    or nil

                return index,
                    scope:New "Frame" {
                        Size = UDim2.fromOffset(psz, psz),
                        Position = posState,
                        Rotation = rotState,
                        AnchorPoint = Vector2.new(half, half),
                        BackgroundColor3 = dotColor,
                        BackgroundTransparency = dotTState,
                        ZIndex = 2,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" { Color = gradient }
                                end
                            end),
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(80, 80),
                                Position = UDim2.fromScale(half, half),
                                AnchorPoint = Vector2.new(half, half),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://10088313398",
                                ImageColor3 = glowColor,
                                ImageTransparency = glowTState,

                                [Children] = {
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasGradient) then
                                            return scope:New "UIGradient" { Color = gradient }
                                        end
                                    end)
                                }
                            }
                        }
                    }
            end)
        }
    }

    local killer
    killer = task.delay(peek(lifetimeState) or 1, function()
        scope:doCleanup()
        killer = nil
    end)
    table.insert(scope, function()
        if killer then
            pcall(task.cancel, killer)
        end
    end)

    return component
end
