local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Parameters = {
    Image = "rbxassetid://82262960314816",
    ImageSize = Vector2.new(720, 115),

    Start = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.75, 0),
        NumberSequenceKeypoint.new(1, 1)
    }),
    Blend = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.25, 0),
        NumberSequenceKeypoint.new(0.75, 0),
        NumberSequenceKeypoint.new(1, 1)
    })
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,

    Velocity: Fusion.UsedAs<number>?,
    Progress: Fusion.UsedAs<number>?,
    Transparency: Fusion.UsedAs<number>?,
    Length: number?,
    Index: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local velocity = props.Velocity or 0.1
    local length = 1 + math.random()
    local offset = math.random()
    local viewportSize = scope:ViewportSize()

    local osClock = scope:OsClock(false)
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        local velocity = use(velocity)
        local progress = use(props.Progress) or 0
        local viewportSize = use(viewportSize) or Vector2.one
        local alpha = progress / -viewportSize.X * velocity * 30
        return (osClock * velocity + offset + alpha) % 1
    end)

    return scope:New "Frame" {
        Size = props.Size or Parameters.Size,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(length, 1),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local progress = use(progress)
                    return UDim2.fromOffset(progress * Parameters.ImageSize.X, 0)
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:ForPairs(table.create(2, true), function(use, scope: typeof(scope), index)
                        return index,
                            scope:New "ImageLabel" {
                                Size = if index == 1
                                    then UDim2.fromScale(1, 1)
                                    else UDim2.new(0, Parameters.ImageSize.X, 1),
                                AnchorPoint = if index == 2 then Vector2.xAxis else nil,
                                BackgroundTransparency = 1,
                                Image = Parameters.Image,
                                ImageTransparency = props.ImageTransparency,
                                ScaleType = Enum.ScaleType.Tile,
                                TileSize = UDim2.fromOffset(Parameters.ImageSize.X, Parameters.ImageSize.Y),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Transparency = scope:Computed(function(use, scope: typeof(scope))
                                            local index = use(props.Index)
                                            if index == 1 then
                                                return Parameters.Start
                                            end
                                            return Parameters.Blend
                                        end),
                                        Rotation = 90
                                    }
                                }
                            }
                    end)
                }
            }
        }
    }
end
