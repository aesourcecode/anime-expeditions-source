local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Transparency: Fusion.UsedAs<number>,
    TransparencyGradient: Fusion.UsedAs<NumberSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    StaticGradient: boolean?,
    Image: Fusion.UsedAs<string>?,
    Count: Fusion.UsedAs<number>?,
    StepTime: number?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local osClock = scope:OsClock(props.StepTime)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.SolidWhite)
    local image = props.Image or "rbxassetid://14813420032"

    local shineSet = scope:Computed(function(use, scope: typeof(scope))
        local count = use(props.Count) or 2
        return table.create(count, true)
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Disabled) then
                    local particles = {}

                    local function updateParticle(index, particle, now, count, transparency)
                        local progress = (now / 3 + (index - 1) / count) % 1
                        local alpha = math.sin(progress * math.pi / 2)
                        particle.Image.Size = particle.StartSize:Lerp(particle.EndSize, alpha)
                        particle.Image.ImageTransparency = 1 - (math.sin(progress * math.pi) * 0.8 * (1 - transparency))
                    end

                    local function updateParticles()
                        local now = peek(osClock)
                        local count = peek(props.Count) or 2
                        if count == 0 then
                            return
                        end
                        local transparency = peek(props.Transparency) or 0
                        for index, particle in particles do
                            updateParticle(index, particle, now, count, transparency)
                        end
                    end

                    local children = scope:ForPairs(shineSet, function(use, scope, index: number)
                        local endSize = 1 + index * 0.2

                        local startSize = endSize * 0.25
                        startSize = UDim2.fromScale(startSize, startSize)
                        endSize = UDim2.fromScale(endSize, endSize)

                        local particleImage = scope:New "ImageLabel" {
                            Size = startSize,
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = image,
                            ImageColor3 = props.Color or props.ImageColor3,
                            ImageTransparency = 1,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = props.TransparencyGradient,
                                    Rotation = if props.StaticGradient
                                        then props.GradientRotation
                                        else scope:Computed(function(use, scope: typeof(scope))
                                            local gradientRotation = use(props.GradientRotation) or 90
                                            local sign = if index % 2 == 0 then -1 else 1
                                            return gradientRotation * sign
                                        end)
                                }
                            }
                        }
                        local particle = {
                            Image = particleImage,
                            StartSize = startSize,
                            EndSize = endSize
                        }
                        particles[index] = particle
                        updateParticle(
                            index,
                            particle,
                            peek(osClock),
                            peek(props.Count) or 2,
                            peek(props.Transparency) or 0
                        )
                        table.insert(scope, function()
                            if particles[index] == particle then
                                particles[index] = nil
                            end
                        end)
                        return index, particleImage
                    end)

                    -- One animation update per effect, with the same shared clock and
                    -- phase.
                    scope:Observer(osClock):onChange(updateParticles)
                    scope:Observer(props.Count):onChange(updateParticles)
                    scope:Observer(props.Transparency):onChange(updateParticles)
                    return children
                end
            end)
        }
    }
end
