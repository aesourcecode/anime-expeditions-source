local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    QuestCategories = { script.Name },
    ResetInterval = 60 * 30,

    Permanent = true,
    HideFromMenu = true
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetSeed(now: number?): number
    local now = now or os.time()
    return now - (now % self.ResetInterval)
end

function Event:GetTaggedMap(now: number?): string
    if RunService:IsRunning() then
        local Maps = require(ReplicatedStorage.Shared.Information.Maps)
        local seed = self:GetSeed(now)
        return Maps:GetRandomMap("Infinite", seed, { "SpiritCity", "RedLake", "HillOfSwords" })
    end
    return "Dressrosa"
end

function Event:GetTaggedMapData(mapName: string?, now: number?): {}
    local Maps = require(ReplicatedStorage.Shared.Information.Maps)
    local mapName = mapName or self:GetTaggedMap(now)
    local sourceData = Maps:GetMapData("Infinite", mapName)
    local mapData = TableUtils.Copy(sourceData, true)
    mapData.MapType = script.Name
    return mapData
end

function Event:IsMapTagVisible(playerData: {}?): boolean
    if RunService:IsRunning() then
        local playerQuestData = self:GetPlayerQuestData(playerData)
        local questData = playerQuestData.Quest
        return questData and not questData.Claimed
    end
    return true
end

return Event
