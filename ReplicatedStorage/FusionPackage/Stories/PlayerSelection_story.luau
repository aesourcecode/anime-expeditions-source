local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PlayerSelectionPrompt = require(Package.Components.Prompts.PlayerSelection),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _responses = scope:Value({})

    scope:PlayerSelectionPrompt({
        PromptText = "Invite Players",
        SubText = "Test Test",
        Gradient = Colors.Gradients.Blue,
        MaxSelections = 1,

        OnSelect = function() end,
        OnConfirm = function(...)
            warn(...)
        end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
