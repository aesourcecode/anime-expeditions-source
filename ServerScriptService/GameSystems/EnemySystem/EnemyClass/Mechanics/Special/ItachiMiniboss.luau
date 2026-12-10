local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local ItachiMiniboss = {}
ItachiMiniboss.__index = ItachiMiniboss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class
    },
    ItachiMiniboss
))

function ItachiMiniboss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,
        Maid = Maid.new()
    }, ItachiMiniboss)

    return self
end

--[[
converting all burn applications into a healing flame DOT on enemies
]]

function ItachiMiniboss.Initialize(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass

    self.Maid:GiveTask(owner.Damaged:Connect(function(damageInfo, takenDamageInfo)
        if damageInfo.DamageType ~= "Fire" then
            return
        end
        if takenDamageInfo.TakenDamage <= 0 then
            return
        end

        owner:AddHealth(takenDamageInfo.TakenDamage * 2)
    end))
end

function ItachiMiniboss.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return ItachiMiniboss
