local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local Components = {
    FourthGateProcessor = require(Package.Components.Processors.FourthGate),
    FourthGatePrompt = require(Package.Components.Prompts.FourthGate)
}
local scope = Fusion.scoped(Fusion, Components)
local gate = scope:FourthGateProcessor()
local activePrompt

return function(run)
    if Fusion.peek(Shared.IsInGame) or Fusion.peek(Shared.IsInAFKChamber) then
        return
    end
    if activePrompt then
        activePrompt:doCleanup()
        activePrompt = nil
    end

    activePrompt = scope:FourthGatePrompt({
        Run = run or Fusion.peek(gate.Run),
        OnSelect = function(queueData)
            Actions.CancelMatchmaking()
            Actions.PartySetQueueData(queueData)
            Actions.ToggleMenu("Play", true)
        end
    })
end
