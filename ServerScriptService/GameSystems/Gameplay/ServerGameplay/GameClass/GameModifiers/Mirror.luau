local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameModifierClass = require(script.Parent.GameModifierClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local function getPowerOfUnit(unit: UnitClass.Class): number
    if not unit then
        return 0
    end
    local placementStats = unit:GetUpgradeStats()
    local statParameters = unit:GetStatParameters()
    return UnitUtils:GetPower(placementStats, statParameters) or 0
end

local function sortReplicaIdsByPower(units: {}?): { string }
    local ids = {}
    for replicaId, unit in units or {} do
        if unit then
            table.insert(ids, replicaId)
        end
    end
    table.sort(ids, function(a, b)
        local ua, ub = units[a], units[b]
        local pa, pb = getPowerOfUnit(ua), getPowerOfUnit(ub)
        if pa ~= pb then
            return pa > pb
        end
        return a < b
    end)
    return ids
end

local Mirror = {}
Mirror.__index = Mirror
setmetatable(Mirror, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, Mirror))

function Mirror.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), Mirror)
    return self
end

function Mirror.AnnounceResistances(self: Class, resistanceTypes: { string })
    local suffix = if #resistanceTypes == 1 then "" else "s"
    local concat = table.concat(resistanceTypes, ", ")
    self.GameClass:SendDefault(`Mirror has changed enemy resistance{suffix} to {concat}!`)
end

function Mirror.ApplyResistances(self: Class, resistanceTypes: { string }, resistanceAmount: number?)
    local maid = Maid.new()
    self.Maid.MirrorMaid = maid

    for _, enemy: EnemyClass.Class in self.GameClass.Enemies do
        for index, resistanceType in resistanceTypes do
            local resistance = typeof(resistanceAmount) == "table" and resistanceAmount[index] or resistanceAmount
            local cleanup = enemy:AddResistance(resistanceType, resistance, "Modifier")
            local taskId = maid:GiveTask(cleanup)

            maid:GiveTask(enemy.Destroyed:Once(function()
                maid[taskId] = nil
            end))
        end
    end

    maid:Add(self.GameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        if enemy:IsClone() then
            return
        end

        for index, resistanceType in resistanceTypes do
            local resistance = typeof(resistanceAmount) == "table" and resistanceAmount[index] or resistanceAmount
            local cleanup = enemy:AddResistance(resistanceType, resistance, "Modifier")
            local taskId = maid:GiveTask(cleanup)

            maid:GiveTask(enemy.Destroyed:Once(function()
                maid[taskId] = nil
            end))
        end
    end))
end

function Mirror.Initialize(self: Class)
    local resistanceAmount = self.Value or 50
    local resistanceTypes = {}

    self.Maid:Add(task.spawn(function()
        if not self.GameClass:IsActive() then
            self.GameClass.GameStarted:Wait()
        end

        while self.GameClass:IsActive() do
            local units = {}
            for _, gamePlayer in self.GameClass.GamePlayers do
                for _, unit: UnitClass.Class in gamePlayer.GameUnits do
                    units[unit.ID] = unit
                end
            end

            -- pick up to 2 distinct element top units
            local sortedIds = sortReplicaIdsByPower(units)
            table.clear(resistanceTypes)

            for _, replicaId in sortedIds do
                local unit = units[replicaId]
                if not unit then
                    continue
                end

                local element = unit:GetElement()

                if not Information.Elements:IsValidElement(element) then
                    continue
                end

                if table.find(resistanceTypes, element) then
                    continue
                end

                table.insert(resistanceTypes, element)
                if #resistanceTypes >= 2 then
                    break
                end
            end

            if #resistanceTypes == 0 then
                self.GameClass.TimeManager:Wait(5)
            else
                self:ApplyResistances(resistanceTypes, resistanceAmount)
                self:AnnounceResistances(resistanceTypes)
                self.GameClass.TimeManager:Wait(math.random(45, 60))
            end
        end
    end))
end

return Mirror
