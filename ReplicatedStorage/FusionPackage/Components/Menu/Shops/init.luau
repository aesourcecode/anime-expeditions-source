local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local ShopDirectory = require(Package.Components.Processors.ShopDirectory)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShopCard = require(script.Row)
}

export type Properties = {
    Entries: Fusion.UsedAs<{ [string]: ShopDirectory.Entry }>,
    DeviceScale: Fusion.UsedAs<number>?,
    OnOpen: (ShopDirectory.Entry) -> (),
    OnFavorite: (ShopDirectory.Entry) -> (),
    OnClose: () -> (),
    ItemProcessor: any?,
    OnPurchase: ((string, string, number, number) -> boolean?)?,
    [any]: any
}

local Sorts = { "Name", "Restock", "Ending Soon" }
local Filters = { "All Shops", "Favorites", "Events", "Rifts", "Restocking" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Search and Sorting
    local searchText = scope:Value("")
    local filter = scope:Value("All Shops")
    local sort = scope:Value("Name")
    local canvasPosition = scope:Value(Vector2.zero)
    local serverTime = scope:ServerTime()
    local records = scope:Computed(function(use)
        local output = {}
        local now = use(serverTime)
        for id, entry in use(props.Entries) do
            local event = use(entry.EventStates)
            local timedEnding = event and not use(event.HasEnded) and not use(event.IsPermanent)
            output[id] = {
                Id = id,
                DataKey = entry.DataKey,
                ShopKey = entry.ShopKey,
                Name = use(entry.Name),
                Family = entry.Family,
                SearchText = use(entry.SearchText),
                Favorited = use(entry.Favorited),
                Event = entry.DataKey == "EventShop",
                Rift = entry.DataKey == "RiftShop",
                RestockAt = Catalog.RestockAt(use(entry.ShopStates.RestockTime), now),
                EndTime = if timedEnding then use(event.EndTime) else nil,
                EndUpdate = if timedEnding then use(event.EndUpdate) else nil
            }
        end
        return output
    end)
    local ordered = scope:Output(Catalog.Order, records, searchText, filter, sort)
    local count = scope:Length(ordered)

    -- Sizing
    local listFrame = scope:Value()
    local listSize = scope:PropertyOf(listFrame, "AbsoluteSize")
    local deviceScale = props.DeviceScale or scope:DeviceScale()
    local effectiveScale = scope:Computed(function(use)
        local size = use(listSize)
        return if size and size.X > 0 then size.X / 952 else use(deviceScale)
    end)

    -- Callbacks
    local function resetScroll()
        canvasPosition:set(Vector2.zero)
    end
    for _, input in { searchText, filter, sort } do
        scope:Observer(input):onChange(resetScroll)
    end
    local function cycleSort()
        local index = table.find(Sorts, peek(sort)) or 1
        sort:set(Sorts[index % #Sorts + 1])
    end

    return scope:Menu({
        Name = "Shops",
        Size = UDim2.fromOffset(1200, 760),
        Title = "Shops",
        HeaderIcon = Images.MenuIcons.Shop,
        Gradient = Colors.Gradients.Shop,
        DeviceScale = deviceScale,
        Parent = props.Parent,
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:TextBox({
                    Size = UDim2.fromOffset(0, 40),
                    Text = searchText,
                    TextSize = 18,
                    Icon = Images.Icons_26px.Search,
                    PlaceholderText = "Search shops, items, currencies...",

                    [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                }),
                scope:PrimaryButton({
                    Name = "SortShops",
                    Size = UDim2.fromOffset(204, 40),
                    Text = scope:Computed(function(use)
                        return "Sort: " .. use(sort)
                    end),
                    TextSize = 20,
                    Gradient = Colors.Gradients.DarkGrey,
                    LayoutOrder = 10,

                    [OnEvent("Activated")] = cycleSort
                })
            }
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,

            [Children] = {
                Navigation = scope:StyledBlock({
                    Name = "Navigation",
                    Size = UDim2.new(0, 212, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 12),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 20),
                            PaddingRight = UDim.new(0, 20)
                        },
                        scope:ForPairs(Filters, function(use, scope: typeof(scope), index, label)
                            return index,
                                scope:PrimaryButton({
                                    Name = "Filter_" .. label,
                                    Size = UDim2.new(1, 0, 0, 48),
                                    Text = label,
                                    TextSize = 22,
                                    Gradient = scope:Switch(scope:IsEqual(filter, label))({
                                        [true] = Colors.Gradients.Shop,
                                        [false] = Colors.Gradients.Grey
                                    }),
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        filter:set(label)
                                    end
                                })
                        end),
                        scope:New "Frame" {
                            Size = UDim2.new(),
                            BackgroundTransparency = 1,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                        },
                        scope:StyledIconLabel({
                            Size = UDim2.new(1, 0, 0, 36),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Text = scope:Computed(function(use)
                                local count = use(count)
                                return `{count} {if count == 1 then "Shop" else "Shops"}`
                            end),
                            TextSize = 16,
                            Theme = "Black",
                            CornerRadius = UDim.new(0, 6),
                            LayoutOrder = 20
                        })
                    },
                    Styling = scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 20),
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 20)
                        },
                        List = listFrame:set(scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Theme = "DarkGray",
                            LayoutOrder = 10,

                            Content = {
                                scope:VirtualGrid({
                                    Size = UDim2.fromScale(1, 1),
                                    ItemCount = count,
                                    ItemWidth = 288,
                                    ItemHeight = 320,
                                    ItemPadding = 16,
                                    UIScale = effectiveScale,
                                    CanvasPosition = canvasPosition,
                                    ScrollBarThickness = 6,
                                    ScrollBarImageColor3 = Colors.White,

                                    RenderItem = function(scope: typeof(scope), index)
                                        local id = scope:KeyOf(ordered, index)
                                        local entry = scope:KeyOf(props.Entries, id)
                                        return scope:New "Frame" {
                                            Name = "ShopCard",
                                            Size = UDim2.fromOffset(288, 320),
                                            BackgroundTransparency = 1,

                                            [Children] = scope:Computed(function(use, scope: typeof(scope))
                                                local entry = use(entry)
                                                if entry then
                                                    return scope:ShopCard({
                                                        Entry = entry,
                                                        OnOpen = props.OnOpen,
                                                        OnFavorite = props.OnFavorite,
                                                        ItemProcessor = props.ItemProcessor,
                                                        OnPurchase = props.OnPurchase
                                                    })
                                                end
                                            end)
                                        }
                                    end,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 16),
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16)
                                    }
                                })
                            },
                            Overlay = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 1),
                                Text = scope:Computed(function(use)
                                    if use(filter) == "Favorites" and use(searchText) == "" then
                                        return "No favorite shops yet. Select a star to save one."
                                    end
                                    return "No shops found. Try a different search or filter."
                                end),
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                Visible = scope:IsEqual(count, 0)
                            }),

                            [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                        }))
                    }
                })
            }
        })
    })
end
