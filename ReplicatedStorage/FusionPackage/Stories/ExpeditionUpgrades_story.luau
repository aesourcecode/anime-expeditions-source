local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    ExpeditionUpgrades = require(Package.Components.Expeditions.ExpeditionUpgrades),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)

    playerData.ExpeditionData = {
        Upgrades = {
            Economy1 = true
        },
        Buildings = {
            ResearchLab = {
                Upgrade = 1
            }
        }
    }
    playerData.ItemData.ExpeditionCoin = {
        Amount = 100000
    }

    scope:ScreenGui({
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,

        [Children] = scope:ExpeditionUpgrades({
            ButtonLayout = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.ButtonLayout,
            UpgradeLayout = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeLayout,
            UpgradeInfo = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo
        })
    })
    scope:TooltipController({})

    scope:BindAction("ExpeditionUnlockUpgrade", function(upgrade: string)
        playerData.ExpeditionData.Upgrades[upgrade] = true
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
