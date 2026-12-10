local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

local PreRelease = {}
PreRelease.__index = PreRelease

type PreRelease = typeof(setmetatable(
    {} :: {
        Players: { [Player]: any }
    },
    PreRelease
))
export type Class = PreRelease & EventClass.Class

function PreRelease.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, PreRelease) :: Class
    setmetatable(PreRelease, EventClass)

    self.Players = {}

    return self
end

function PreRelease.Initialize(self: Class)
    EventClass.Initialize(self)

    self.Maid:GiveTask(Nodes.PRE_RELEASE_IS_EARLY_ACCESS:Connect(function()
        return self:IsEarlyAccessOpen()
    end))
    self.Maid:GiveTask(Nodes.PRE_RELEASE_IS_EARLY_ACCESS_PLUS:Connect(function()
        return self:IsEarlyAccessPlusOpen()
    end))
    self.Maid:GiveTask(Nodes.PRE_RELEASE_IS_FULL_ACCESS:Connect(function()
        return self:IsFullAccessOpen()
    end))
end

function PreRelease.OnStart(self: Class)
    EventClass.OnStart(self)

    -- Nodes
    self.ActiveMaid:GiveTask(Nodes.PRE_RELEASE_CLAIM_MILESTONE:Connect(function(player: Player, ...)
        self:ClaimMilestone(player, ...)
    end))
    self.ActiveMaid:GiveTask(Nodes.AFK_CHAMBER_PLAYER_ADDED:Connect(function(player: Player, accumulatedRewards: {})
        self:AddPlayerToChamber(player, accumulatedRewards)
    end))
    self.ActiveMaid:GiveTask(Nodes.AFK_CHAMBER_PLAYER_REMOVED:Connect(function(player: Player)
        self:RemovePlayerFromChamber(player)
    end))
end

function PreRelease.OnEnd(self: Class)
    EventClass.OnEnd(self)

    -- When event's over, claim all milestones and remove all players
    for player in self.Players do
        self:ClaimAllMilestones(player)
        self:RemovePlayerFromChamber(player)
    end

    -- When event's over, auto claim players' milestones on login
    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        self:ClaimAllMilestones(player)
    end))
end

function PreRelease.IsMilestoneClaimed(self: Class, playerClass: PlayerClasses.Class, milestoneIndex: string): boolean
    return playerClass:Get({ "EventData", self.EventInfo.DataKey, "ClaimedMilestones", milestoneIndex }) ~= nil
end

function PreRelease.IsEarlyAccessOpen(self: Class)
    local openTime = self.EventInfo.EarlyAccessTime
    if not openTime then
        return false
    end

    return os.time() >= openTime
end

function PreRelease.IsEarlyAccessPlusOpen(self: Class)
    local openTime = self.EventInfo.EarlyAccessPlusTime
    if not openTime then
        return false
    end

    return os.time() >= openTime
end

function PreRelease.IsFullAccessOpen(self: Class)
    local openTime = self.EventInfo.ReleaseTime
    if not openTime then
        return false
    end

    return os.time() >= openTime
end

function PreRelease.GetIntervalMultiplier(self: Class, playerClass: PlayerClasses.Class): number
    local chamberBoost = playerClass:GetAFKChamberBoost()
    return 1 - chamberBoost
end

function PreRelease.AddPlayerToChamber(self: Class, player: Player, accumulatedRewards: {}?)
    local playerClass = PlayerClasses[player]
    local maid = Maid.new()
    self.ActiveMaid[player] = maid
    self.Players[player] = true

    playerClass.Maid:GiveTask(maid)
    playerClass:SessionSet({ "PreReleaseChamber" }, {
        StartTime = os.time(),
        Rewards = accumulatedRewards or {}
    })

    maid:GiveTask(function()
        self:RemovePlayerFromChamber(player)
    end)

    maid:GiveTask(task.spawn(function()
        while true do
            local intervalMultiplier = self:GetIntervalMultiplier(playerClass)
            task.wait(self.EventInfo.RewardInterval * intervalMultiplier)
            self:GrantRewards(playerClass, self.EventInfo.BaseRewards)
        end
    end))
end

function PreRelease.RemovePlayerFromChamber(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if playerClass then
        local startTime = playerClass:SessionGet({ "PreReleaseChamber", "StartTime" }) or os.time()
        local currentTime = playerClass:Get({ "EventData", self.EventInfo.DataKey, "TotalTime" }) or 0
        local timeElapsed = os.time() - startTime

        playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "TotalTime" }, currentTime + timeElapsed)
        playerClass:SessionSet({ "PreReleaseChamber" }, nil)
    end

    self.ActiveMaid[player] = nil
    self.Players[player] = nil
end

function PreRelease.GrantRewards(self: Class, playerClass: PlayerClasses.Class, rewards: { Types.RewardEntry })
    local currentRewards = playerClass:SessionGet({ "PreReleaseChamber", "Rewards" }) or {}
    local _, _, givenRewards = playerClass:TryRewardEntries(rewards, nil, nil, nil, { SourceType = "AFKChamber" })

    for _, reward in givenRewards do
        table.insert(currentRewards, reward)
    end

    playerClass:SessionSet({ "PreReleaseChamber", "Rewards" }, Information:MergeRewardEntries(currentRewards, true))
end

function PreRelease.IsMilestoneClaimable(self: Class, player: Player, milestoneIndex: number | string): boolean
    local playerClass = PlayerClasses[player]
    local milestoneIndex = tostring(milestoneIndex)

    local milestoneInfo = self.EventInfo.Milestones[tonumber(milestoneIndex)]
    if not milestoneInfo or self:IsMilestoneClaimed(playerClass, milestoneIndex) then
        return false
    end

    -- Allow EA+ to instantly claim all chamber milestones
    local hasEarlyAccessPlus = playerClass:HasTitle("EarlyAccessPlusTitle")
    if hasEarlyAccessPlus then
        return true
    end

    local requiredTime = milestoneInfo.Time
    local startTime = playerClass:SessionGet({ "PreReleaseChamber", "StartTime" }) or os.time()
    local savedTime = playerClass:Get({ "EventData", self.EventInfo.DataKey, "TotalTime" }) or 0
    local totalTime = savedTime + (os.time() - startTime)
    return totalTime >= requiredTime
end

function PreRelease.ClaimMilestone(self: Class, player: Player, milestoneIndex: number | string)
    local playerClass = PlayerClasses[player]
    local milestoneIndex = tostring(milestoneIndex)

    local milestoneInfo = self.EventInfo.Milestones[tonumber(milestoneIndex)]
    assert(milestoneInfo, `Player {player.Name} sent an invalid milestoneIndex {milestoneIndex}`)
    if not self:IsMilestoneClaimable(player, milestoneIndex) then
        return
    end

    playerClass:AddRewardEntries({ milestoneInfo.Reward }, true, true, true, { SourceType = "AFKChamber" })
    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClaimedMilestones", milestoneIndex }, true)
end

function PreRelease.ClaimAllMilestones(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    local totalRewards = {}

    for milestoneIndex, milestoneInfo in self.EventInfo.Milestones do
        local milestoneIndex = tostring(milestoneIndex)
        if not self:IsMilestoneClaimable(player, milestoneIndex) then
            continue
        end

        table.insert(totalRewards, milestoneInfo.Reward)
        playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClaimedMilestones", milestoneIndex }, true)
    end
    if next(totalRewards) then
        playerClass:AddRewardEntries(totalRewards, false, true, true, { SourceType = "AFKChamber" })
        playerClass:SendSuccess(`Claimed {#totalRewards} Pre-Release rewards!`, 10)
    end
end

return PreRelease
