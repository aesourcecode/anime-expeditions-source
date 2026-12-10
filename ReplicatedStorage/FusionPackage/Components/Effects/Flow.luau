local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Velocity: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Transparency: Fusion.UsedAs<number>?,
    GradientTransparency: Fusion.UsedAs<NumberSequence>?,
    Length: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local velocity = props.Velocity or 0.1
    local length = props.Length or 1
    local segments = math.max(math.round(1 / length) * 2, 2)
    local offset = math.random()

    local osClock = scope:OsClock()
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        local velocity = use(velocity)
        return (osClock * velocity + offset) % 1
    end)

    return scope:New "CanvasGroup" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIGradient" {
                Transparency = props.GradientTransparency or NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Color = props.Gradient
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(length, 1),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local progress = use(progress)
                    return UDim2.fromScale(progress * length, 0)
                end),
                AnchorPoint = Vector2.new(1, 0),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIListLayout" {
                        FillDirection = Enum.FillDirection.Horizontal
                    },
                    scope:ForPairs(table.create(segments, true), function(use, scope: typeof(scope), index)
                        return index,
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://11331510551",
                                ImageTransparency = props.Transparency,
                                ImageColor3 = props.Color
                            }
                    end)
                }
            }
        }
    }
end
