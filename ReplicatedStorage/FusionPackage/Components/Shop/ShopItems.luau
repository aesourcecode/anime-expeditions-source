local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    ShopItem = require(Package.Components.Shop.ShopItem),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    ShopStates: ShopDataProcessor.State,
    Intro: Fusion.UsedAs<number>,
    ItemProcessor: typeof(ShopItemProcessor)?,
    OnPurchase: (number, number?) -> (),
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Item Search
    local searchText = scope:Value("")
    local sort = scope:Value("Default")
    local shopStates = props.ShopStates
    local itemProcessor = props.ItemProcessor or ShopItemProcessor
    local function displayName(asset)
        return Dependencies.Information:GetAssetDisplayName(asset)
    end
    local ordered = scope:Output(Catalog.OrderItems, shopStates.Items, searchText, sort, displayName)
    scope:Observer(shopStates.ShopKey):onChange(function()
        searchText:set("")
    end)

    return scope:Block({
        Name = "ShopItems",
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
            Toolbar = scope:Block({
                Size = UDim2.new(1, 0, 0, 40),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),

                [Children] = {
                    scope:TextBox({
                        Size = UDim2.fromOffset(0, 40),
                        Text = searchText,
                        TextSize = 16,
                        Icon = Images.Icons_26px.Search,
                        PlaceholderText = "Search items...",

                        [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                    }),
                    scope:PrimaryButton({
                        Name = "SortItems",
                        Size = UDim2.fromOffset(144, 40),
                        Text = scope:Computed(function(use)
                            return "Sort: " .. use(sort)
                        end),
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            sort:set(if peek(sort) == "Default" then "Name" else "Default")
                        end
                    })
                }
            }),
            Items = scope:DarkGrayVirtualGrid({
                Size = UDim2.fromScale(1, 0),
                BackgroundColor3 = Colors.Black,
                Intro = props.Intro,
                LayoutOrder = 10,
                ItemWidth = 230,
                ItemHeight = 320,
                ItemPadding = 16,
                ItemCount = scope:Length(ordered),

                RenderItem = function(scope: typeof(scope), index)
                    local itemIndex = scope:KeyOf(ordered, index)
                    local itemStates = itemProcessor(scope, {
                        ShopStates = shopStates,
                        Info = scope:KeyOf(shopStates.Items, itemIndex)
                    })
                    return scope:ShopItem({
                        Size = UDim2.fromOffset(230, 320),
                        ItemStates = itemStates,
                        OnPurchase = function(amount)
                            if not peek(props.Disabled) then
                                props.OnPurchase(peek(itemIndex), amount)
                            end
                        end
                    })
                end,

                [Children] = {
                    scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 1),
                        Text = "No items found.",
                        TextSize = 18,
                        Visible = scope:IsEqual(scope:Length(ordered), 0)
                    })
                }
            })
        }
    })
end
