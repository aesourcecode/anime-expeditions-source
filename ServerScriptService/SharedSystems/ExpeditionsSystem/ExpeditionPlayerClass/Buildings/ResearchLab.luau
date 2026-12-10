local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local ExpeditionsInfo = Information.Expeditions

local BaseBuilding = require(script.Parent.BaseBuilding)

local ResearchLab = {}
ResearchLab.__index = ResearchLab

export type Class = BaseBuilding.Class & {}

function ResearchLab.new(player: Player)
    local self = setmetatable(BaseBuilding.new(player, script.Name) :: any, ResearchLab) :: Class
    setmetatable(ResearchLab, BaseBuilding)

    self:Initialize()
    return self
end

function ResearchLab.Initialize(self: Class)
    -- self:UpdateResearchProjectData()
end

function ResearchLab.OnUpgraded(self: Class, newUpgrade: number)
    -- self:UpdateResearchProjectData()
end

function ResearchLab.GetUpgrades(self: Class)
    return self.PlayerClass:GetExpeditionUpgrades()
end

function ResearchLab.GetAvailableUpgrades(self: Class)
    return ExpeditionsInfo:GetResearchLabTreeUpgrades(self.PlayerClass:GetExpeditionData())
end

function ResearchLab.Unlock(self: Class, skillTreeUpgrade: string)
    local unlockedUpgrades = self:GetUpgrades()
    local upgradeInfo = self.BuildingInfo.Tree.UpgradeInfo

    local nextKey = self.BuildingInfo.Tree:GetNextUpgradeKey(unlockedUpgrades, skillTreeUpgrade)
    assert(nextKey, `Player {self.Player.Name} has already maxed out {skillTreeUpgrade}`)

    local nextUpgradeInfo = upgradeInfo[nextKey]
    assert(nextUpgradeInfo, `Upgrade info not found for {nextKey}`)

    local upgradeLevel = self:GetUpgradeLevel()
    if not upgradeLevel then
        return
    end

    local canUnlock, reason = self.BuildingInfo.Tree:CanUnlock(unlockedUpgrades, nextKey, upgradeLevel)
    if not canUnlock then
        local reasonMessages = {
            Unlocked = "You've already unlocked this!",
            Requirement = "You need to unlock its prerequisite first!",
            Locked = "This upgrade isn't unlockable yet!",
            BuildingUpgrade = "Upgrade the Research Lab to unlock this!"
        }

        self.PlayerClass:SendWarning(reasonMessages[reason] or "You cannot unlock this yet!")

        return
    end

    local requirements = nextUpgradeInfo.Requirements or {}
    local rewardSource = {
        SourceType = "ExpeditionBuilding",
        SourceSku = "ResearchLab"
    }
    if self.PlayerClass:TryRemoveRequirements(requirements, nil, rewardSource) then
        self.PlayerClass:Set({ "ExpeditionData", "Upgrades", nextKey }, true)
        self.PlayerClass:IncrementQuestObjective("UnlockExpeditionTreeUpgrade", 1, {
            Upgrade = nextKey
        })
        self.PlayerClass:SendSuccess(`{nextUpgradeInfo.Name} Unlocked!`)
    else
        self.PlayerClass:SendWarning("You don't have enough for that!")
    end
end

-- Clears upgrades & refunds
function ResearchLab.ResetTreeProgress(self: Class)
    local unlockedUpgrades = self:GetUpgrades()
    local upgradeInfo = self.BuildingInfo.Tree.UpgradeInfo

    local totalRequirements = {}
    local refundCount = 0

    for key, unlocked in unlockedUpgrades do
        if not unlocked then
            continue
        end
        local info = upgradeInfo[key]
        if not info then
            continue
        end

        local requirements = info.Requirements or {}
        for _, requirementEntry in requirements do
            table.insert(totalRequirements, requirementEntry)
        end
        self.PlayerClass:Set({ "ExpeditionData", "Upgrades", key }, nil)
        refundCount += 1
    end

    local suffix = if refundCount == 1 then "" else "s"
    self.PlayerClass:SendSuccess(`Refunded {refundCount} upgrade{suffix}!`)

    if #totalRequirements > 0 then
        self.PlayerClass:AddRewardEntries(totalRequirements, true, true, true, {
            SourceType = "Refund"
        })
    end
end

-- Research Projects function ResearchLab.AddProject(self: Class, projectName: string,
-- autoActivate: boolean?) self.PlayerClass:Set({"ExpeditionData", "Projects",
-- projectName}, { Progress = 0, Active = autoActivate or false, Pinned = false, }) end

-- function ResearchLab.UpdateResearchProjectData(self: Class) local currentUpgradeLevel =
-- self:GetUpgradeLevel() local projects = self.PlayerClass:GetProjects() for projectName,
-- projectInfo in self.BuildingInfo.Projects do if projectInfo.RequiredBuildingUpgrade >
-- currentUpgradeLevel then continue end if projects[projectName] then continue end

--      self:AddProject(projectName)
--  end end

-- function ResearchLab.ActivateProject(self: Class, projectName: string) local projects =
-- self.PlayerClass:GetProjects() if not projects[projectName] then
-- self.PlayerClass:SendWarning(`You do not have this project!`) return end

--  if projects[projectName].Active then
--  self.PlayerClass:SendWarning(`This project is already active!`) return end

--  self.PlayerClass:Set({"ExpeditionData", "Projects", projectName, "Active"}, true)
--  self.PlayerClass:IncrementQuestObjective("SelectResearchProject", 1, { Project =
--  projectName, })

--  -- Deactivate other projects for pName, pData in projects do if pName == projectName
--  then continue end self.PlayerClass:Set({"ExpeditionData", "Projects", pName,
--  "Active"}, false) end end

-- function ResearchLab.AddProjectProgress(self: Class, value: number) local
-- activeProjectName = self.PlayerClass:GetActiveProject() if not activeProjectName then
-- return end

--  local projectData = self.PlayerClass:Get({"ExpeditionData", "Projects",
--  activeProjectName}) local projectInfo = self.BuildingInfo.Projects[activeProjectName]

--  local currentProgress = projectData.Progress or 0 local newProgress = currentProgress +
--  value self.PlayerClass:Set({"ExpeditionData", "Projects", activeProjectName,
--  "Progress"}, newProgress)
--  --self.PlayerClass:SendSuccess(`Obtained +{value} research points towards your project!`)

--  if newProgress >= projectInfo.RequiredPoints then self:CompleteProject() end end

-- function ResearchLab.CompleteProject(self: Class) local activeProjectName =
-- self.PlayerClass:GetActiveProject() if not activeProjectName then return end

--  local projectData = self.PlayerClass:Get({"ExpeditionData", "Projects",
--  activeProjectName}) local projectInfo = self.BuildingInfo.Projects[activeProjectName]
--  local currentProgress = projectData.Progress or 0 if currentProgress <
--  projectInfo.RequiredPoints then return end

--  self.PlayerClass:SetValues({"ExpeditionData", "Projects", activeProjectName}, {
--  Progress = 0, Active = false, })

--  local projectRewards = table.clone(projectInfo.Rewards) for _, reward in
--  projectRewards do if reward.IsRandomEquipment then reward.Asset =
--  Information.Equipment:GetRandomEquipmentName() reward.Data = { Quality =
--  Information.Equipment:GetQualityForRarity(reward.Rarity or
--  Information.Equipment:GetRandomRarity()), } warn(reward) end end

--  self.PlayerClass:SendSuccess(`You completed your research project!`)

--  local source = self:GetRewardSource() local rewards =
--  Nodes.GRANT_REWARDS:InvokeSelf(self.Player, projectRewards, nil, source)
--  self.PlayerClass:PromptObtainedRewards(rewards, true) end

-- function ResearchLab.PinProject(self: Class, projectName: string) local projectData =
-- self.PlayerClass:Get({"ExpeditionData", "Projects", projectName}) if not projectData
-- then return end

--  local oldValue = projectData.Pinned if oldValue then
--  self.PlayerClass:Set({"ExpeditionData", "Projets", projectName, "Pinned"}, nil) else
--  self.PlayerClass:Set({"ExpeditionData", "Projets", projectName, "Pinned"}, os.time())
--  end end

return ResearchLab
