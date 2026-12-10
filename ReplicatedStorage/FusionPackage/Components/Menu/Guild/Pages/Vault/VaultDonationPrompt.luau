local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    AmountPrompt = require(Package.Components.Prompts.Amount),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = {
    GuildStates: GuildProcessor.State?,
    OnConfirm: (amount: number) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local amount = scope:Value(peek(guildStates.MinimumDonationAmount))
    local itemStates = scope:ItemProcessor({
        Asset = "Gold"
    })

    scope:AmountPrompt({
        Value = amount,
        Min = guildStates.MinimumDonationAmount,
        Max = itemStates.OwnedAmount,

        Title = "Vault Donation",
        Icon = Images.Icons_26px.Gift,
        Text = "How much gold would you like to donate to your guild's vault?",
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local amount = use(amount)
            return `(Donating {Utils.formatNumber(amount)} Gold)`
        end),
        PlaceholderText = scope:Computed(function(use, scope: typeof(scope))
            local minimum = use(guildStates.MinimumDonationAmount)
            local maximum = use(itemStates.OwnedAmount)
            return `({minimum} - {maximum})`
        end),

        OnAccept = function()
            props.OnConfirm(peek(amount))
        end,
        OnCancel = function() end
    })
    return scope
end
