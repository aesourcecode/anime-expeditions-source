local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local BannerClass = require(script.BannerClass)
local Banners = script.Parent.Banners

local activeBanners = {} :: { [string]: BannerClass.Banner }

local function getActiveBanners()
    return activeBanners
end

local function getActiveBanner(bannerId: string)
    return activeBanners[bannerId]
end

local function getBannerClass(bannerId: string, bannerInfo: {}): BannerClass.Banner
    local module = Banners:FindFirstChild(bannerId) or Banners.Default
    local class = require(module)
    return class.new(bannerId, bannerInfo)
end

local function initializeBanner(bannerId: string, bannerInfo: {}?): BannerClass.Banner?
    Information:WaitForSync()

    if activeBanners[bannerId] then
        return activeBanners[bannerId]
    end

    local bannerInfo = bannerInfo or Information.BannerInfo.Banners[bannerId]
    if not bannerInfo then
        warn(`Unknown banner {bannerId}`)
        return
    end

    local classModule = Banners:FindFirstChild(bannerId) or Banners.Default
    local success, result = pcall(require, classModule)
    if not success then
        warn(result)
        return
    end

    local bannerClass = result
    local newBanner = bannerClass.new(bannerId, bannerInfo)
    newBanner:Init()

    activeBanners[bannerId] = newBanner
    newBanner.Maid:GiveTask(function()
        activeBanners[bannerId] = nil
    end)

    Nodes.BANNER_LOADED:FireSelf(bannerId, newBanner)
    return newBanner
end

local function initBanners()
    for bannerId, bannerInfo in Information.BannerInfo.Banners do
        if not bannerInfo.Init then
            continue
        end
        initializeBanner(bannerId)
    end
end

local function setBannerPity(player: Player, bannerId: string, amount: number)
    if not activeBanners[bannerId] then
        return
    end
    return activeBanners[bannerId]:IncrementPity(player, amount)
end

local function summonBanner(player: Player, bannerId: string, summonCount: number)
    if not activeBanners[bannerId] then
        return
    end

    local playerClass = PlayerClasses[player]
    if playerClass:IsInGame() or playerClass:IsInAFKChamber() then
        return
    end
    return activeBanners[bannerId]:Summon(player, summonCount)
end

local function claimBannerMilestones(player: Player, bannerId: string)
    local bannerClass = activeBanners[bannerId]
    if not bannerClass or not bannerClass.MilestonesClass then
        return
    end
    return bannerClass.MilestonesClass:ClaimMilestones(player)
end

-- Server
Nodes.GET_ACTIVE_BANNERS:IgnoreClient()
Nodes.GET_ACTIVE_BANNERS:Connect(getActiveBanners)

Nodes.GET_ACTIVE_BANNER:IgnoreClient()
Nodes.GET_ACTIVE_BANNER:Connect(getActiveBanner)

Nodes.INITIALIZE_BANNER:IgnoreClient()
Nodes.INITIALIZE_BANNER:Connect(initializeBanner)

Nodes.SET_BANNER_PITY:IgnoreClient()
Nodes.SET_BANNER_PITY:Connect(setBannerPity)

Nodes.BANNER_LOADED:IgnoreClient()

Information:WaitForSync()
initBanners()

-- Client
Nodes.BANNER_SUMMON:Connect(summonBanner)
Nodes.BANNER_CLAIM_MILESTONES:Connect(claimBannerMilestones)
