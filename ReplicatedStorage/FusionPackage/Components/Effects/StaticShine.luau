local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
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

local _random = Random.new()
local shines = {
    -- "rbxassetid://14535996193",
    "rbxassetid://14813420032"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local _osClock = scope:OsClock(props.StepTime)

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
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:ForPairs(shineSet, function(use, scope, index: number)
                return index,
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = shines[(index - 1) % #shines + 1],
                        ImageColor3 = props.Color,

                        [Children] = {
                            UIGradient = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = props.Gradient,
                                        Transparency = props.TransparencyGradient,
                                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                                            local gradientRotation = use(props.GradientRotation) or 90
                                            local sign = if index % 2 == 0 then -1 else 1
                                            return gradientRotation * sign
                                        end)
                                    }
                                end
                            end)
                        }
                    }
            end)
        }
    }
end
