local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local component = scope:Value()

    table.insert(
        scope,
        task.delay(0, function()
            scope:ShineSwipe({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = "rbxassetid://138324987853875",
                ImageTransparency = props.ImageTransparency,
                Lifetime = 2,
                Rotation = -90,
                ZIndex = -100,
                Parent = component
            })
        end)
    )

    return component:set(scope:New "ImageLabel" {
        Size = props.Size or UDim2.fromOffset(320, 320),
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        Image = "rbxassetid://138324987853875",
        ImageColor3 = props.ImageColor3,
        ImageTransparency = props.ImageTransparency,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children]
        }
    })
end
