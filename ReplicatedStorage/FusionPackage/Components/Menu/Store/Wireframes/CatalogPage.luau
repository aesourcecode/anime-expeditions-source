local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local GamepassRow = require(Package.Components.Menu.Store.ScrollerItems.GamepassRow)
local ProductRow = require(Package.Components.Menu.Store.ScrollerItems.ProductRow)
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BundleCard = require(script.Parent.BundleCard),
    FeaturedCarousel = require(script.Parent.FeaturedCarousel)
}

export type Properties = Types.Actions & {
    Category: string,
    Layout: Fusion.UsedAs<{ any }>,
    Offers: { [string]: Types.Offer },
    FeaturedOffers: Fusion.UsedAs<{ Types.Offer }>,
    Columns: number,
    UIScale: Fusion.UsedAs<number>,
    CanvasPosition: Fusion.Value<Vector2>,
    Paused: Fusion.UsedAs<boolean>?,
    OnSelectionChanged: ((key: string?) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local uiScale = scope:Computed(function(use)
        return use(props.UIScale) or 1
    end)

    -- Definitions survive clock ticks and scrolling. Only visible rows create UI.
    local nativeProps = {
        Layout = props.Layout,
        OnPurchase = props.OnPurchase,
        OnGift = props.OnGift,
        OnPreview = props.OnPreview
    }
    local definitions = {
        ProductRow = table.freeze(ProductRow(nativeProps)),
        GamepassRow = table.freeze(GamepassRow(nativeProps))
    }
    local function measure(rowScope, row, height, minimum)
        local function updateHeight()
            local scale = peek(uiScale)
            if row.Parent and scale > 0 then
                height:set(math.max(minimum, math.ceil(row.AbsoluteSize.Y / scale)))
            end
        end
        table.insert(rowScope, row:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateHeight))
        table.insert(rowScope, rowScope:Observer(uiScale):onChange(updateHeight))
        return row
    end

    local function defineRow(entry)
        if entry.Type == "Featured" then
            local height = scope:Value(280)
            return table.freeze({
                ItemHeight = height,
                RenderItem = function(rowScope)
                    local rowScope = innerScope(rowScope, Fusion, State, Components)
                    local row = rowScope:FeaturedCarousel({
                        Offers = props.FeaturedOffers,
                        Now = props.Now,
                        Busy = props.Busy,
                        Paused = props.Paused,
                        UIScale = props.UIScale,
                        OnPurchase = props.OnPurchase,
                        OnGift = props.OnGift,
                        OnPreview = props.OnPreview,
                        OnSelectionChanged = props.OnSelectionChanged
                    })
                    return measure(rowScope, row, height, 280)
                end
            })
        elseif entry.Type == "Heading" then
            return table.freeze({
                ItemHeight = 44,
                RenderItem = function(rowScope)
                    local rowScope = innerScope(rowScope, Fusion, State, Components)
                    return rowScope:ThemedBlock({
                        Name = "Section_" .. entry.Text,
                        Size = UDim2.new(1, 0, 0, 44),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "DarkGray",
                        CornerRadius = UDim.new(0, 8),
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            rowScope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 14),
                                PaddingRight = UDim.new(0, 14)
                            },
                            rowScope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = entry.Text,
                                TextSize = 24,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    })
                end
            })
        end

        local height = scope:Value(360)
        return table.freeze({
            ItemHeight = height,
            RenderItem = function(rowScope)
                local rowScope = innerScope(rowScope, Fusion, State, Components)
                local row = rowScope:Block({
                    Name = entry.Key,
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 20),

                    [Children] = rowScope:ForPairs(entry.Value, function(use, cardScope: typeof(scope), index, asset)
                        return asset,
                            cardScope:BundleCard({
                                Offer = props.Offers[asset],
                                Size = UDim2.new(1 / props.Columns, -20 * (props.Columns - 1) / props.Columns, 0, 0),
                                Now = props.Now,
                                Busy = props.Busy,
                                UIScale = props.UIScale,
                                OnPurchase = props.OnPurchase,
                                OnGift = props.OnGift,
                                OnPreview = props.OnPreview,
                                LayoutOrder = index
                            })
                    end)
                })
                return measure(rowScope, row, height, 360)
            end
        })
    end

    local itemMap = scope:Computed(function(use)
        local output = {}
        for _, entry in use(props.Layout) do
            local key = entry.Key or entry.Text or entry.Type
            if not definitions[key] then
                definitions[key] = defineRow(entry)
            end
            output[key] = definitions[key]
        end
        return table.freeze(output)
    end)
    local itemKeys = scope:Computed(function(use)
        local output = {}
        for _, entry in use(props.Layout) do
            table.insert(output, entry.Key or entry.Text or entry.Type)
        end
        return table.freeze(output)
    end)

    return scope:Hydrate(scope:VirtualMapScroller({
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ItemKeys = itemKeys,
        ItemMap = itemMap,
        ItemPadding = 18,
        RetentionPadding = 96,
        UIScale = props.UIScale,
        CanvasPosition = props.CanvasPosition,
        ScrollBarThickness = 8,
        ScrollBarImageColor3 = Colors.Gradients.BrightPurple.Keypoints[1].Value,
        ScrollingDirection = Enum.ScrollingDirection.Y,

        [Children] = scope:New "UIPadding" {
            PaddingTop = UDim.new(0, 24),
            PaddingBottom = UDim.new(0, 24),
            PaddingLeft = UDim.new(0, 24),
            PaddingRight = UDim.new(0, 32)
        }
    })) {
        Name = "Catalog_" .. props.Category,
        BorderSizePixel = 0
    }
end
