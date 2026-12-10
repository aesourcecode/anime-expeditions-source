local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Types = require(ReplicatedStorage.Shared.Types)
local replicaToken = ReplicaService.Token(`BattlepassData`)

export type Properties = {
    DataKey: string,
    BattlepassInfo: BattlepassInfo?,
    Replicates: boolean?
}
export type RewardTier = "Free" | "Premium"
export type Reward = {
    [number]: { Types.RewardEntry }
}
export type BattlepassInfo = {
    DisplayName: string?,
    ExpPerLevel: number?,

    Rewards: { Reward },
    EndTime: number?,
    StartTime: number?,
    ProductId: number
}
export type BattlepassData = {
    Level: number,
    EXP: number,
    Premium: boolean?,

    Claimed: {
        Free: {
            [string]: true
        },
        Premium: {
            [string]: true
        }
    }
}

local Battlepass = {}
Battlepass.__index = Battlepass

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        BattlepassInfo: BattlepassInfo,

        Maid: Maid.Class
    },
    Battlepass
))

function Battlepass.new(props: Properties): Class
    local self = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                DataKey = props.DataKey
            }
        }),
        BattlepassInfo = props.BattlepassInfo or {},
        Replicates = props.Replicates,
        RewardDisplay = "Battlepass",

        Maid = Maid.new()
    }, Battlepass) :: Class

    if props.Replicates then
        self.Replica:Set({ "BattlepassInfo" }, self.BattlepassInfo)

        self.Maid:GiveTask(Nodes.LIVE_SYNC_CHANGES:Connect(function(moduleName: string)
            if moduleName == "Battlepass" then
                self.Replica:Set({ "BattlepassInfo" }, self.BattlepassInfo)
            end
        end))
    end

    self.Maid:GiveTask(task.spawn(function()
        while not self:IsActive() do
            task.wait(5)
        end

        -- Initialize player battlepass data
        for player, playerClass in PlayerClasses do
            self:InitializePlayer(player)
        end
        self.Maid:GiveTask(Nodes.PLAYER_CLASS_LOADED:Connect(function(player: Player, playerClass: PlayerClasses.Class)
            self:InitializePlayer(player)
        end))
    end))

    self.Maid:GiveTask(Nodes.BATTLEPASS_CHANGED:Connect(function(changedKey: string, newInfo: any)
        if changedKey ~= props.DataKey then
            return
        end
        self.BattlepassInfo = newInfo

        if props.Replicates then
            self.Replica:Set({ "BattlepassInfo" }, self.BattlepassInfo)
        end
    end))

    return self
end

-- // Battlepass

function Battlepass.GetDefaultData(self: Class)
    return {
        Level = 0,
        EXP = 0,
        Premium = nil,

        Claimed = {
            Free = {
                ["1"] = nil
            },
            Premium = {
                ["1"] = nil
            }
        }
    }
end

function Battlepass.GetDataKey(self: Class): string
    return self.Replica.Data.DataKey
end

function Battlepass.SetBattlepassInfo(self: Class, info: BattlepassInfo)
    self.BattlepassInfo = info

    if self.Replicates then
        self.Replica:Set({ "BattlepassInfo" }, info)
    end
end

function Battlepass.GetDisplayName(self: Class)
    return self.BattlepassInfo.DisplayName or self:GetDataKey()
end

function Battlepass.GetExpName(self: Class)
    return self.BattlepassInfo.EXP or "BattlepassEXP"
end

-- Returns the amount of battlepass exp required per level
function Battlepass.GetExpPerLevel(self: Class)
    return self.BattlepassInfo.ExpPerLevel or Information.Battlepass.DefaultExpPerLevel
end

-- Returns the last battlepass level that contains rewards
function Battlepass.GetMaxLevel(self: Class): number
    return #self.BattlepassInfo.Rewards
end

function Battlepass.GetReward(self: Class, rewardIndex: number, rewardTier: string): Types.RewardEntry?
    local rewards = self.BattlepassInfo.Rewards[rewardIndex] or {}
    return rewards[rewardTier]
end

function Battlepass.GetQuestExp(self: Class, category: string, questName: string): number
    if category == "Daily" and questName == "CompleteAll" then
        return 1000
    end
    if category == "Weekly" and questName == "CompleteAll" then
        return 2500
    end

    if category == "Daily" then
        return 100
    elseif category == "Weekly" then
        return 250
    end
end

-- Returns whether or not the Battlepass is active, defined from StartTime and EndTime.
function Battlepass.IsActive(self: Class): boolean
    local now = os.time()

    if self.BattlepassInfo.StartTime and now < self.BattlepassInfo.StartTime then
        return false
    end
    if self.BattlepassInfo.EndTime and now > self.BattlepassInfo.EndTime then
        return false
    end
    return true
end

-- // Player

-- Initializes player battlepass data
function Battlepass.InitializePlayer(self: Class, player: Player)
    local battlepassData = self:GetBattlepassData(player)
    if not battlepassData then
        self:ResetToDefault(player)
    end
end

-- Resets the specified player's Battlepass data
function Battlepass.ResetToDefault(self: Class, player: Player)
    local dataKey = self:GetDataKey()
    local defaultData = self:GetDefaultData()
    local playerClass = PlayerClasses[player]
    playerClass:Set({ "BattlepassData", dataKey }, defaultData)
end

-- Returns whether or not the specified player's owns the premium Battlepass tier
function Battlepass.HasPremium(self: Class, player: Player): boolean
    local battlepassData = self:GetBattlepassData(player)
    return battlepassData.Premium == true
end

-- Sets whether or not the Battlepass premium tier is unlocked the specified player
function Battlepass.SetPremium(self: Class, player: Player, isPremium: boolean)
    local playerClass = PlayerClasses[player]
    local dataKey = self:GetDataKey()
    playerClass:Set({ "BattlepassData", dataKey, "Premium" }, isPremium)
end

-- Unlocks the premium Battlepass tier for the specified player
function Battlepass.GivePremium(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local dataKey = self:GetDataKey()
    playerClass:Set({ "BattlepassData", dataKey, "Premium" }, true)

    return true
end

-- Returns the specified player's current Battlepass level
function Battlepass.GetLevel(self: Class, player: Player): number
    local battlepassData = self:GetBattlepassData(player)
    return battlepassData.Level
end

-- Returns the specified player's current Battlepass exp
function Battlepass.GetExp(self: Class, player: Player): number
    local battlepassData = self:GetBattlepassData(player)
    return battlepassData.EXP
end

function Battlepass.GetBoostedEXP(self: Class, amount: number): number
    local expBoost = Nodes.EVENT_GET_GLOBAL_BOOST:InvokeSelf("BattlepassEXPBoost") or 0
    local multiplier = 1 + (expBoost / 100)
    return amount * multiplier
end

-- Returns whether or not the player has more rewards to unlock on the Battlepass
function Battlepass.IsMaxLevel(self: Class, player: Player): boolean
    local battlepassLevel = self:GetLevel(player)
    return battlepassLevel >= self:GetMaxLevel()
end

function Battlepass.SetExp(self: Class, player: Player, amount: number)
    local dataKey = self:GetDataKey()
    local playerClass = PlayerClasses[player]
    playerClass:SetDeferred({ "BattlepassData", dataKey, "EXP" }, amount, 0.5)
end

function Battlepass.SetLevel(self: Class, player: Player, amount: number)
    local dataKey = self:GetDataKey()
    local playerClass = PlayerClasses[player]
    playerClass:SetDeferred({ "BattlepassData", dataKey, "Level" }, amount, 0.5)
end

function Battlepass.AddLevel(self: Class, player: Player, amount: number)
    local dataKey = self:GetDataKey()
    local playerClass = PlayerClasses[player]
    local currentLevel = self:GetLevel(player)
    local maxLevel = self:GetMaxLevel()
    local newLevel = math.min(currentLevel + amount, maxLevel)
    playerClass:SetDeferred({ "BattlepassData", dataKey, "Level" }, newLevel, 0.5)
end

-- Adds exp to the specified player's Battlepass. Increments player's level when total exp
-- exceed the Battlepass's ExpPerLevel.
function Battlepass.AddExp(self: Class, player: Player, amount: number)
    local playerClass = PlayerClasses[player]
    local currentExp = self:GetExp(player)
    local amount = self:GetBoostedEXP(amount)
    local newExp = currentExp + amount

    if not self:IsMaxLevel(player) then
        local currentLevel = self:GetLevel(player)
        local maxLevel = self:GetMaxLevel()
        local expPerLevel = self:GetExpPerLevel()
        local gainedLevels = math.min(math.floor(newExp / expPerLevel), maxLevel - currentLevel)

        if gainedLevels > 0 then
            local newLevel = currentLevel + gainedLevels
            self:SetLevel(player, newLevel)

            newExp -= gainedLevels * expPerLevel
            local levelDisplay = if self:GetDataKey() == "Fishing"
                then self.RewardDisplay
                else `{self:GetDisplayName()} Battlepass`
            playerClass:SendSuccess(`You've gained +{gainedLevels} {levelDisplay} level!`)
        end
        playerClass:SendItemNotification(self:GetExpName(), amount)
    end
    self:SetExp(player, newExp)
end

-- Returns the Player's Battlepass Data
function Battlepass.GetBattlepassData(self: Class, player: Player): BattlepassData
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    return playerClass:Get({ "BattlepassData", dataKey })
end

-- Returns the Player's Battlepass Reward History
function Battlepass.GetClaimHistory(self: Class, player: Player, rewardTier: RewardTier): { [string]: true }
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    return playerClass:Get({ "BattlepassData", dataKey, "Claimed", rewardTier }) or {}
end

-- Returns whether or not the player has already claimed the specified reward
function Battlepass.IsRewardClaimed(self: Class, player: Player, rewardIndex: number, rewardTier: RewardTier): boolean
    local claimHistory = self:GetClaimHistory(player, rewardTier)
    assert(claimHistory, `Unable to retrieve claim history for player {player}`)

    local dataKey = self:GetDataKey()
    return claimHistory[tostring(rewardIndex)] == true
end

-- Returns whether or not the player has unlocked the specified reward
function Battlepass.IsRewardClaimable(self: Class, player: Player, rewardIndex: number): boolean
    local dataKey = self:GetDataKey()
    local battlepassLevel = self:GetLevel(player)

    return battlepassLevel >= rewardIndex
end

-- Returns whether or not the player is able to claim the specified reward tier
function Battlepass.IsRewardTierClaimable(self: Class, player: Player, rewardTier: RewardTier): boolean
    return rewardTier == "Free" or self:HasPremium(player)
end

-- Mark the specified reward as claimed in the player's claim history
function Battlepass.SetRewardClaimed(self: Class, player: Player, rewardIndex: number, rewardTier: RewardTier)
    local playerClass = PlayerClasses[player]
    local dataKey = self:GetDataKey()
    playerClass:ReconcileSet({ "BattlepassData", dataKey, "Claimed", rewardTier, tostring(rewardIndex) }, true)
end

function Battlepass.GetRewardSource(self: Class): Types.RewardSource
    return {
        SourceType = "Battlepass",
        SourceSku = self:GetDataKey()
    }
end

function Battlepass.ClaimReward(self: Class, player: Player, rewardIndex: number, rewardTier: RewardTier)
    local reward = self:GetReward(rewardIndex, rewardTier)
    assert(reward, `Player {player} sent invalid parameters rewardIndex {rewardIndex} rewardTier {rewardTier}`)

    local playerClass = PlayerClasses[player]

    if not self:IsActive() then
        playerClass:SendWarning(`This battlepass isn't available right now!`)
        return false
    end

    if self:IsRewardClaimed(player, rewardIndex, rewardTier) then
        playerClass:SendWarning(`You already claimed this reward!`)
        return false
    end

    if not self:IsRewardClaimable(player, rewardIndex) then
        playerClass:SendWarning(`You can't claim this reward yet!`)
        return false
    end

    if not playerClass:CanReceiveAsset(reward.Asset, reward.Amount) then
        playerClass:SendWarning(`Unable to exceed inventory limit!`)
        return false
    end

    if not self:IsRewardTierClaimable(player, rewardTier) then
        playerClass:SendWarning(`You don't own the Premium tier of this pass!`)
        return false
    end

    if not playerClass:Debounce(`BattlepassClaim`, 0.25) then
        return
    end

    self:SetRewardClaimed(player, rewardIndex, rewardTier)
    playerClass:SendSuccess(`Successfully claimed {self.RewardDisplay} reward!`)

    local source = self:GetRewardSource()
    return Nodes.GRANT_REWARDS:InvokeSelf(player, { reward }, nil, source)
end

function Battlepass.ClaimAllRewards(self: Class, player: Player)
    local playerClass = PlayerClasses[player]

    if not self:IsActive() then
        playerClass:SendWarning(`This battlepass isn't available right now!`)
        return
    end

    if not playerClass:Debounce(`BattlepassClaim`, 1) then
        return
    end

    local level = self:GetLevel(player)
    if level <= 0 then
        return
    end

    local totalRewards = {}
    for _, rewardTier in { "Free", "Premium" } do
        if not self:IsRewardTierClaimable(player, rewardTier) then
            continue
        end

        for rewardIndex = 1, level do
            local reward = self:GetReward(rewardIndex, rewardTier)
            if not reward then
                print(rewardIndex, rewardTier)
                continue
            end

            if self:IsRewardClaimed(player, rewardIndex, rewardTier) then
                continue
            end

            if not playerClass:CanReceiveAsset(reward.Asset, reward.Amount or 1) then
                continue
            end

            table.insert(totalRewards, reward)
            self:SetRewardClaimed(player, rewardIndex, rewardTier)
        end
    end

    local rewardCount = #totalRewards
    if rewardCount > 0 then
        local suffix = if rewardCount ~= 1 then "s" else ""
        playerClass:SendSuccess(`Successfully claimed {rewardCount} {self.RewardDisplay} reward{suffix}!`)
        playerClass:PromptObtainedRewardSlots(totalRewards)

        local source = self:GetRewardSource()
        Nodes.GRANT_REWARDS:InvokeSelf(player, totalRewards, nil, source)
    end
end

function Battlepass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

return Battlepass
