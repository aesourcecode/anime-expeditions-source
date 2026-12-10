local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ItemTooltip = require(script.Parent)
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local Components = {
    FourthGateProcessor = require(Package.Components.Processors.FourthGate)
}

type Properties = ItemTooltip.Properties

-- Item tooltip plus the player's 4th Gate progress. Hidden when no run is active.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gateStates = scope:FourthGateProcessor()
    local progressText = scope:Computed(function(use)
        if not use(gateStates.IsActive) then
            return nil
        end

        local nextStage = use(gateStates.NextStage)
        if not nextStage then
            return "All stages cleared · Win any gate stage to claim"
        end
        return `Active · {use(gateStates.ClearCount)}/{Rules.StageCount} cleared · Next: {Rules.StageNames[nextStage]}`
    end)

    return ItemTooltip(
        scope,
        Utils.merge(props, {
            Labels = {
                [3] = {
                    Text = progressText
                }
            }
        })
    )
end
