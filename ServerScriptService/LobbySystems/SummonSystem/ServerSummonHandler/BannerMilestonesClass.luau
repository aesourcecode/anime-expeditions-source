local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maid = require("@packages/Maid")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

local BannerMilestonesClass = {}
BannerMilestonesClass.__index = BannerMilestonesClass

type BannerMilestonesClass = typeof(setmetatable(
    {} :: {
        BannerID: string,
        BannerInfo: {},
        Maid: Maid.Class
    },
    BannerMilestonesClass
))
export type Class = BannerMilestonesClass

function BannerMilestonesClass.new(bannerId: string, bannerInfo): BannerMilestonesClass
    local self = setmetatable({
        BannerID = bannerId,
        BannerInfo = bannerInfo,
        Maid = Maid.new()
    }, BannerMilestonesClass)

    return self
end

function BannerMilestonesClass.GetMilestoneProgress(
    self: BannerMilestonesClass,
    playerClass: PlayerClasses.Class
): number
    return playerClass:Get({ "BannerData", self.BannerID, "SummonCount" }) or 0
end

function BannerMilestonesClass.GetClaimedMilestones(
    self: BannerMilestonesClass,
    playerClass: PlayerClasses.Class
): { [string]: number }
    return playerClass:Get({ "BannerData", self.BannerID, "ClaimedMilestones" }) or {}
end

function BannerMilestonesClass.GetMilestoneIndex(self: BannerMilestonesClass, playerClass: PlayerClasses.Class): number
    return playerClass:Get({ "BannerData", self.BannerID, "MilestoneIndex" }) or 1
end

function BannerMilestonesClass.GetCurrentMilestones(
    self: BannerMilestonesClass,
    playerClass: PlayerClasses.Class
): { [number]: { Types.RewardEntry } }?
    local summonMilestones = self.BannerInfo.SummonMilestones
    local milestoneIndex = self:GetMilestoneIndex(playerClass)
    return summonMilestones and summonMilestones[milestoneIndex]
end

function BannerMilestonesClass.IncrementMilestoneIndex(self: BannerMilestonesClass, playerClass: PlayerClasses.Class)
    local summonMilestones = self.BannerInfo.SummonMilestones
    local milestoneIndex = self:GetMilestoneIndex(playerClass)
    if not summonMilestones[milestoneIndex + 1] then
        return
    end

    playerClass:SetValues({ "BannerData", self.BannerID }, {
        MilestoneIndex = milestoneIndex + 1,
        ClaimedMilestones = {}
    })
end

function BannerMilestonesClass.ClaimMilestones(self: BannerMilestonesClass, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:Debounce("ClaimMilestones", 1) then
        playerClass:SendWarning(`Please wait and try again!`)
        return
    end

    local currentProgress = self:GetMilestoneProgress(playerClass)
    local claimedMilestones = self:GetClaimedMilestones(playerClass)
    local currentMilestones = self:GetCurrentMilestones(playerClass)

    for milestone, rewards in currentMilestones do
        local key = tostring(milestone)
        if currentProgress < milestone then
            continue
        end
        if claimedMilestones[key] then
            continue
        end

        playerClass:ReconcileSet({ "BannerData", self.BannerID, "ClaimedMilestones", key }, os.time())
        playerClass:TryRewardEntries(rewards, nil, nil, nil, { SourceType = "Banner", SourceSku = "Milestone" })
    end

    -- Increment milestone index if all are claimed
    local isComplete = true
    for milestone in currentMilestones do
        local key = tostring(milestone)
        if not claimedMilestones[key] then
            isComplete = false
            break
        end
    end
    if isComplete then
        self:IncrementMilestoneIndex(playerClass)
    end
end

function BannerMilestonesClass.Destroy(self: BannerMilestonesClass)
    self.Maid:Destroy()
    table.clear(self)
    table.freeze(self)
end

return BannerMilestonesClass
