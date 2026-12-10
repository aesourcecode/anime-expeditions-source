local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

export type Properties = {
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()
local rawDotSet = table.create(64, true)
do
    for index in rawDotSet do
        local size = if random:NextInteger(1, 3) == 3 then 2 else 1
        local xOffset, yOffset = random:NextNumber(-0.1, 0.1), random:NextInteger(-0.1, 0.1)
        local delta = (index - 1) / #rawDotSet + (math.noise(0.01 * index) - 0.5) / 50

        rawDotSet[index] = {
            Size = size,
            XOffset = xOffset,
            YOffset = yOffset,
            Delta = delta
        }
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local isVisible = props.Enabled
    local color = props.Color
    local gradient = props.Gradient

    local osClock = scope:OsClock(1 / 45)

    local dotSet = scope:Computed(function(use, scope: typeof(scope))
        return if use(isVisible) then rawDotSet else {}
    end)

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
            return Color3.fromHSV(h, 1, v)
        end
        return Colors.White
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
            scope:ForPairs(dotSet, function(use, scope: Fusion.Scope, index: number, parameters)
                local xOffset, yOffset = parameters.XOffset, parameters.YOffset
                local size = parameters.Size
                local delta = parameters.Delta

                local instance = scope:New "Frame" {
                    Size = UDim2.fromOffset(size, size),
                    Position = scope:Computed(function(use, scope: typeof(scope))
                        local osClock = use(osClock)
                        local progress = (osClock / 12 + delta) % 1
                        local sin = math.sin(progress * math.pi * 0.5)
                        local sin2 = math.sin(progress * math.pi)
                        local theta = (sin * 1 + delta) * math.pi * 2
                        local r = 0.35 * sin2
                        local x = 0.5 + math.cos(theta) * r
                        local y = 0.8 + math.sin(theta) * r * 0.1 * sin2
                        y -= (1 - (math.cos(progress * math.pi))) / 2 * 0.6

                        return UDim2.fromScale(x + xOffset, y + yOffset)
                    end),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = dotColor,
                    BackgroundTransparency = scope:Computed(function(use, scope: typeof(scope))
                        local osClock = use(osClock)
                        local progress1 = (osClock / 12 + delta) % 1
                        local progress2 = (-osClock / 3 + delta) % 1
                        return 1 - (math.sin(progress2 * math.pi) * math.sin(progress1 * math.pi))
                    end),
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
                            Size = UDim2.fromScale(40, 40),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://10088313398",
                            ImageColor3 = glowColor,
                            ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                local osClock = use(osClock)
                                local progress1 = (osClock / 12 + delta) % 1
                                local progress2 = (-osClock / 3 + delta) % 1
                                return 1 - (math.sin(progress2 * math.pi) * math.sin(progress1 * math.pi) * 0.1)
                            end),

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
                return index, instance
            end)
        }
    }
end
