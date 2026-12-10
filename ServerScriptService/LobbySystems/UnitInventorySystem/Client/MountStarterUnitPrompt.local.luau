local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local NewPlayerEventInfo = require(ReplicatedStorage.Shared.Information.Events.NewPlayerEvent)
local scoped = Fusion.scoped
local localPlayer = Players.LocalPlayer

local Components = {
    StarterUnitSelectionPrompt = require(FusionPackage.Components.Prompts.StarterUnitSelection),
    ObtainedRewardsPrompt = require(FusionPackage.Components.Prompts.ObtainedRewards),
    DialoguePrompt = require(FusionPackage.Components.Prompts.Dialogue)
}

local scope = scoped(Fusion, Components)

local function getDialogue(unitName: string)
    local npcName = Information:GetAssetDisplayName(NewPlayerEventInfo.Unit)

    return {
        Unit = unitName,
        Dialogue = `Good choice picking me! Come on, {npcName} will show us what to do.`,
        Gradient = Information.Gradients.Rare
    }
end

Nodes.PROMPT_CHOOSE_STARTER_UNIT:Connect(function(units: { string })
    local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
    if not character:GetAttribute("Loaded") then
        character:GetAttributeChangedSignal("Loaded"):Wait()
    end

    local promptScope = scope:StarterUnitSelectionPrompt({
        Units = units,
        OnSelect = function(...)
            Nodes.CHOOSE_STARTER_UNIT:FireServer(...)
        end
    })
    table.insert(promptScope, Nodes.HIDE_HUD:InvokeSelf())
end)

Nodes.STARTER_UNIT_CHOSEN:Connect(function(unitData: {})
    local unitName = unitData.Asset

    scope:ObtainedRewardsPrompt({
        Rewards = { { Asset = unitName, Data = unitData } },
        OnClose = function()
            scope:DialoguePrompt({
                Dialogue = getDialogue(unitName)
            })
        end
    })
end)
