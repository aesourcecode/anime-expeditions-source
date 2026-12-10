local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ObtainmentsPrompt = require(FusionPackage.Components.Prompts.Obtainments)
}

local scope = scoped(Fusion, State, Components)
local promptScope

local function promptObtainments(assetName: string, assetData: {}?)
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    promptScope = scope:ObtainmentsPrompt({
        Asset = assetName,
        Data = assetData
    })
    table.insert(promptScope, function()
        promptScope = nil
    end)
end

local function closeObtainments()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end
end

scope:BindAction("PromptObtainments", promptObtainments)
scope:BindAction("CloseObtainments", closeObtainments)

Nodes.TOGGLE_MENU:Connect(closeObtainments)
Nodes.CLOSE_ALL_MENUS:Connect(closeObtainments)
