local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local InformationModule = Shared:WaitForChild("Information")
local Crafting = InformationModule:WaitForChild("Crafting")
local Passives = InformationModule:WaitForChild("Passives")
local Abilities = InformationModule:WaitForChild("Abilities")
local StatusEffects = InformationModule:WaitForChild("StatusEffects")
local IndexRewards = InformationModule:WaitForChild("IndexRewards")
local Keywords = InformationModule:WaitForChild("Keywords")
local Codes = InformationModule:WaitForChild("Codes")

local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Information = require(InformationModule)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local function hookModule(moduleScript: ModuleScript, state: Fusion.Value<any>, mutator: ((any) -> any)?)
    Nodes.HOOK_SHEET_SYNCED_MODULE_TO_STATE:InvokeSelf(moduleScript, state, mutator)
end

hookModule(StatusEffects, Dependencies.StatusEffects)
hookModule(Passives, Dependencies.Passives)
hookModule(Abilities, Dependencies.Abilities)
hookModule(Crafting, Dependencies.Crafting)
hookModule(Keywords, Dependencies.Keywords)
hookModule(Codes, Dependencies.Codes)
hookModule(IndexRewards, Dependencies.IndexRewards)

-- New module-less asset info syncing
local deferThread

local function updateAssets()
    Dependencies.Assets:set(Information.Assets)
end

local function deferUpdateAssets()
    if deferThread then
        return
    end

    deferThread = task.delay(0, function()
        deferThread = nil
        updateAssets()
    end)
end

Nodes.ASSET_INFO_LOADED:Connect(deferUpdateAssets)
updateAssets()
