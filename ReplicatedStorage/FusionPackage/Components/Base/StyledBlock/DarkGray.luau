local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

export type Properties = {
    Active: index<StyledBlock.Properties, "Active">,
    AnchorPoint: index<StyledBlock.Properties, "AnchorPoint">,
    AutomaticSize: index<StyledBlock.Properties, "AutomaticSize">,
    BackgroundColor3: index<StyledBlock.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<StyledBlock.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<StyledBlock.Properties, "ClipsDescendants">,
    Content: index<StyledBlock.Properties, "Content">,
    CornerRadius: index<StyledBlock.Properties, "CornerRadius">,
    FillDirection: index<StyledBlock.Properties, "FillDirection">,
    HorizontalAlignment: index<StyledBlock.Properties, "HorizontalAlignment">,
    HorizontalFlex: index<StyledBlock.Properties, "HorizontalFlex">,
    Interactable: index<StyledBlock.Properties, "Interactable">,
    ItemLineAlignment: index<StyledBlock.Properties, "ItemLineAlignment">,
    LayoutOrder: index<StyledBlock.Properties, "LayoutOrder">,
    Overlay: index<StyledBlock.Properties, "Overlay">,
    Padding: index<StyledBlock.Properties, "Padding">,
    Position: index<StyledBlock.Properties, "Position">,
    Rotation: index<StyledBlock.Properties, "Rotation">,
    Size: index<StyledBlock.Properties, "Size">,
    SortOrder: index<StyledBlock.Properties, "SortOrder">,
    StrokeTransparency: Fusion.UsedAs<number>?,
    Styling: index<StyledBlock.Properties, "Styling">,
    VerticalAlignment: index<StyledBlock.Properties, "VerticalAlignment">,
    VerticalFlex: index<StyledBlock.Properties, "VerticalFlex">,
    Visible: index<StyledBlock.Properties, "Visible">,
    Wraps: index<StyledBlock.Properties, "Wraps">,
    ZIndex: index<StyledBlock.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.DarkerGray,
    StrokeColor = Colors.DarkGray,
    BackgroundTransparency = 0,
    StrokeTransparency = 0.25,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _hasGradient = scope:IsValid(props.Gradient, "ColorSequence")

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -110,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = props.StrokeColor,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100
            }),
            scope:Stroke({
                Thickness = 2,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100
            })
        }
    }))
end
