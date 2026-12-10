local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameModifierClass = require(script.Parent.GameModifierClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local Resistance = {}
Resistance.__index = Resistance
setmetatable(Resistance, GameModifierClass)

export type Class =
    GameModifierClass.Class
    & typeof(setmetatable(
        {} :: {
            Order: { string },
            CurrentOrder: number
        },
        Resistance
    ))

function Resistance.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), Resistance)

    -- Keep in step with the Resistance description in Information.GameModifiers
    self.Order = { "Flame", "Hydro", "Gale", "Terra", "Light", "Storm", "Dark", "Plasma" }
    self.CurrentOrder = 1

    return self
end

function Resistance.AnnounceChange(self: Class, resistance: string)
    self.GameClass.PlayerGroup:SendGroupDefault(`Resistance changing to {resistance}`, 2)
end

local function LegacyInitialize(self: Class)
    local amount = self.Value or 50
    local randomElement

    self.Maid:Add(task.spawn(function()
        if not self.GameClass:IsActive() then
            self.GameClass.GameStarted:Wait()
        end
        while self.GameClass:IsActive() do
            randomElement = self.Order[self.CurrentOrder]
            self.CurrentOrder = (self.CurrentOrder == #self.Order) and 1 or self.CurrentOrder + 1
            self:AnnounceChange(randomElement)
            self.GameClass.TimeManager:Wait(30)
        end
    end))

    self.Maid:Add(self.GameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        if not randomElement then
            return
        end
        if enemy:IsClone() then
            return
        end
        enemy:AddResistance(randomElement, amount, "Modifier")
    end))
end

local function ModernInitialize(self: Class)
    local amount = self.Value or 50

    local function applyResistance(resistanceType: string)
        local maid = Maid.new()
        self.Maid.ResistanceMaid = maid

        for _, enemy: EnemyClass.Class in self.GameClass.Enemies do
            if enemy:IsClone() then
                continue
            end
            local cleanup = enemy:AddResistance(resistanceType, amount, "Modifier")
            local taskId = maid:GiveTask(cleanup)
            maid:GiveTask(enemy.Destroyed:Once(function()
                maid[taskId] = nil
            end))
        end

        maid:Add(self.GameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
            if enemy:IsClone() then
                return
            end
            local cleanup = enemy:AddResistance(resistanceType, amount, "Modifier")
            local taskId = maid:GiveTask(cleanup)
            maid:GiveTask(enemy.Destroyed:Once(function()
                maid[taskId] = nil
            end))
        end))
    end

    self.Maid:Add(task.spawn(function()
        if not self.GameClass:IsActive() then
            self.GameClass.GameStarted:Wait()
        end

        while self.GameClass:IsActive() do
            local resistanceType = self.Order[self.CurrentOrder]
            self.CurrentOrder = (self.CurrentOrder == #self.Order) and 1 or self.CurrentOrder + 1
            applyResistance(resistanceType)
            self:AnnounceChange(resistanceType)
            self.GameClass.TimeManager:Wait(30)
        end
    end))
end

function Resistance.Initialize(self: Class)
    local update = Information.Update

    if update >= 3 then
        ModernInitialize(self)
    else
        LegacyInitialize(self)
    end
end

return Resistance
