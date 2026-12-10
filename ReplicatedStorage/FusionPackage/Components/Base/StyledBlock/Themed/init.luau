local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local UICorner = require(Package.Components.Base.UICorner)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    UICorner = require(Package.Components.Base.UICorner)
}

type Theme =
    "Default"
    | "Clouds"
    | "Arcade"
    | "Crow"
    | "Outlined"
    | "SideGradient"
    | "Black"
    | "DarkGray"
    | "FutureGray"
    | "Color"
    | "Wood"
    | "Ink"
    | "Paper"
    | "PaperShadow"
    | "Water"
    | "DarkWater"
    | "QuestPaper"
    | "PixelGradient"
    | "BossRush"
    | "UIParticles"
    | "BlackGradient"
export type Properties = {
    Active: index<StyledBlock.Properties, "Active">,
    AnchorPoint: index<StyledBlock.Properties, "AnchorPoint">,
    AutomaticSize: index<StyledBlock.Properties, "AutomaticSize">,
    BackgroundColor3: index<StyledBlock.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<StyledBlock.Properties, "BackgroundTransparency">,
    BottomLeftRadius: index<UICorner.Properties, "BottomLeftRadius">,
    BottomRightRadius: index<UICorner.Properties, "BottomRightRadius">,
    ClipsDescendants: index<StyledBlock.Properties, "ClipsDescendants">,
    Content: index<StyledBlock.Properties, "Content">,
    CornerRadius: index<UICorner.Properties, "CornerRadius">,
    FillDirection: index<StyledBlock.Properties, "FillDirection">,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: Fusion.UsedAs<boolean>?,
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
    Styling: index<StyledBlock.Properties, "Styling">,
    Theme: Fusion.UsedAs<Theme>?,
    TopLeftRadius: index<UICorner.Properties, "TopLeftRadius">,
    TopRightRadius: index<UICorner.Properties, "TopRightRadius">,
    VerticalAlignment: index<StyledBlock.Properties, "VerticalAlignment">,
    VerticalFlex: index<StyledBlock.Properties, "VerticalFlex">,
    Visible: index<StyledBlock.Properties, "Visible">,
    Wraps: index<StyledBlock.Properties, "Wraps">,
    ZIndex: index<StyledBlock.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties: Properties = {
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local themedFrame = scope:ChildOf(script, props.Theme)
    local themedProps = table.clone(props)
    themedProps[Children] = nil

    return scope:StyledBlock(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:Construct(themedFrame, themedProps)
        }
    }))
end
