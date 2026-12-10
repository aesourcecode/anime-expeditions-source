local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()

local sizes = { 4, 6, 8, 10, 12 }
local confettiColors = {
    Color3.fromRGB(255, 102, 102), -- Soft Red
    Color3.fromRGB(255, 178, 102), -- Orange
    Color3.fromRGB(255, 255, 102), -- Yellow
    Color3.fromRGB(102, 255, 178), -- Light Green
    Color3.fromRGB(102, 204, 255), -- Sky Blue
    Color3.fromRGB(153, 102, 255), -- Purple
    Color3.fromRGB(255, 102, 204) -- Pink
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local isVisible = props.Enabled
    local gradient = props.Gradient

    local osClock = scope:OsClock(1 / 30)

    local rawParticleSet = table.create(peek(props.Count), true)
    do
        for index in rawParticleSet do
            local startX = random:NextNumber(0, 1)

            rawParticleSet[index] = {
                Color = confettiColors[random:NextInteger(1, #confettiColors)],
                Size = sizes[random:NextInteger(1, #sizes)],
                StartPos = UDim2.fromScale(startX, -0.1),
                Speed = random:NextNumber(0.02, 0.08),
                Rotation = random:NextNumber(0, 360),
                RotationSpeed = random:NextNumber(-180, 180),
                WaveOffset = random:NextNumber(0, math.pi * 2),
                WaveAmplitude = random:NextNumber(0.05, 0.2),
                WaveFrequency = random:NextNumber(1, 3),
                Delta = (index - 1) / #rawParticleSet + (math.noise(0.01 * index) - 0.5) / 50
            }
        end
    end

    local component = scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticleSet), function(use, scope: Fusion.Scope, index: number, parameters)
                local position = scope:Computed(function(use, scope: typeof(scope))
                    local progress = (use(osClock) * parameters.Speed + parameters.Delta) % 1
                    local yPos = parameters.StartPos.Y.Scale + progress * 1.2
                    local wave = math.sin((progress * math.pi * parameters.WaveFrequency) + parameters.WaveOffset)
                        * parameters.WaveAmplitude
                    return UDim2.fromScale(parameters.StartPos.X.Scale + wave, yPos)
                end)

                local rotation = scope:Computed(function(use, scope: typeof(scope))
                    return parameters.Rotation + use(osClock) * parameters.RotationSpeed
                end)

                return index,
                    scope:New "Frame" {
                        Size = UDim2.fromOffset(parameters.Size, parameters.Size * 2),
                        Position = position,
                        Rotation = rotation,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = parameters.Color,
                        BackgroundTransparency = scope:Computed(function(use, scope: typeof(scope))
                            local osClock = use(osClock)
                            local progress1 = (use(osClock) * 2 * parameters.Speed + parameters.Delta) % 1
                            local progress2 = (use(osClock) * parameters.Speed + parameters.Delta) % 1
                            return 1 - (math.sin(progress2 * math.pi) * math.sin(progress1 * math.pi))
                        end),
                        ZIndex = 2
                    }
            end)
        }
    }

    return component
end
