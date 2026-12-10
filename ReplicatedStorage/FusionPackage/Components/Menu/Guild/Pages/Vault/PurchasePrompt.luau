local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    ShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem)
}

type Properties = {
    GuildStates: GuildProcessor.State?,
    OnConfirm: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local shopItemStates = scope:ShopItemProcessor(props)

    scope:ConfirmationPrompt({
        Title = shopItemStates.DisplayName,
        Icon = shopItemStates.Icon,
        Text = scope:Computed(function(use, scope: typeof(scope))
            local name = use(shopItemStates.DisplayName)
            return `Are you sure you would like to buy {Utils.weight(Utils.transparency(name, 0), "ExtraBold")}?`
        end),
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local price = use(shopItemStates.Price)
            return `({Utils.formatNumber(price)} Vault Gold)`
        end),

        AcceptText = "Confirm",
        OnAccept = props.OnConfirm,
        OnCancel = function() end
    })
    return scope
end
