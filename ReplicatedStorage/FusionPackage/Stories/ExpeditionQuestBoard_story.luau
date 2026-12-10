local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ExpeditionBuilding = require(Package.Components.Expeditions.ExpeditionBuilding)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.ExpeditionData = {
        Projects = {
            Project1 = {
                Active = true
            }
        },
        Buildings = {
            QuestBoard = {
                Upgrade = 1,
                Exp = 5,
                Milestone = 2,

                ClaimedMilestones = {
                    Milestone1 = true
                },
                LastResetKey = Dependencies.Information.Quests:GetCategoryResetKey(
                    Dependencies.Information.Expeditions.Milestones.QuestCategory
                )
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
            scope:ExpeditionBuilding({
                Building = "QuestBoard"
            })
        }
    }

    scope:TooltipController({})

    scope:BindAction("ExpeditionBuilding_ClaimMilestoneReward", function(index: number)
        playerData.ExpeditionData.Buildings.QuestBoard.ClaimedMilestones[`Milestone{index}`] = true
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
