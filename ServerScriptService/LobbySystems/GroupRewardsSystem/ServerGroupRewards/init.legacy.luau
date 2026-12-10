local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Types = require(Shared:WaitForChild("Types"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local RoleRewards = require(script.RoleRewards)

const MEMBER_REWARDS = {
    { Asset = "TraitReroll", Amount = 2 },
    { Asset = "StatReroll", Amount = 2 },
    { Asset = "StatLock", Amount = 2 },
    { Asset = "Gem", Amount = 250 },
    { Asset = "Gold", Amount = 500 }
}

local function grantMemberRewards(player: Player)
    local playerClass = PlayerClasses[player]

    if not Information:IsInGroup(player) then
        playerClass:SendWarning("You must be in the official group to claim this reward!")
        Nodes.PROMPT_JOIN_GROUP:FireClient(player)
        return
    end

    if playerClass:Get({ "GroupRewardClaimTime" }) then
        playerClass:SendWarning("You've already claimed the group reward!")
        return
    end

    playerClass:Set({ "GroupRewardClaimTime" }, os.time())
    playerClass:SendSuccess("Successfully claimed group rewards!")
    playerClass:AddRewardEntries(MEMBER_REWARDS, nil, true)
end

-- If player has claimed role rewards from a role they no longer own, removes associated
-- rewards.
local function revokeRoleRewards(player: Player)
    local playerClass = PlayerClasses[player]

    for requiredRole, rewards in RoleRewards.Rewards do
        if RoleRewards.UnstrictRewards[requiredRole] then
            continue
        end
        if not playerClass:Get({ "ClaimedRoleRewards", requiredRole }) then
            continue
        end
        if playerClass:HasGroupRole(requiredRole) then
            continue
        end
        if not PlayerClasses[player] then
            return
        end

        for _, rewardEntry: Types.RewardEntry in rewards do
            if not playerClass:HasAsset(rewardEntry.Asset) then
                continue
            end

            local assetType = Information:GetAssetType(rewardEntry.Asset)
            playerClass:RemoveAsset(assetType, rewardEntry.Asset, rewardEntry.Amount)
        end
        playerClass:ReconcileSet({ "ClaimedRoleRewards", requiredRole }, nil)
    end
end

-- If player has any roles with defined rewards, grants them and marks as claimed.
local function grantRoleRewards(player: Player)
    local playerClass = PlayerClasses[player]

    for requiredRole, rewards in RoleRewards.Rewards do
        if playerClass:Get({ "ClaimedRoleRewards", requiredRole }) then
            continue
        end
        if not playerClass:HasGroupRole(requiredRole) then
            continue
        end
        if not PlayerClasses[player] then
            return
        end

        playerClass:AddRewardEntries(rewards)
        playerClass:ReconcileSet({ "ClaimedRoleRewards", requiredRole }, true)
    end
end

local function handleRoleRewards(player: Player)
    local success, result = pcall(grantRoleRewards, player)
    if not success then
        warn(result)
    end
    local success, result = pcall(revokeRoleRewards, player)
    if not success then
        warn(result)
    end
end

Nodes.GROUP_REWARDS_CLAIM:Connect(grantMemberRewards)

Nodes.HANDLE_ROLE_REWARDS:IgnoreClient()
Nodes.HANDLE_ROLE_REWARDS:Connect(handleRoleRewards)
