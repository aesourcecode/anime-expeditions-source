local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BundlesPage = require(script.Parent.BundlesPage),
    EventShopButton = require(script.Parent.EventShopButton)
}

export type Properties = Types.Actions & {
    FeaturedOffers: Fusion.UsedAs<{ Types.Offer }>?,
    Sections: Fusion.UsedAs<{ Types.Section }>?,
    Pages: { [string]: (scope: Fusion.Scope) -> Instance },
    SelectedCategory: Fusion.Value<string>?,
    Name: string?,
    Parent: Instance?,
    Compact: boolean?,
    Paused: Fusion.UsedAs<boolean>?,
    DeviceScale: Fusion.UsedAs<number>?,
    UIScale: Fusion.UsedAs<number>?,
    OnEventShop: () -> (),
    OnClose: () -> (),
    OnSelectionChanged: ((key: string?) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local selected = props.SelectedCategory or scope:Value("Bundles")
    local compact = props.Compact == true
    local categories = { "Bundles", "Gamepasses", "Items" }

    local function tabs()
        return scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),

            [Children] = scope:ForPairs(categories, function(use, scope: typeof(scope), index, category)
                return category,
                    scope:PrimaryButton({
                        Name = "Tab_" .. category,
                        Size = UDim2.fromOffset(120, 52),
                        Text = category,
                        TextSize = 22,
                        Gradient = scope:Switch(scope:IsEqual(selected, category))({
                            [true] = Colors.Gradients.BrightPurple,
                            [false] = Colors.Gradients.Grey
                        }),
                        LayoutOrder = index,

                        [OnEvent("Activated")] = function()
                            selected:set(category)
                        end
                    })
            end)
        })
    end

    return scope:Menu({
        Name = props.Name or "StoreWireframePreview",
        Size = UDim2.fromOffset(if compact then 920 else 1400, if compact then 780 else 880),
        Title = "Store",
        Gradient = Colors.Gradients.BrightPurple,
        HeaderHeight = 72,
        DeviceScale = props.DeviceScale,
        OnClose = props.OnClose,
        Parent = props.Parent,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 16),

            [Children] = {
                if not compact
                    then scope:New "Frame" {
                        Size = UDim2.new(1, -200, 1, 0),
                        BackgroundTransparency = 1,

                        [Children] = tabs()
                    }
                    else nil,
                scope:EventShopButton({
                    OnOpen = props.OnEventShop,
                    LayoutOrder = 10
                })
            }
        }),

        [Children] = {
            if compact
                then scope:New "Frame" {
                    Name = "CompactCategories",
                    Size = UDim2.new(1, -48, 0, 64),
                    Position = UDim2.fromOffset(24, 8),
                    BackgroundTransparency = 1,

                    [Children] = tabs()
                }
                else nil,
            scope:New "Frame" {
                Name = "CategoryPage",
                Size = UDim2.new(1, 0, 1, if compact then -76 else 0),
                Position = UDim2.fromOffset(0, if compact then 76 else 0),
                BackgroundTransparency = 1,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    local category = use(selected)
                    local constructor = props.Pages[category]
                    if constructor then
                        return constructor(scope)
                    end
                    assert(category == "Bundles", `Storefront requires the {category} page constructor`)
                    return scope:BundlesPage({
                        FeaturedOffers = props.FeaturedOffers or {},
                        Sections = props.Sections or {},
                        Columns = if compact then 1 else 2,
                        UIScale = props.UIScale or props.DeviceScale,
                        Now = props.Now,
                        Busy = props.Busy,
                        Paused = props.Paused,
                        OnPurchase = props.OnPurchase,
                        OnGift = props.OnGift,
                        OnPreview = props.OnPreview,
                        OnSelectionChanged = props.OnSelectionChanged
                    })
                end)
            }
        }
    })
end
