local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    TrialEntry = require(script.Parent.TrialEntry),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

return function(scope, props)
    local promptScope = Fusion.innerScope(scope, Fusion, State, Components)
    promptScope:Prompt({
        StackOrder = 10,
        UniqueID = "UnitTrialEntry",
        Constructor = function(scope)
            return Components.TrialEntry(scope, {
                TrialUnit = props.TrialUnit,
                Gradient = props.Gradient,
                OnClose = function()
                    promptScope:doCleanup()
                end,
                OnEnter = function(option)
                    Components.ConfirmationPrompt(scope, {
                        Title = if option.FeaturedEquipment then "Equipment Trial" else "Unit Trial",
                        Text = `Enter {option.DisplayName}?`,
                        AcceptText = "Enter",
                        StackOrder = 15,
                        OnAccept = function()
                            Actions.EnterUnitTrial(option.TrialUnit)
                        end,
                        OnCancel = function() end
                    })
                end
            })
        end
    })
end
