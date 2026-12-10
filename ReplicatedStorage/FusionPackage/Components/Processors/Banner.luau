local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    SessionBoosts = require(Package.Components.Processors.SessionBoosts)
}

type Properties = {
    Banner: Fusion.UsedAs<string?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local bannerData = scope:KeyOf(Dependencies.BannerData, props.Banner)
    local bannerInfo = scope:KeyOf(bannerData, "BannerInfo")
    local bannerStyling = scope:Fallback(
        scope:KeyOf(Dependencies.Information.BannerInfo.Styling, props.Banner),
        scope:KeyOf(bannerInfo, "Styling")
    )

    local fullDescription = scope:KeyOf(bannerStyling, "FullDescription")
    local splitDescription = scope:Computed(function(use, scope: typeof(scope))
        local fullDescription = use(fullDescription)
        if fullDescription then
            return string.split(fullDescription, "\n")
        end
    end)

    -- Cost
    local cost = scope:KeyOf(bannerInfo, "Cost")
    local isDiscountAllowed = scope:KeyOf(bannerInfo, "Discount")
    local sessionBoosts = scope:SessionBoosts()
    local isDiscounted = scope:And(isDiscountAllowed, scope:IsGreaterThan(sessionBoosts.Multipliers.BannerDiscount, 0))

    local discountedCost = scope:Computed(function(use, scope: typeof(scope))
        local cost = use(cost) or 0
        if use(isDiscountAllowed) then
            local discount = use(sessionBoosts.Multipliers.BannerDiscount) or 0
            local multiplier = 1 - discount
            return math.round(cost * multiplier)
        end
        return cost
    end)

    -- Rates
    local rawRates = scope:KeyOf(bannerInfo, "Rates")
    local boostableRarities = scope:KeyOf(bannerInfo, "BoostableRarities")
    local isLuckBoostAllowed = scope:KeyOf(bannerInfo, "LuckBoostAllowed")

    local boostedRates = scope:Computed(function(use)
        local isLuckBoostAllowed = use(isLuckBoostAllowed)
        local rawRates = use(rawRates) or {}

        if isLuckBoostAllowed then
            local luck = use(sessionBoosts.Multipliers.BannerLuckBoost) or 0
            local boostableRarities = use(boostableRarities)
            return Dependencies.Information.BannerInfo:ApplyLuckToRates(rawRates, luck, boostableRarities)
        end
        -- Banner.GetBannerLuck currently returns 1 when boosts are disabled.
        return Dependencies.Information.BannerInfo:ApplyLuckToRates(rawRates, 1, use(boostableRarities))
    end)

    local currentPool = scope:KeyOf(bannerData, "CurrentPool")
    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local products = scope:KeyOf(Dependencies.PlayerData, "Products")
    local currentPity = scope:TKeyOf(Dependencies.PlayerData, { "BannerData", props.Banner, "Pity" })
    local odds = scope:Computed(function(use)
        local info = use(bannerInfo) or {}
        local productData = use(products) or {}
        local productKey = Dependencies.Information.Products:GetDataKey("ShinyHunterGamepass")
        local hasShinyHunter = productData[productKey] ~= nil
        return Dependencies.Information.BannerInfo.Odds.Calculate(
            use(boostedRates),
            use(currentPool) or {},
            Dependencies.Information.BannerInfo.LevelRequirements,
            use(playerLevel) or 0,
            hasShinyHunter,
            info.Pity,
            use(currentPity)
        )
    end)

    return {
        Banner = props.Banner,
        Info = bannerInfo,
        HasBanner = scope:IsValid(bannerInfo),
        CurrentPool = currentPool,
        OutcomeChances = scope:KeyOf(odds, "OutcomeChances"),
        LockedRarities = scope:KeyOf(odds, "LockedRarities"),
        HasPityGuarantee = scope:KeyOf(odds, "HasPityGuarantee"),
        HasValidOdds = scope:KeyOf(odds, "Valid"),

        -- Info
        Cost = discountedCost,
        OriginalCost = cost,
        IsDiscounted = isDiscounted,
        DiscountAllowed = isDiscountAllowed,

        Currency = scope:Fallback(scope:KeyOf(bannerInfo, "Currency"), "Gem"),
        RefreshTime = scope:KeyOf(bannerInfo, "RefreshTime"),
        Pity = scope:KeyOf(bannerInfo, "Pity"),
        FeaturedRarity = scope:KeyOf(bannerInfo, "FeaturedRarity"),
        Rates = scope:KeyOf(odds, "Rates"),

        -- Styling
        Name = scope:Fallback(scope:KeyOf(bannerStyling, "Name"), "Unknown"),
        Description = scope:KeyOf(bannerStyling, "Description"),
        FullDescription = fullDescription,
        SplitDescription = splitDescription,
        HasFullDescription = scope:IsValid(fullDescription, "string"),

        Background = scope:KeyOf(bannerStyling, "Background"),
        Gradient = scope:Fallback(scope:KeyOf(bannerStyling, "Gradient"), Colors.Gradients.Summon),
        Models = scope:KeyOf(bannerStyling, "Models"),
        LayoutOrder = scope:KeyOf(bannerStyling, "LayoutOrder")
    }
end

export type State = typeof(processor())
return processor
