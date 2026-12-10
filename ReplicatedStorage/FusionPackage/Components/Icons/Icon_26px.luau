local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}

export type Properties = {
    Active: index<Image.Properties, "Active">,
    AnchorPoint: index<Image.Properties, "AnchorPoint">,
    AutomaticSize: index<Image.Properties, "AutomaticSize">,
    BackgroundColor3: index<Image.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<Image.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<Image.Properties, "ClipsDescendants">,
    GradientRotation: index<Image.Properties, "GradientRotation">,
    GradientTransparency: index<Image.Properties, "GradientTransparency">,
    Icon: Fusion.UsedAs<string>?,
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
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    Name: index<Image.Properties, "Name">,
    Position: index<Image.Properties, "Position">,
    RandomMirroring: index<Image.Properties, "RandomMirroring">,
    Rotation: index<Image.Properties, "Rotation">,
    ScaleType: index<Image.Properties, "ScaleType">,
    Size: index<Image.Properties, "Size">,
    SizeConstraint: index<Image.Properties, "SizeConstraint">,
    SliceCenter: index<Image.Properties, "SliceCenter">,
    SliceScale: index<Image.Properties, "SliceScale">,
    TileSize: index<Image.Properties, "TileSize">,
    ZIndex: index<Image.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(26, 26),
    ScaleType = Enum.ScaleType.Fit,
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Image(Utils.merge(props, {
        Image = scope:Fallback(props.Icon, ""),

        -- Image Mirroring (only supports 52x images for now)
        ImageRectSize = scope:Computed(function(use, scope: typeof(scope))
            local mirrorXAxis = use(props.MirrorXAxis)
            local mirrorYAxis = use(props.MirrorYAxis)
            local x, y = 0, 0

            if mirrorXAxis or mirrorYAxis then
                x, y = 52, 52
            end
            if mirrorXAxis then
                x = -52
            end
            if mirrorYAxis then
                y = -52
            end
            return Vector2.new(x, y)
        end),
        ImageRectOffset = scope:Computed(function(use, scope: typeof(scope))
            local mirrorXAxis = use(props.MirrorXAxis)
            local mirrorYAxis = use(props.MirrorYAxis)
            local x, y = 0, 0

            if mirrorXAxis then
                x = 52
            end
            if mirrorYAxis then
                y = 52
            end
            return Vector2.new(x, y)
        end)
    }))
end
