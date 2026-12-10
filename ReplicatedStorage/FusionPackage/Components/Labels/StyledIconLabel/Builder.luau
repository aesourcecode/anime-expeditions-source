local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
const BuilderIcon = require(Package.Components.Icons.BuilderIcon)
local Components = {
    BuilderIcon = BuilderIcon,
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
}

-- Read the canonical leaf without a runtime import. Its shared block/text field types are
-- identical, but indexing their intersection duplicates recursive Fusion state graphs.
type StyledBlockProperties = typeof((function()
    const StyledBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock")
    return {} :: StyledBlock.Properties
end)())

export type Properties = {
    Active: index<StyledIconLabel.Properties, "Active">,
    AnchorPoint: index<StyledBlockProperties, "AnchorPoint">,
    AutoLocalize: index<StyledIconLabel.Properties, "AutoLocalize">,
    AutomaticSize: index<StyledBlockProperties, "AutomaticSize">,
    BackgroundColor3: index<StyledBlockProperties, "BackgroundColor3">,
    BackgroundTransparency: index<StyledBlockProperties, "BackgroundTransparency">,
    ClipsDescendants: index<StyledIconLabel.Properties, "ClipsDescendants">,
    Content: index<StyledIconLabel.Properties, "Content">,
    CornerRadius: index<StyledIconLabel.Properties, "CornerRadius">,
    FillDirection: index<StyledIconLabel.Properties, "FillDirection">,
    Font: index<StyledIconLabel.Properties, "Font">,
    FontFace: index<StyledIconLabel.Properties, "FontFace">,
    Gradient: index<StyledIconLabel.Properties, "Gradient">,
    GradientRotation: index<StyledIconLabel.Properties, "GradientRotation">,
    GradientTransparency: index<StyledIconLabel.Properties, "GradientTransparency">,
    HorizontalAlignment: index<StyledIconLabel.Properties, "HorizontalAlignment">,
    HorizontalFlex: index<StyledIconLabel.Properties, "HorizontalFlex">,
    Icon: index<StyledIconLabel.Properties, "Icon">,
    IconGradient: index<StyledIconLabel.Properties, "IconGradient">,
    IconSize: index<StyledIconLabel.Properties, "IconSize">,
    Interactable: index<StyledIconLabel.Properties, "Interactable">,
    ItemLineAlignment: index<StyledIconLabel.Properties, "ItemLineAlignment">,
    Label: index<StyledIconLabel.Properties, "Label">,
    LayoutOrder: index<StyledBlockProperties, "LayoutOrder">,
    LineHeight: index<StyledIconLabel.Properties, "LineHeight">,
    LineJoinMode: index<StyledIconLabel.Properties, "LineJoinMode">,
    MaxVisibleGraphemes: index<StyledIconLabel.Properties, "MaxVisibleGraphemes">,
    Overlay: index<StyledIconLabel.Properties, "Overlay">,
    Padding: index<StyledIconLabel.Properties, "Padding">,
    PaddingLeft: index<StyledIconLabel.Properties, "PaddingLeft">,
    PaddingRight: index<StyledIconLabel.Properties, "PaddingRight">,
    Position: index<StyledBlockProperties, "Position">,
    RichText: index<StyledIconLabel.Properties, "RichText">,
    Rotation: index<StyledIconLabel.Properties, "Rotation">,
    Size: index<StyledBlockProperties, "Size">,
    SortOrder: index<StyledIconLabel.Properties, "SortOrder">,
    StrokeColor: index<StyledIconLabel.Properties, "StrokeColor">,
    StrokeGradient: index<StyledIconLabel.Properties, "StrokeGradient">,
    StrokeGradientRotation: index<StyledIconLabel.Properties, "StrokeGradientRotation">,
    StrokeSizingMode: index<StyledIconLabel.Properties, "StrokeSizingMode">,
    StrokeThickness: index<StyledIconLabel.Properties, "StrokeThickness">,
    StrokeThicknessAmplifier: index<StyledIconLabel.Properties, "StrokeThicknessAmplifier">,
    StrokeTransparency: index<StyledIconLabel.Properties, "StrokeTransparency">,
    StyledBlockConstructor: index<StyledIconLabel.Properties, "StyledBlockConstructor">,
    Styling: index<StyledIconLabel.Properties, "Styling">,
    Text: index<StyledIconLabel.Properties, "Text">,
    TextColor3: index<StyledIconLabel.Properties, "TextColor3">,
    TextGradient: index<StyledIconLabel.Properties, "TextGradient">,
    TextScaled: index<StyledIconLabel.Properties, "TextScaled">,
    TextSize: index<StyledIconLabel.Properties, "TextSize">,
    TextTransparency: index<StyledIconLabel.Properties, "TextTransparency">,
    TextTruncate: index<StyledIconLabel.Properties, "TextTruncate">,
    TextWrapped: index<StyledIconLabel.Properties, "TextWrapped">,
    TextXAlignment: index<StyledIconLabel.Properties, "TextXAlignment">,
    TextYAlignment: index<StyledIconLabel.Properties, "TextYAlignment">,
    VerticalAlignment: index<StyledIconLabel.Properties, "VerticalAlignment">,
    VerticalFlex: index<StyledIconLabel.Properties, "VerticalFlex">,
    Visible: index<StyledIconLabel.Properties, "Visible">,
    Wraps: index<StyledIconLabel.Properties, "Wraps">,
    ZIndex: index<StyledBlockProperties, "ZIndex">,
    [any]: any,

    BuilderIcon: Fusion.UsedAs<Images.BuilderIcon>?,
    IconFilled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Padding = UDim.new(0, 8),
    IconFilled = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasIcon = scope:IsValid(props.BuilderIcon)
    local paddingLeft = scope:Fallback(
        props.PaddingLeft,
        scope:Switch(hasIcon)({
            [true] = UDim.new(0, 8),
            [false] = props.PaddingRight
        })
    )

    return scope:StyledIconLabel(Utils.merge(props, {
        PaddingLeft = paddingLeft,

        Content = scope:Computed(function(use, scope: typeof(scope))
            if use(hasIcon) then
                return scope:BuilderIcon({
                    Size = UDim2.fromOffset(16, 16),
                    Icon = props.BuilderIcon,
                    Filled = props.IconFilled,
                    ImageGradient = scope:Fallback(props.IconGradient, props.Gradient)
                } :: BuilderIcon.Properties)
            end
        end)
    }))
end
