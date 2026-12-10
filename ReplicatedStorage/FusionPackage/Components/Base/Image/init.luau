local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Name: Fusion.UsedAs<string>?,
    Size: Fusion.UsedAs<UDim2>?,
    SizeConstraint: Fusion.UsedAs<Enum.SizeConstraint>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    Rotation: Fusion.UsedAs<number>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Active: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,

    Image: Fusion.UsedAs<string>?,
    ImageWidth: Fusion.UsedAs<number>?,
    ImageHeight: Fusion.UsedAs<number>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ScaleType: Fusion.UsedAs<Enum.ScaleType>?,
    SliceCenter: Fusion.UsedAs<Rect>?,
    TileSize: Fusion.UsedAs<UDim2>?,
    SliceScale: Fusion.UsedAs<number>?,

    ImageGradient: Fusion.UsedAs<ColorSequence>?,
    GradientTransparency: Fusion.UsedAs<NumberSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    ImageOffset: Fusion.UsedAs<Vector2>?,
    ImageScale: Fusion.UsedAs<number>?,
    MirrorXAxis: Fusion.UsedAs<boolean>?,
    MirrorYAxis: Fusion.UsedAs<boolean>?,
    RandomMirroring: Vector2?,
    [any]: any
}
local random = Random.new()

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local imageGradient = props.ImageGradient
    local gradientTransparency = props.GradientTransparency
    local hasUIGradient = scope:Or(scope:IsValid(imageGradient), scope:IsValid(gradientTransparency))

    local imageScale = props.ImageScale or 1
    local imageOffset = props.ImageOffset or Vector2.zero
    local mirrorXAxis = props.MirrorXAxis
    local mirrorYAxis = props.MirrorYAxis
    local randomMirroring = props.RandomMirroring

    if randomMirroring then
        if randomMirroring.X ~= 0 and mirrorXAxis == nil then
            mirrorXAxis = random:NextNumber() > 0.5
        end
        if randomMirroring.Y ~= 0 and mirrorYAxis == nil then
            mirrorYAxis = random:NextNumber() > 0.5
        end
    end

    return scope:New "ImageLabel" {
        Name = props.Name,
        Size = props.Size or UDim2.new(),
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        BackgroundColor3 = props.BackgroundColor3,
        Image = scope:Fallback(props.Image, ""),
        ImageColor3 = props.ImageColor3,
        ImageTransparency = props.ImageTransparency,
        ScaleType = props.ScaleType or Enum.ScaleType.Crop,
        TileSize = props.TileSize,
        SliceCenter = props.SliceCenter,
        SliceScale = props.SliceScale,
        ImageRectSize = props.ImageRectSize or scope:Computed(function(use, scope: typeof(scope))
            local imageWidth, imageHeight = use(props.ImageWidth), use(props.ImageHeight)
            if not imageWidth or not imageHeight then
                return Vector2.zero
            end

            local mirrorXAxis = use(mirrorXAxis)
            local mirrorYAxis = use(mirrorYAxis)
            local imageScale = use(imageScale)

            if mirrorXAxis then
                imageWidth *= -1
            end
            if mirrorYAxis then
                imageHeight *= -1
            end
            return Vector2.new(imageWidth * imageScale, imageHeight * imageScale)
        end),
        ImageRectOffset = props.ImageRectOffset or scope:Computed(function(use, scope: typeof(scope))
            local imageWidth, imageHeight = use(props.ImageWidth), use(props.ImageHeight)
            if not imageWidth or not imageHeight then
                return Vector2.zero
            end

            local imageOffset = use(imageOffset)
            local mirrorXAxis = use(mirrorXAxis)
            local mirrorYAxis = use(mirrorYAxis)
            local imageScale = use(imageScale)
            local x, y = 0, 0

            if mirrorXAxis then
                x = imageWidth
            end
            if mirrorYAxis then
                y = imageHeight
            end

            local xSign = if mirrorXAxis then -1 else 1
            local ySign = if mirrorYAxis then -1 else 1
            local xScaleOffset = imageWidth * (1 - imageScale) * xSign / 2
            local yScaleOffset = imageHeight * (1 - imageScale) * ySign / 2
            local xOffset = -imageOffset.X * imageWidth * imageScale * xSign / 4
            local yOffset = -imageOffset.Y * imageWidth * imageScale * ySign / 4
            return Vector2.new(x + xOffset + xScaleOffset, y + yOffset + yScaleOffset)
        end),
        ClipsDescendants = props.ClipsDescendants,
        Interactable = props.Interactable,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Active = props.Active,
        Visible = props.Visible,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children],

            UIGradient = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasUIGradient) then
                    return
                end

                return scope:New "UIGradient" {
                    Color = scope:Fallback(imageGradient, Colors.Gradients.SolidWhite),
                    Transparency = gradientTransparency,
                    Rotation = props.GradientRotation
                }
            end)
        }
    }
end
