local ServerScriptService = game:GetService("ServerScriptService")

local BannerClass = require(ServerScriptService.LobbySystems.SummonSystem.ServerSummonHandler.BannerClass)
local _random = Random.new()

local Default = {}
Default.__index = Default

type Default = typeof(setmetatable({} :: {}, Default))
export type Class = Default & BannerClass.Banner

function Default.new(bannerId: string, bannerInfo: {}): Class
    local self = setmetatable(BannerClass.new(bannerId, bannerInfo) :: any, Default) :: Class
    setmetatable(Default, BannerClass)
    return self
end

return Default
