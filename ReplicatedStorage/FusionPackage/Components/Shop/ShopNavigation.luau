local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    Shops: Fusion.UsedAs<{ [string]: any }>,
    Selected: Fusion.Value<string?>,
    Allowed: Fusion.UsedAs<{ [string]: boolean }>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    TextSize: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Search and Layout
    local searchText = scope:Value("")
    local canvasPosition = scope:Value(Vector2.zero)
    local ordered = scope:Output(Catalog.OrderSubShops, props.Shops, props.Allowed, searchText)
    local frame = scope:Value()
    local size = scope:PropertyOf(frame, "AbsoluteSize")
    local scale = scope:Computed(function(use)
        local size = use(size)
        return if size and size.X > 0 then size.X / 240 else 1
    end)
    scope:Observer(searchText):onChange(function()
        canvasPosition:set(Vector2.zero)
    end)

    return frame:set(scope:StyledBlock({
        Name = "SubShops",
        Size = UDim2.new(0, 240, 1, 0),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 12),

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            scope:TextBox({
                Size = UDim2.new(1, 0, 0, 40),
                Text = searchText,
                TextSize = 16,
                Icon = Images.Icons_26px.Search,
                PlaceholderText = "Find a shop..."
            }),
            scope:VirtualScroller({
                Size = UDim2.fromScale(1, 0),
                ItemCount = scope:Length(ordered),
                ItemHeight = 56,
                ItemPadding = 10,
                UIScale = scale,
                CanvasPosition = canvasPosition,
                ScrollBarThickness = 4,
                ScrollBarImageColor3 = Colors.White,
                LayoutOrder = 10,

                RenderItem = function(scope: typeof(scope), index)
                    local key = scope:KeyOf(ordered, index)
                    local isSelected = scope:IsEqual(props.Selected, key)
                    return scope:PrimaryButton({
                        Name = "SubShop",
                        Size = UDim2.new(1, -4, 0, 56),
                        AnchorPoint = Vector2.zero,
                        Text = scope:Fallback(scope:KeyOf(props.Shops, key, "Name"), key),
                        TextSize = props.TextSize or 20,
                        Gradient = scope:Switch(isSelected)({
                            [true] = props.Gradient,
                            [false] = Colors.Gradients.DarkGrey
                        }),
                        TextTransparency = scope:Switch(isSelected)({
                            [true] = 0,
                            [false] = 0.15
                        }),
                        Outlined = isSelected,

                        [OnEvent("Activated")] = function()
                            props.Selected:set(peek(key))
                        end
                    })
                end,

                [Children] = {
                    scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6),
                        PaddingLeft = UDim.new(0, 6),
                        PaddingRight = UDim.new(0, 8)
                    }
                }
            })
        },
        Styling = scope:RoundFrame({
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.DarkerGray,
            CornerRadius = Constants.CornerRadius.Menu,
            CornerPosition = Vector2.new(0, 1)
        }),
        Overlay = scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 1),
            Text = "No shops found.",
            TextSize = 16,
            Visible = scope:IsEqual(scope:Length(ordered), 0)
        })
    }))
end
