local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ExpeditionBuilding = require(Package.Components.Expeditions.ExpeditionBuilding),
    ExpeditionUpgrades = require(Package.Components.Expeditions.ExpeditionUpgrades)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    local isBuildingVisible = scope:Value(true)

    playerData.Settings = {
        EquipmentStatFiltering = {
            Mythic = true,
            Rare = true
        }
    }
    playerData.ExpeditionData = {
        Projects = {
            Project1 = {
                Active = true
            }
        },
        Buildings = {
            GoldMine = {
                Upgrade = 1
            },
            ResearchLab = {
                Upgrade = 1
            },
            TrainingGrounds = {
                Upgrade = 2,

                Units = {
                    ["1"] = os.time() - (5 * 15 * 60)
                }
            },
            Armory = {
                Upgrade = 3
            }
        },
        Upgrades = {
            IncreasedRewards1 = true,
            IncreasedRewards2 = true,
            IncreasedRewards3 = true,
            IncreasedRewards4 = true,
            IncreasedRewards5 = true,
            IncreasedRewards6 = true,
            IncreasedRewards7 = true,
            IncreasedRewards8 = true,
            IncreasedRewards9 = true
        }
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:Computed(function(use, scope: typeof(scope))
                if not use(isBuildingVisible) then
                    return
                end

                return scope:ExpeditionBuilding({
                    Building = "ResearchLab"
                })
            end)
        }
    }

    scope:TooltipController({})

    -- Upgrade Tree
    local upgradeTree

    scope:BindAction("ToggleMenu", function()
        if upgradeTree then
            upgradeTree:Destroy()
            upgradeTree = nil
        else
            upgradeTree = scope:ScreenGui({
                ClipToDeviceSafeArea = false,
                ScreenInsets = Enum.ScreenInsets.None,

                [Children] = scope:ExpeditionUpgrades({
                    ButtonLayout = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.ButtonLayout,
                    UpgradeLayout = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeLayout,
                    UpgradeInfo = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo
                })
            })
        end
        isBuildingVisible:set(not upgradeTree)
    end)

    return function()
        scope:doCleanup()
    end
end
