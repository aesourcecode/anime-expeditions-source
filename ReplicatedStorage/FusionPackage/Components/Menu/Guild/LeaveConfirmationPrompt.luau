local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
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
    local isOwner = guildStates.LocalMemberStates.IsOwner

    scope:ConfirmationPrompt({
        Title = scope:Switch(isOwner)({
            [false] = "Leave Confirmation",
            [true] = "Disband Confirmation"
        }),
        Icon = Images.Icons_26px.Close,
        Text = scope:Computed(function(use, scope: typeof(scope))
            local name = use(guildStates.Name)
            local isOwner = use(isOwner)
            local action = if isOwner then "disband" else "leave"
            return `Are you sure you would like to {action} {Utils.weight(
                Utils.transparency(`[{name}]`, 0),
                "ExtraBold"
            )}?`
        end),
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local isOwner = use(isOwner)
            if isOwner then
                return "This guild will be PERMANENTLY deleted!"
            end
        end),
        DelayTime = scope:Switch(isOwner)({
            [false] = 3,
            [true] = 10
        }),

        DeclineText = scope:Switch(isOwner)({
            [false] = "Leave",
            [true] = "Disband"
        }),
        OnDecline = props.OnConfirm,
        OnCancel = function() end
    })
    return scope
end
