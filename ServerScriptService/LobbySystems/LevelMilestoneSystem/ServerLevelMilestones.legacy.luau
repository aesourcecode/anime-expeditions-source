local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function claimLevelMilestone(player: Player, maxLevel: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local maxLevel = maxLevel
        or Information.LevelMilestones.MaxMilestoneCount * Information.LevelMilestones.MilestoneEvery
    assert(maxLevel and typeof(maxLevel) == "number", `Incorrect maxLevel: {maxLevel} to claim milestone`)
    assert(
        maxLevel % Information.LevelMilestones.MilestoneEvery == 0,
        `Incorrect maxLevel: {maxLevel} to claim milestone`
    )

    local playerLevel = playerClass:GetPlayerLevel()
    local totalRewards = {}
    local claimedLevel = 0

    for level = Information.LevelMilestones.MilestoneEvery, maxLevel, Information.LevelMilestones.MilestoneEvery do
        if playerLevel < level then
            break
        end

        local isClaimed = playerClass:Get({ "LevelMilestones", "Claimed", "Level" .. level })
        if isClaimed then
            continue
        end

        local rewardsForLevel = Information.LevelMilestones:GetRewardsForLevel(level)
        if not rewardsForLevel then
            continue
        end

        playerClass:Set({ "LevelMilestones", "Claimed", "Level" .. level }, true)
        playerClass:IncrementQuestObjective("ClaimLevelMilestone", 1, {})
        claimedLevel = level

        for _, reward in rewardsForLevel do
            table.insert(totalRewards, reward)
        end
    end

    if #totalRewards > 0 then
        playerClass:AddRewardEntries(totalRewards, true)
        playerClass:PromptObtainedRewardSlots(totalRewards)
        playerClass:SendSuccess(`You claimed Level Milestone {claimedLevel}!`)
    else
        playerClass:SendWarning(`You don't have any available Level Milestones to claim!`)
    end
end
Nodes.CLAIM_LEVEL_MILESTONE:Connect(claimLevelMilestone)
