local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ExpeditionUpgrades = require(FusionPackage.Components.Expeditions.ExpeditionUpgrades)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ExpeditionUpgrades", isEnabled)

scope:ScreenGui({
    Name = "ExpeditionUpgrades",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if use(isEnabled) then
                return scope:ExpeditionUpgrades({
                    ButtonLayout = Information.Expeditions.Buildings.ResearchLab.Tree.ButtonLayout,
                    UpgradeLayout = Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeLayout,
                    UpgradeInfo = Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo,
                    OnClose = function()
                        Actions.ToggleMenu("ExpeditionUpgrades", false)
                    end
                })
            end
        end)
    }
})
scope:BindAction("ExpeditionUnlockUpgrade", function(upgrade: string)
    Nodes.RESEARCHLAB_UNLOCK_UPGRADE:FireServer(upgrade)
end)
scope:BindAction("ExpeditionResetTree", function()
    Nodes.RESEARCHLAB_RESET_TREE:FireServer()
end)
