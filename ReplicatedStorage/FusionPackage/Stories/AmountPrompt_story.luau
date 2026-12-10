local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    AmountPrompt = require(Package.Components.Prompts.Amount)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:AmountPrompt({
        Title = "Purchase Amount",
        Text = "How many would you like to buy?",
        SubText = "50x Gems",
        Min = 1,
        Max = 10,
        -- Currency = "Gem", Price = 50,
        OnAccept = function(amount: number) end,
        OnCancel = function() end
    })

    return function()
        scope:doCleanup()
    end
end
