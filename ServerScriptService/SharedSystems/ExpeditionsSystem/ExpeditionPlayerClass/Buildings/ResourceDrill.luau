local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)

local ResourceBuilding = require(script.Parent.ResourceBuilding)

local ResourceDrill = {}
ResourceDrill.__index = ResourceDrill

export type Class = typeof(setmetatable({} :: {}, ResourceDrill)) & ResourceBuilding.Class

function ResourceDrill.new(player: Player, buildingName: string)
    local self = setmetatable(ResourceBuilding.new(player, buildingName) :: any, ResourceDrill) :: Class
    setmetatable(ResourceDrill, ResourceBuilding)

    return self
end

function ResourceDrill.OpenGeode(self: Class, geodeName: string, playerLimitConfirmed: boolean): { Types.RewardEntry }?
    if not self.PlayerClass:Debounce("OpenGeode", Information.Traits.RerollDebounce) then
        return
    end

    local geodeName = geodeName or "ExpeditionGeode"
    assert(string.find(geodeName, "ExpeditionGeode") ~= nil, `invalid geodeName {geodeName}`)

    local _, rewardEntries = self.PlayerClass:OpenLootbox(geodeName, 1, true, playerLimitConfirmed)
    return rewardEntries
end

return ResourceDrill
