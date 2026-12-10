local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

type Properties = {
    Name: Fusion.UsedAs<string>?,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    Rotation: Fusion.UsedAs<number>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,

    Content: Fusion.Child?,
    OffsetPosition: Fusion.UsedAs<UDim2>?,
    OffsetRotation: Fusion.UsedAs<UDim2>?,
    OffsetAnchorPoint: Fusion.UsedAs<Vector2>?,

    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(),
    BackgroundTransparency = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local props = Utils.merge(DefaultProperties, props)

    return scope:New "Frame" {
        Name = props.Name,
        Size = props.Size,
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency,
        BackgroundColor3 = props.BackgroundColor3,
        ClipsDescendants = props.ClipsDescendants,
        Interactable = props.Interactable,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "Frame" {
                Size = scope:Switch(props.AutomaticSize)({
                    Default = UDim2.fromScale(1, 1),
                    [Enum.AutomaticSize.X] = UDim2.fromScale(0, 1),
                    [Enum.AutomaticSize.Y] = UDim2.fromScale(1, 0),
                    [Enum.AutomaticSize.XY] = UDim2.new()
                }),
                AutomaticSize = props.AutomaticSize,
                Position = props.OffsetPosition,
                Rotation = props.OffsetRotation,
                AnchorPoint = props.OffsetAnchorPoint,
                BackgroundTransparency = 1,

                [Children] = {
                    props.Content
                }
            }
        }
    }
end
