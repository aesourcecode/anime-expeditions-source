local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Count: number?,
    Scale: number?,
    Speed: number?,
    StepTime: number?,

    Text: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    TextTransparency: Fusion.UsedAs<number>?,
    TextColor3: Fusion.UsedAs<Color3>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local basePosition = props.Position
    local osClock = scope:OsClock(if props.StepTime ~= nil then props.StepTime else 1 / 60)
    local speed = props.Speed or 1
    local absoluteSize = scope:Value()

    local width = scope:Computed(function(use, scope: typeof(scope))
        local absoluteSize = use(absoluteSize) or Vector2.zero
        local scale = use(props.Scale) or 1
        return absoluteSize.X / scale
    end)
    local hasTextGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(props.TextGradient) == "ColorSequence")
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Position = scope:Computed(function(use, scope: typeof(scope))
            local width = use(width)
            local osClock = use(osClock)
            local speed = use(speed)
            local basePosition = use(basePosition)

            local progress = (osClock / 6 * speed) % 1
            local scrollPosition = UDim2.fromOffset(width * progress - width, 0)

            if basePosition then
                return basePosition + scrollPosition
            end
            return scrollPosition
        end),
        AnchorPoint = props.AnchorPoint,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal
            },
            scope:ForPairs(table.create(props.Count or 8, true), function(use, scope: typeof(scope), index: number)
                return index,
                    scope:New "TextLabel" {
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = 1,
                        Text = props.Text,
                        TextSize = props.TextSize,
                        TextColor3 = props.TextColor3,
                        TextTransparency = props.TextTransparency,
                        RichText = true,
                        FontFace = props.FontFace
                            or Font.fromName("Montserrat", Enum.FontWeight.Heavy, Enum.FontStyle.Italic),

                        [Out("AbsoluteSize")] = if index == 1 then absoluteSize else nil,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasTextGradient) then
                                return scope:New "UIGradient" {
                                    Color = props.TextGradient,
                                    Rotation = props.GradientRotation
                                }
                            end
                        end)
                    }
            end)
        }
    }
end
