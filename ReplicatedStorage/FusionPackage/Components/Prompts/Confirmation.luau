local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ActionPrompt = require(Package.Components.Prompts.Actions)
local Components = {
    ActionPrompt = ActionPrompt
}

type Properties = ActionPrompt.Properties & {
    AcceptText: Fusion.UsedAs<string>?,
    DeclineText: Fusion.UsedAs<string>?,
    CancelText: Fusion.UsedAs<string>?,
    DelayTime: Fusion.UsedAs<number>?,
    Price: Fusion.UsedAs<number>?,
    BuyText: Fusion.UsedAs<string>?,
    Currency: Fusion.UsedAs<string>?,
    CurrencyAmount: Fusion.UsedAs<number>?,

    OnAccept: (() -> nil)?,
    OnDecline: (() -> nil)?,
    OnCancel: (() -> nil)?
}
local DefaultProperties: Properties = {
    Title = "Confirmation",
    AcceptText = "Accept",
    DeclineText = "Decline",
    CancelText = "Cancel"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local actions = {}
    local hasResponse = false

    if props.OnAccept then
        table.insert(actions, {
            Text = scope:Computed(function(use)
                if not use(props.Price) then
                    return use(props.AcceptText)
                end
            end),
            Color = Colors.Green,
            Price = props.Price,
            Currency = props.Currency,
            CurrencyAmount = props.CurrencyAmount,
            BuyText = props.BuyText,
            DelayTime = props.DelayTime,
            OnActivated = function()
                hasResponse = true

                if props.OnAccept then
                    props.OnAccept()
                end
            end
        })
    end
    if props.OnDecline then
        table.insert(actions, {
            Text = props.DeclineText,
            Color = Colors.Red,
            DelayTime = props.DelayTime,
            OnActivated = function()
                hasResponse = true

                if props.OnDecline then
                    props.OnDecline()
                end
            end
        })
    end
    if props.OnCancel then
        table.insert(actions, {
            Text = props.CancelText,
            Color = Colors.Gray,
            OnActivated = props.OnCancel
        })
    end

    scope:ActionPrompt(Utils.merge(props, {
        Actions = actions,
        HideCancel = true,

        OnClose = function()
            -- If prompt was closed without response, assume canceled and call method
            if not hasResponse and props.OnCancel then
                props.OnCancel()
            end
            if props.OnClose then
                props.OnClose()
            end
        end
    }))

    return scope
end
