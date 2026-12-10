local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local DoflamingoMiniboss = {}
DoflamingoMiniboss.__index = DoflamingoMiniboss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class
    },
    DoflamingoMiniboss
))

function DoflamingoMiniboss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,

        LinkedEnemies = {},

        Maid = Maid.new()
    }, DoflamingoMiniboss)

    return self
end

--[[
empowers enemies with string (no clue what tf this means but whatever bro)
]]

function DoflamingoMiniboss.Initialize(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass
    local properties = self.Properties

    local interval = properties.EmpowerInterval or 8
    local radius = properties.EmpowerRadius or 25
    local shieldAmount = properties.EmpowerShieldAmount or 1

    self.Maid:Add(task.spawn(function()
        while owner and next(owner) and owner.Alive do
            owner.TimeManager:wait(interval)
            if not owner or not next(owner) or not owner.Alive then
                continue
            end
            self:EmpowerNearbyEnemies(radius, shieldAmount)
        end
    end))

    self.Maid:Add(function()
        for enemy in self.LinkedEnemies do
            if enemy and next(enemy) and enemy.Alive then
                enemy:SetAttribute("DoffyEmpowerLink", nil)
            end
        end
        table.clear(self.LinkedEnemies)
    end)
end

function DoflamingoMiniboss.EmpowerNearbyEnemies(self: Class, radius: number, shieldAmount: number)
    local owner = self.Owner

    local nearbyEnemies = owner:GetEnemiesInRange(radius)
    for _, enemy in nearbyEnemies do
        if enemy == owner then
            continue
        end
        if not enemy or not next(enemy) or not enemy.Alive then
            continue
        end

        enemy:AddShield(shieldAmount)

        if self.LinkedEnemies[enemy] then
            continue
        end

        enemy:SetAttribute("DoffyEmpowerLink", owner:GetId())
        self.LinkedEnemies[enemy] = true

        self.Maid:Add(enemy.Destroyed:Once(function()
            self.LinkedEnemies[enemy] = nil
        end))
    end
end

function DoflamingoMiniboss.Destroy(self: Class)
    for enemy in self.LinkedEnemies do
        if enemy and next(enemy) and enemy.Alive then
            enemy:SetAttribute("DoflamingoEmpowered", nil)
        end
    end
    table.clear(self.LinkedEnemies)

    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return DoflamingoMiniboss
