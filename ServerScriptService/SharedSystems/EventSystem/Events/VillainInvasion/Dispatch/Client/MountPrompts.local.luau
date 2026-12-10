local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {
    FactionSelectionPrompt = require(
        FusionPackage.Components.Gamemodes:WaitForChild("VillainInvasion").FactionSelectionPrompt
    )
}
local scope = scoped(Fusion, State, Components)

local function promptFactionSelection(promptId: number?)
    local promptScope = scope:FactionSelectionPrompt({
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
        end
    })
    return Nodes.PROMPT_ADD_CLEANUP:InvokeSelf(promptScope)
end

scope:BindAction("PromptFactionSelection", promptFactionSelection)

Nodes.PROMPT_VILLAIN_FACTION_SELECTION:Connect(promptFactionSelection)
