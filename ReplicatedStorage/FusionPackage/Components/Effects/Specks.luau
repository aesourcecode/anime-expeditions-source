local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Transparency: Fusion.UsedAs<number>?,
    Reversed: boolean?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()

local sizes = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3 }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local isVisible = props.Enabled
    local color = props.Color
    local gradient = props.Gradient
    local transparency = props.Transparency or 0

    local osClock = scope:OsClock(1 / 30)

    local rawParticleSet = table.create(peek(props.Count), true)
    do
        for index in rawParticleSet do
            local startX = random:NextNumber(0, 1)
            local reversal = if props.Reversed then -1 else 1
            local minSpeed, maxSpeed = 0.02 * reversal, 0.08 * reversal

            rawParticleSet[index] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                StartPos = UDim2.fromScale(startX, -0.1),
                Speed = random:NextNumber(math.min(minSpeed, maxSpeed), math.max(minSpeed, maxSpeed)),
                WaveOffset = random:NextNumber(0, math.pi * 2),
                WaveAmplitude = random:NextNumber(0.05, 0.2),
                WaveFrequency = random:NextNumber(1, 3),
                Delta = (index - 1) / #rawParticleSet + (math.noise(0.01 * index) - 0.5) / 50
            }
        end
    end

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(gradient)) == "ColorSequence"
    end)
    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local color: Color3 = use(color)
            local h, s, v = color:ToHSV()
            return Color3.fromHSV(h, math.max(s - 0.2, 0), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)
    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local color: Color3 = use(color)
            local h, s, v = color:ToHSV()
            return Color3.fromHSV(h, math.min(s + 0.6, 1), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local component = scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,
        ClipsDescendants = props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticleSet), function(use, scope: typeof(scope), index: number, parameters)
                local size = parameters.Size
                local position = scope:Computed(function(use, scope: typeof(scope))
                    local progress = (use(osClock) * parameters.Speed + parameters.Delta) % 1
                    local yPos = parameters.StartPos.Y.Scale + progress * 1.2
                    local wave = math.sin((progress * math.pi * parameters.WaveFrequency) + parameters.WaveOffset)
                        * parameters.WaveAmplitude
                    return UDim2.fromScale(parameters.StartPos.X.Scale + wave, yPos)
                end)

                local imageTransparency = scope:Computed(function(use, scope: typeof(scope))
                    local osClock = use(osClock)
                    local progress1 = (use(osClock) * 2 * parameters.Speed + parameters.Delta) % 1
                    local progress2 = (use(osClock) * parameters.Speed + parameters.Delta) % 1
                    local transparency = use(transparency)
                    return 1 - (math.sin(progress2 * math.pi) * math.sin(progress1 * math.pi)) * (1 - transparency)
                end)

                return index,
                    scope:New "ImageLabel" {
                        Size = UDim2.fromOffset(size, size),
                        Position = position,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = "rbxassetid://10087963335",
                        ImageColor3 = dotColor,
                        ImageTransparency = imageTransparency,
                        ZIndex = 2,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                end
                            end),
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(16, 16),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://10088313398",
                                ImageColor3 = glowColor,
                                ImageTransparency = scope:Lerp(0.5, 1, imageTransparency),

                                [Children] = {
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasGradient) then
                                            return scope:New "UIGradient" {
                                                Color = gradient
                                            }
                                        end
                                    end)
                                }
                            }
                        }
                    }
            end)
        }
    }

    return component
end
