local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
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

local sizes = { 48, 64, 80, 96, 120 }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local isVisible = props.Enabled
    local gradient = props.Gradient

    local osClock = scope:OsClock(1 / 60)

    local rawParticleSet = table.create(peek(props.Count), true)
    do
        for index in rawParticleSet do
            local startX = random:NextNumber(0, 1)

            rawParticleSet[index] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                StartPos = UDim2.fromScale(startX, -0.1),
                Speed = random:NextNumber(-0.02, -0.08),
                Rotation = 0, -- random:NextNumber(0, 360),
                RotationSpeed = random:NextNumber(-60, 60),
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
                    local progress = (use(osClock) * parameters.Speed + parameters.Delta) % 1
                    return parameters.Rotation + progress * parameters.RotationSpeed
                end)

                return index,
                    scope:New "ImageLabel" {
                        Size = UDim2.fromOffset(parameters.Size, parameters.Size),
                        Position = position,
                        Rotation = rotation,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = Images.BuffIcons.Luck,
                        ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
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
