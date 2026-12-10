local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local castToState = require("@packages/Fusion").castToState

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = Image.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string?>,
    Disabled: Fusion.UsedAs<boolean>?,
    Shining: Fusion.UsedAs<boolean>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?
}
local DefaultProperties = {
    ScaleType = Enum.ScaleType.Fit,
    ImageTransparency = 0,
    ImageColor3 = Colors.White
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local hasShine = if props.Shining then scope:IsValid(assetStates.IconShine, "string") else nil
    local imageColor = props.ImageColor3
    if castToState(props.Disabled) then
        imageColor = scope:Switch(props.Disabled)({
            Default = props.ImageColor3,
            [true] = scope:Lerp(props.ImageColor3, Colors.Black, 0.5)
        })
    elseif props.Disabled == true then
        imageColor = if typeof(props.ImageColor3) == "Color3"
            then props.ImageColor3:Lerp(Colors.Black, 0.5)
            else scope:Lerp(props.ImageColor3, Colors.Black, 0.5)
    end

    local hasReactiveMirroring = castToState(props.MirrorXAxis) or castToState(props.MirrorYAxis)

    return scope:Image(Utils.merge(props, {
        Size = UDim2.fromScale(3 / 2, 3 / 2),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = if assetStates.Image == nil then "" else assetStates.Image,
        ImageColor3 = imageColor,

        -- Image Mirroring (only supports the newer 240x item images for now)
        ImageRectSize = if hasReactiveMirroring
            then scope:Computed(function(use, scope: typeof(scope))
                local mirrorXAxis = use(props.MirrorXAxis)
                local mirrorYAxis = use(props.MirrorYAxis)
                local x, y = 0, 0

                if mirrorXAxis or mirrorYAxis then
                    x, y = 240, 240
                end
                if mirrorXAxis then
                    x = -240
                end
                if mirrorYAxis then
                    y = -240
                end
                return Vector2.new(x, y)
            end)
            else Vector2.new(
                if props.MirrorXAxis then -240 elseif props.MirrorYAxis then 240 else 0,
                if props.MirrorYAxis then -240 elseif props.MirrorXAxis then 240 else 0
            ),
        ImageRectOffset = if hasReactiveMirroring
            then scope:Computed(function(use, scope: typeof(scope))
                local mirrorXAxis = use(props.MirrorXAxis)
                local mirrorYAxis = use(props.MirrorYAxis)
                local x, y = 0, 0

                if mirrorXAxis then
                    x = 240
                end
                if mirrorYAxis then
                    y = 240
                end
                return Vector2.new(x, y)
            end)
            else Vector2.new(if props.MirrorXAxis then 240 else 0, if props.MirrorYAxis then 240 else 0),

        [Children] = {
            props[Children],

            Shine = if props.Shining
                then scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Shining) and use(hasShine) then
                        return scope:Image(Utils.merge(props, {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.new(),
                            AnchorPoint = Vector2.zero,
                            Image = assetStates.IconShine,
                            ZIndex = -1000,

                            [Children] = scope:GradientShine({
                                Speed = 0.5,
                                Interval = 1,
                                Rotation = 45
                            })
                        }))
                    end
                end)
                else nil
        }
    }))
end
