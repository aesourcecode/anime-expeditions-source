local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    FeaturedCarousel = require(script.Parent.FeaturedCarousel),
    BundleSection = require(script.Parent.BundleSection)
}

export type Properties = Types.Actions & {
    FeaturedOffers: Fusion.UsedAs<{ Types.Offer }>,
    Sections: Fusion.UsedAs<{ Types.Section }>,
    Columns: Fusion.UsedAs<number>?,
    UIScale: Fusion.UsedAs<number>?,
    Paused: Fusion.UsedAs<boolean>?,
    OnSelectionChanged: ((key: string?) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local columnCount = scope:Computed(function(use)
        return math.clamp(math.floor(use(props.Columns) or 2), 1, 2)
    end)

    return scope:New "ScrollingFrame" {
        Name = "BundlesPage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        ScrollBarThickness = 8,
        ScrollBarImageColor3 = Colors.Gradients.BrightPurple.Keypoints[1].Value,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ClipsDescendants = true,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 24),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 32)
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 18),
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:FeaturedCarousel({
                Offers = props.FeaturedOffers,
                Now = props.Now,
                Busy = props.Busy,
                Paused = props.Paused,
                UIScale = props.UIScale,
                OnPurchase = props.OnPurchase,
                OnGift = props.OnGift,
                OnPreview = props.OnPreview,
                OnSelectionChanged = props.OnSelectionChanged
            }),
            Sections = scope:ForPairs(props.Sections, function(use, scope: typeof(scope), index, section)
                return section.Key,
                    scope:BundleSection({
                        Section = section,
                        Columns = columnCount,
                        Now = props.Now,
                        Busy = props.Busy,
                        UIScale = props.UIScale,
                        OnPurchase = props.OnPurchase,
                        OnGift = props.OnGift,
                        OnPreview = props.OnPreview,
                        LayoutOrder = index
                    })
            end)
        }
    }
end
