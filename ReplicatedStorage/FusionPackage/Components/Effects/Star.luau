local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

export type Properties = {
    Color: Fusion.UsedAs<Color3>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Transparency: Fusion.UsedAs<number>,
    TransparencyGradient: Fusion.UsedAs<NumberSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    Count: Fusion.UsedAs<number>,
    StepTime: number?,
    [any]: any
}

local random = Random.new()

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local osClock = scope:OsClock(props.StepTime)

    local shineSet = scope:Computed(function(use, scope: typeof(scope))
        local count = use(props.Count) or 2
        return table.create(count, true)
    end)
    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        local gradient = use(props.Gradient)
        local transparencyGradient = use(props.TransparencyGradient)
        return gradient ~= nil or transparencyGradient ~= nil
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:ForPairs(shineSet, function(use, scope, index: number)
                local particleTransparency = random:NextNumber(0.8, 1)
                local endSize = 1.2

                local startSize = endSize * 0.2
                startSize = UDim2.fromScale(startSize, startSize)
                endSize = UDim2.fromScale(endSize, endSize)

                local delta = scope:Computed(function(use, scope: typeof(scope))
                    local count = use(props.Count) or 2
                    return (index - 1) / count
                end)
                local size = scope:Computed(function(use, scope: typeof(scope))
                    local osClock = use(osClock)
                    local delta = use(delta)
                    local progress = (osClock / 2 + delta) % 1
                    local alpha = math.sin(progress * math.pi / 2)
                    return startSize:Lerp(endSize, alpha)
                end)

                return index,
                    scope:New "ImageLabel" {
                        Size = size,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = Images.SkillTree.Node.Star,
                        ImageColor3 = props.Color,
                        ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                            local tansparency = use(props.Transparency)
                            local osClock = use(osClock)
                            local delta = use(delta)
                            local progress = (osClock / 2 + delta) % 1
                            return 1 - (math.sin(progress * math.pi) * particleTransparency * (1 - tansparency))
                        end),

                        [Children] = {
                            UIGradient = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = props.Gradient,
                                        Transparency = props.TransparencyGradient,
                                        Rotation = props.GradientRotation or 90
                                    }
                                end
                            end)
                        }
                    }
            end)
        }
    }
end
