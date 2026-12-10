local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local KenpachiMiniboss = {}
KenpachiMiniboss.__index = KenpachiMiniboss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class
    },
    KenpachiMiniboss
))

function KenpachiMiniboss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,
        Maid = Maid.new()
    }, KenpachiMiniboss)

    return self
end

--[[
occasionally performing his final attack and stunning all units on the map
]]

function KenpachiMiniboss.Initialize(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass

    self.Maid:GiveTask(task.spawn(function()
        while owner and next(owner) and owner.Alive do
            owner.TimeManager:wait(math.random(10, 20))

            if not owner or not next(owner) or not owner.Alive then
                break
            end

            owner:PlayAnimation("KenpMinibossAttack")
            owner.TimeManager:wait(2)

            if not owner or not next(owner) or not owner.Alive then
                break
            end

            for _, unit in gameClass:GetGamePlayerUnits() do
                if not unit or not next(unit) then
                    continue
                end
                unit:Stun({
                    Duration = 3,
                    Source = owner:GetId()
                })
            end
        end
    end))
end

function KenpachiMiniboss.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return KenpachiMiniboss
