local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local _Themes = script:GetChildren()
local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image)
}

type Theme = "Default" | "Fishing" | "Dotted"
export type Properties = {
    Active: index<Image.Properties, "Active">,
    AnchorPoint: index<Image.Properties, "AnchorPoint">,
    AutomaticSize: index<Image.Properties, "AutomaticSize">,
    BackgroundColor3: index<Image.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<Image.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<Image.Properties, "ClipsDescendants">,
    GradientRotation: index<Image.Properties, "GradientRotation">,
    GradientTransparency: index<Image.Properties, "GradientTransparency">,
    Image: index<Image.Properties, "Image">,
    ImageColor3: index<Image.Properties, "ImageColor3">,
    ImageGradient: index<Image.Properties, "ImageGradient">,
    ImageHeight: index<Image.Properties, "ImageHeight">,
    ImageOffset: index<Image.Properties, "ImageOffset">,
    ImageScale: index<Image.Properties, "ImageScale">,
    ImageTransparency: index<Image.Properties, "ImageTransparency">,
    ImageWidth: index<Image.Properties, "ImageWidth">,
    Interactable: index<Image.Properties, "Interactable">,
    LayoutOrder: index<Image.Properties, "LayoutOrder">,
    MirrorXAxis: index<Image.Properties, "MirrorXAxis">,
    MirrorYAxis: index<Image.Properties, "MirrorYAxis">,
    Name: index<Image.Properties, "Name">,
    Position: index<Image.Properties, "Position">,
    RandomMirroring: index<Image.Properties, "RandomMirroring">,
    Rotation: index<Image.Properties, "Rotation">,
    ScaleType: index<Image.Properties, "ScaleType">,
    Size: index<Image.Properties, "Size">,
    SizeConstraint: index<Image.Properties, "SizeConstraint">,
    SliceCenter: index<Image.Properties, "SliceCenter">,
    SliceScale: index<Image.Properties, "SliceScale">,
    Theme: Fusion.UsedAs<Theme>?,
    TileSize: index<Image.Properties, "TileSize">,
    ZIndex: index<Image.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Theme = "Default"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local constructor = scope:ChildOf(script, props.Theme)

    return scope:Frame(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:Construct(
                constructor,
                Utils.merge(props, {
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.new(),
                    AnchorPoint = Vector2.zero,
                    [Children] = {}
                })
            )
        }
    }))
end
