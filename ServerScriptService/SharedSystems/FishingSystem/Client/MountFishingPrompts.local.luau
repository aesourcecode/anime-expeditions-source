local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    FishingPrompt = require(FusionPackage.Components.Fishing.FishingPrompt),
    FishObtainedPrompt = require(FusionPackage.Components.Fishing.FishObtainedPrompt)
}

local scope = scoped(Fusion, State, Components)

local function startMinigame(params: {}?, onResult: (isVictory: boolean) -> ())
    local params = params or {}

    scope:FishingPrompt(TableUtils.Merge(params, {
        OnResult = onResult
    }))
end

local function displayObtainedFish(assetData: {})
    scope:FishObtainedPrompt({
        Data = assetData
    })
end

Nodes.FISHING_START_MINIGAME:Connect(startMinigame)
Nodes.FISHING_PROMPT_OBTAINED:Connect(displayObtainedFish)
