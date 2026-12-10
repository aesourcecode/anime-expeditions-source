local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = Block,
    Sizeless = require(Package.Components.Base.Sizeless)
}
export type Properties = {
    Active: index<Block.Properties, "Active">,
    AnchorPoint: index<Block.Properties, "AnchorPoint">,
    AutomaticSize: index<Block.Properties, "AutomaticSize">,
    BackgroundColor3: index<Block.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<Block.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<Block.Properties, "ClipsDescendants">,
    FillDirection: index<Block.Properties, "FillDirection">,
    HorizontalAlignment: index<Block.Properties, "HorizontalAlignment">,
    HorizontalFlex: index<Block.Properties, "HorizontalFlex">,
    Interactable: index<Block.Properties, "Interactable">,
    ItemLineAlignment: index<Block.Properties, "ItemLineAlignment">,
    LayoutOrder: index<Block.Properties, "LayoutOrder">,
    Padding: index<Block.Properties, "Padding">,
    Position: index<Block.Properties, "Position">,
    Rotation: index<Block.Properties, "Rotation">,
    Size: index<Block.Properties, "Size">,
    SortOrder: index<Block.Properties, "SortOrder">,
    VerticalAlignment: index<Block.Properties, "VerticalAlignment">,
    VerticalFlex: index<Block.Properties, "VerticalFlex">,
    Visible: index<Block.Properties, "Visible">,
    Wraps: index<Block.Properties, "Wraps">,
    ZIndex: index<Block.Properties, "ZIndex">,

    Content: Fusion.Child?,
    Styling: Fusion.Child?,
    Overlay: Fusion.Child?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}

local function getContentSize(automaticSize)
    if automaticSize == Enum.AutomaticSize.X then
        return UDim2.fromScale(0, 1)
    elseif automaticSize == Enum.AutomaticSize.Y then
        return UDim2.fromScale(1, 0)
    elseif automaticSize == Enum.AutomaticSize.None then
        return UDim2.fromScale(1, 1)
    end
    return UDim2.new()
end

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, Components)
    local content
    if props.Content ~= nil then
        local contentProps: Properties = table.clone(props)
        contentProps[Keys.Tooltip] = nil
        local automaticSize = contentProps.AutomaticSize
        contentProps.Size = if Utils.isState(automaticSize)
            then scope:Computed(function(use)
                return getContentSize(use(automaticSize))
            end)
            else getContentSize(automaticSize)
        contentProps.Position = UDim2.new()
        contentProps.AnchorPoint = Vector2.zero
        contentProps.BackgroundTransparency = 1
        contentProps.ZIndex = 0
        contentProps[Children] = props.Content
        content = scope:Block(contentProps)
    end

    props.BackgroundTransparency = 1
    props[Children] = {
        props[Children],
        Content = content,
        Styling = if props.Styling ~= nil
            then scope:Sizeless({
                Name = "Styling",
                ZIndex = -100,
                [Children] = props.Styling
            })
            else nil,
        Overlay = if props.Overlay ~= nil
            then scope:Sizeless({
                Name = "Overlay",
                ZIndex = 100,
                [Children] = props.Overlay
            })
            else nil
    }
    return scope:Block(props)
end
