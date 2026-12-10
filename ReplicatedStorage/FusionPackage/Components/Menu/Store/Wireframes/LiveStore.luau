local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Catalog = require(script.Parent.StoreCatalog)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(script.Parent.Types)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Storefront = require(script.Parent.Storefront),
    CatalogPage = require(script.Parent.CatalogPage),
    ProductOffer = require(script.Parent.ProductOffer)
}

export type Properties = Types.Actions & {
    Parent: Instance?,
    Compact: boolean?,
    DeviceScale: Fusion.UsedAs<number>?,
    UIScale: Fusion.UsedAs<number>?,
    SelectedCategory: Fusion.Value<string>?,
    Paused: Fusion.UsedAs<boolean>?,
    OnClose: () -> (),
    OnEventShop: (() -> ())?,
    OnSelectionChanged: ((key: string?) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Native product state, with no fixture overrides or player-data writes.
    local now = props.Now or Shared.ServerTime
    local playerProducts = scope:TKeyOf(Dependencies.PlayerData, { "Products" })
    local products = Dependencies.Information.Products
    local offers = {}
    local function addOffer(asset)
        if not offers[asset] then
            offers[asset] = table.freeze(scope:ProductOffer({ Asset = asset }))
        end
    end
    for _, section in Catalog.Bundles do
        for _, asset in section.Products do
            addOffer(asset)
        end
    end
    for asset in products:GetTimedProducts() do
        addOffer(asset)
    end

    -- Reuse the exact same list until membership/order changes. A server-time tick must
    -- not invalidate the layout, rebuild a slide, or replay a model intro.
    local lastTimed = table.freeze({})
    local timedProducts = scope:Computed(function(use)
        local current = products:GetActiveTimedProducts(use(playerProducts), use(now))
        local changed = #current ~= #lastTimed
        for index, asset in current do
            if asset ~= lastTimed[index] then
                changed = true
                break
            end
        end
        if changed then
            lastTimed = table.freeze(current)
        end
        return lastTimed
    end)
    local featuredOffers = scope:Computed(function(use)
        local output = {}
        for _, asset in Catalog.FeaturedProducts(use(timedProducts)) do
            table.insert(output, offers[asset])
        end
        return table.freeze(output)
    end)
    local columns = if props.Compact then 1 else 2
    local bundleLayout = scope:Computed(function(use)
        return table.freeze(Catalog.BundleLayout(use(timedProducts), columns))
    end)
    local deviceScale = props.DeviceScale or scope:DeviceScale()
    local component = scope:Value()
    local absoluteSize = scope:PropertyOf(component, "AbsoluteSize")
    local uiScale = props.UIScale
        or scope:Computed(function(use)
            local size = use(absoluteSize)
            if size and size.X > 0 then
                return size.X / (if props.Compact then 920 else 1400)
            end
            return use(deviceScale)
        end)
    local pending = scope:Value(false)
    local busy = scope:Or(props.Busy, pending)
    local pages = {}
    local alive = true
    table.insert(scope, function()
        alive = false
    end)

    -- Native Store actions retain server validation and the existing gifting flow.
    local function guarded(callback)
        return function(asset, productId)
            if not alive or peek(busy) then
                return
            end
            pending:set(true)
            local success, result = pcall(callback, asset, productId)
            if alive then
                pending:set(false)
            end
            if not success then
                warn(result)
                return
            end
            return result
        end
    end
    local onPurchase = guarded(props.OnPurchase or Actions.StorePurchaseProduct)
    local onGift = guarded(props.OnGift or Actions.StoreGiftProduct)
    local onPreview = guarded(props.OnPreview or Actions.StorePreviewProduct)
    local itemLayout = if props.Compact then Catalog.CompactLayout(Catalog.Items, 2) else Catalog.Items

    for category, layout in { Bundles = bundleLayout, Gamepasses = Catalog.Gamepasses, Items = itemLayout } do
        local canvasPosition = scope:Value(Vector2.zero)
        pages[category] = function(pageScope)
            return Components.CatalogPage(pageScope, {
                Category = category,
                Layout = layout,
                Offers = offers,
                FeaturedOffers = featuredOffers,
                Columns = columns,
                CanvasPosition = canvasPosition,
                UIScale = uiScale,
                Now = now,
                Busy = busy,
                Paused = props.Paused,
                OnPurchase = onPurchase,
                OnGift = onGift,
                OnPreview = onPreview,
                OnSelectionChanged = props.OnSelectionChanged
            })
        end
    end

    return component:set(scope:Storefront({
        Name = "LiveStorePreview",
        Parent = props.Parent,
        Pages = pages,
        SelectedCategory = props.SelectedCategory,
        Compact = props.Compact,
        DeviceScale = deviceScale,
        UIScale = uiScale,
        OnClose = props.OnClose,
        OnEventShop = props.OnEventShop or function()
            Actions.ToggleMenu("Shops", true)
        end
    }))
end
