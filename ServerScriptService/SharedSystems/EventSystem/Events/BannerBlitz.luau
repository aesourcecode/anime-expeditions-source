local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BannerClass = require(ServerScriptService.LobbySystems.SummonSystem.ServerSummonHandler.BannerClass)
local EventClass = require("../EventClass")
local Nodes = require(ReplicatedStorage.Nodes)

local BannerBlitz = {}
BannerBlitz.__index = BannerBlitz

type BannerBlitz = typeof(setmetatable({} :: {}, BannerBlitz))
export type Class = EventClass.Class & BannerBlitz

function BannerBlitz.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BannerBlitz) :: Class
    setmetatable(BannerBlitz, EventClass)

    return self
end

function BannerBlitz.OnStart(self: Class)
    EventClass.OnStart(self)

    local banners = Nodes.GET_ACTIVE_BANNERS:InvokeSelf()
    local rarityMultipliers = self.EventInfo.RarityMultipliers or {}

    for bannerId, banner: BannerClass.Banner in banners do
        banner:SetRarityMultipliers(rarityMultipliers)
    end

    self.ActiveMaid:GiveTask(Nodes.BANNER_LOADED:Connect(function(_, banner: BannerClass.Banner)
        banner:SetRarityMultipliers(rarityMultipliers)
    end))
end

function BannerBlitz.OnEnd(self: Class)
    EventClass.OnEnd(self)

    local banners = Nodes.GET_ACTIVE_BANNERS:InvokeSelf()

    for bannerId, banner: BannerClass.Banner in banners do
        banner:ResetBannerInfo()
    end
end

return BannerBlitz
