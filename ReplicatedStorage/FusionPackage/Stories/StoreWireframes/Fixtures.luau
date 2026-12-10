local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek

return function(parentScope)
    local scope = Fusion.innerScope(parentScope, Fusion, State)
    local now = scope:ServerTime()
    local mode = scope:Value("Normal")
    local status = scope:Value("Preview only — sample timers and purchase counts. Actions are logged below.")
    local busy = scope:Value(false)
    local paused = scope:Value(false)
    local selectedKey = scope:Value()
    local offers = {}
    local counts = {}
    local deadlines = {}
    local keys = { "VillainBundle3", "VillainBundle2", "VillainBundle1" }

    for index, key in keys do
        local original = ProductProcessor(scope, { Asset = key })
        counts[key] = scope:Value(2)
        deadlines[key] = scope:Value(peek(now) + ({ 102130, 31205, 8073 })[index])
        local product = Utils.merge(original, {
            PurchasesLeft = counts[key],
            HasPurchaseLimit = true,
            IsPurchasable = scope:IsGreaterThan(counts[key], 0),
            IsPolicyEligible = scope:IsNotEqual(mode, "Unavailable"),
            Description = scope:Computed(function(use)
                local description = use(original.Description)
                if use(mode) == "Long Copy" and index == 1 then
                    return description
                        .. " This extended description checks wrapping, reward spacing, and access to every action at a smaller window size."
                end
                return description
            end)
        })
        table.insert(offers, {
            Key = key,
            ProductStates = product,
            EndsAt = deadlines[key],
            Badge = if index == 1 then "Best Value" else "Highly Recommended",
            CanGift = true
        })
    end
    local visibleOffers = scope:Computed(function(use)
        return if use(mode) == "Empty" then {} else offers
    end)

    local function reset(nextMode)
        mode:set(nextMode)
        busy:set(false)
        for index, key in keys do
            counts[key]:set(2)
            deadlines[key]:set(peek(now) + (if nextMode == "Expiring"
                then index * 6
                else ({ 102130, 31205, 8073 })[index]))
        end
        status:set("Preview only — sample timers and purchase counts. Actions are logged below.")
    end
    local function purchase(key, productId)
        status:set(`Preview purchase: {key} · product {productId}`)
        if counts[key] then
            counts[key]:set(math.max(peek(counts[key]) - 1, 0))
        end
    end
    local function gift(key, productId)
        status:set(`Preview gift: {key} · gifting product {productId}`)
    end
    local function preview(key)
        status:set(`Preview contents: {key}`)
    end

    return {
        Offers = offers,
        FeaturedOffers = visibleOffers,
        Sections = { { Key = "Villain", Title = "Villain Bundles", Offers = visibleOffers } },
        Now = now,
        Mode = mode,
        Busy = busy,
        Paused = paused,
        Status = status,
        SelectedKey = selectedKey,
        Counts = counts,
        Deadlines = deadlines,
        Reset = reset,
        OnPurchase = purchase,
        OnGift = gift,
        OnPreview = preview
    }
end
