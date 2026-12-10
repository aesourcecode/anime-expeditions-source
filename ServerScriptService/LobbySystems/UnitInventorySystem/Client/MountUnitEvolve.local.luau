local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local AssetLoader = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AssetLoader"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Evolve = require(FusionPackage.Components.Menu.Evolve),
    EvolutionRequiredUnits = require(FusionPackage.Components.Processors.EvolutionRequiredUnits),
    EvolutionCutscenePrompt = require(FusionPackage.Components.Prompts.EvolutionCutscene)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Evolve", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Evolve",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Evolve({
                RequiredUnitSelection = Components.EvolutionRequiredUnits,
                OnEvolve = Actions.EvolveUnit
            })
        end
    end)
})

scope:BindAction("EvolveUnit", function(unitId: string, evoName: string, selectedUnitIds: { string }?)
    local requestSignal = Nodes.TRY_EVOLVING_UNIT:Request(unitId, evoName, selectedUnitIds)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)

Nodes.PROMPT_EVOLVE_UNIT_CUTSCENE:Connect(function(initialData: {}, resultData: {})
    local initialUnit = initialData.Asset
    local resultUnit = resultData.Asset

    -- Load assets first
    AssetLoader:GetAsset(initialUnit)
    AssetLoader:GetAsset(resultUnit)

    scope:EvolutionCutscenePrompt({
        InitialData = initialData,
        ResultData = resultData
    })
end)

-- local whitelist = {"SnejhokEP", "Cadaful", "ghouldiary"}
-- game:GetService("UserInputService").InputBegan:Connect(function(input: InputObject,
-- gameProcessedEvent: boolean) if not table.find(whitelist,
-- game.Players.LocalPlayer.Name) then return end if input.KeyCode == Enum.KeyCode.Z then
-- scope:EvolutionCutscenePrompt { InitialData = { Asset = "Sabo", }, ResultData = { Asset =
-- "HinataEVO", }, } end end)
