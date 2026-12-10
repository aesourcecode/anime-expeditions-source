local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local BannerProcessor = require(Package.Components.Processors.Banner)
local BuyButton = require(Package.Components.Base.PrimaryButton.Buy)
local Components = {
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    AmountPrompt = require(Package.Components.Prompts.Amount),
    SettingProcessor = require(Package.Components.Processors.Setting),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = BuyButton.Properties & {
    BannerStates: BannerProcessor.State,
    AmountType: Fusion.UsedAs<"Single" | "Multiple">?,
    IsNavigating: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(280, 64),
    BuyText = "Summon",
    TextSize = 24,
    AmountType = "Single",
    Gradient = Colors.Gradients.Green
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local bannerStates = props.BannerStates
    local summonMaxStates = scope:SettingProcessor("SummonMax")

    local currencyStates = scope:AssetDataProcessor({ Asset = bannerStates.Currency })
    local summonCount = scope:Computed(function(use)
        local amountType = use(props.AmountType)
        if amountType == "Single" then
            return 1
        end

        if use(summonMaxStates.Value) then
            local summonCost = use(bannerStates.Cost) or 1
            local ownedAmount = use(currencyStates.OwnedAmount) or 0
            local maxLimit = Dependencies.Information.BannerInfo.SummonMaxLimit
            local maxAmount = math.floor(ownedAmount / summonCost)
            return math.clamp(maxAmount, 10, maxLimit)
        end
        return 10
    end)

    -- Functions
    local function onSummon()
        if peek(props.AmountType) == "Single" then
            scope:AmountPrompt({
                Title = "Summon Amount",
                Text = "How many times would you like to summon?",
                BuyText = "Summon",
                Min = 1,
                Max = 50,
                Currency = bannerStates.Currency,
                Price = bannerStates.Cost,
                Navigation = props.IsNavigating,
                AutoAcceptSingle = true,
                NextStackOrder = true,

                OnAccept = function(amount: number)
                    Actions.Summon(peek(bannerStates.Banner), amount)
                end,
                OnCancel = function() end
            })
        else
            Actions.Summon(peek(bannerStates.Banner), peek(summonCount))
        end
    end

    return scope:BuyButton(Utils.merge(props, {
        Price = bannerStates.Cost,
        BuyAmount = summonCount,
        Currency = bannerStates.Currency,
        Disabled = scope:Not(bannerStates.HasBanner),

        [OnEvent("Activated")] = onSummon
    }))
end
