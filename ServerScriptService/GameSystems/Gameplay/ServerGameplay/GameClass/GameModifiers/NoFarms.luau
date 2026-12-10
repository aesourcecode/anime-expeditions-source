local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameModifierClass = require(script.Parent.GameModifierClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local NoFarms = {}
NoFarms.__index = NoFarms
setmetatable(NoFarms, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, NoFarms))

function NoFarms.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), NoFarms)
    return self
end

function NoFarms.Initialize(self: Class)
    self.Maid:Add(self.GameClass.GameModifiers:OnCanPlaceUnit(function(params)
        local unitName = params.UnitName
        if not unitName then
            return
        end

        local unitInfo = Information:GetAsset(unitName)
        if not unitInfo then
            return
        end

        local upgrade0Stats = UnitUtils:GetUpgradeStats(unitName, 0)
        if not upgrade0Stats then
            return
        end

        local isFarm = (upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0)
        if isFarm then
            return false, `No Farm units allowed!`
        end
    end))
end

return NoFarms
