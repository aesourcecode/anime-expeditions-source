local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    FullLength: Fusion.UsedAs<boolean>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Title"
        }))

    local titleText = scope:KeyOf(assetStates.Info, "TitleText")
    local images = scope:KeyOf(assetStates.Info, "Images")
    local _isAnimated = scope:IsValid(images)

    local textFormatter = scope:KeyOf(assetStates.Info, "Formatter")
    local formattedText = scope:Computed(function(use, scope: typeof(scope))
        local textFormatter = use(textFormatter)
        if textFormatter then
            local titleData = use(assetStates.Data)
            if titleData then
                local isFullLength = use(props.FullLength)
                return textFormatter(titleData, isFullLength)
            end
            return use(assetStates.Name)
        end
        return use(titleText)
    end)

    -- New Design
    local titleBadge = scope:KeyOf(assetStates.Info, "BadgeImage")
    local titleDecal = scope:KeyOf(assetStates.Info, "DecalImage")
    local titleFillType = scope:Fallback(scope:KeyOf(assetStates.Info, "FillType"), "Default")
    local titleTextType = scope:Fallback(scope:KeyOf(assetStates.Info, "TextType"), "Default")

    local titleFillGradient = scope:Fallback(
        scope:KeyOf(assetStates.Info, "FillGradient"),
        scope:Computed(function(use, scope: typeof(scope))
            local titleGradient = use(assetStates.AssetGradient) or Colors.Gradients.White
            local keypoints = {}

            for _, keypoint: ColorSequenceKeypoint in titleGradient.Keypoints do
                local alpha = math.lerp(1, 0.5, keypoint.Time)
                table.insert(
                    keypoints,
                    ColorSequenceKeypoint.new(keypoint.Time, keypoint.Value:Lerp(Colors.Black, alpha))
                )
            end
            return ColorSequence.new(keypoints)
        end)
    )
    local badgeOffset = scope:Switch(titleBadge)({
        ["rbxassetid://131132916009462"] = UDim2.fromScale(0, -13 / 256 * 2), -- Vip
        ["rbxassetid://120883133604105"] = UDim2.fromScale(0, -10 / 256 * 2), -- PhoenixVids
        ["rbxassetid://98355281733740"] = UDim2.fromScale(0, -6 / 256 * 2) -- TowerOfGod
    })

    return Utils.merge(assetStates, {
        Badge = titleBadge,
        Decal = titleDecal,
        FillType = titleFillType,
        TextType = titleTextType,
        FillGradient = titleFillGradient,
        BadgeOffset = badgeOffset,

        TitleText = formattedText,
        AssetGradient = scope:Fallback(assetStates.AssetGradient, Colors.Gradients.White),
        TitleGradient = scope:Fallback(assetStates.AssetGradient, Colors.Gradients.White)
    })
end

export type State = typeof(processor())
return processor
