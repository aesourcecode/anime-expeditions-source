local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Maid = require("@packages/Maid")
local Rules = require(ReplicatedStorage.Shared.CthulhuRules)
local Roar = {}
Roar.__index = Roar

function Roar.new(owner, properties)
    return setmetatable({ Owner = owner, Properties = properties or {}, Maid = Maid.new() }, Roar)
end

function Roar.Initialize(self)
    local owner = self.Owner
    self.Maid:Add(task.spawn(function()
        while not self.Destroyed and next(owner) and owner.Alive do
            owner.TimeManager:Wait(Rules.Roar.Interval)
            if self.Destroyed or not next(owner) or not owner.Alive then
                break
            end
            self:Roar()
        end
    end))
end

function Roar.Roar(self)
    local owner = self.Owner
    if self.Destroyed or not next(owner) or not owner.Alive then
        return
    end
    local gameClass = owner.GameClass
    if gameClass and next(gameClass) and gameClass:IsActive() and gameClass.TriggerRoar then
        return gameClass:TriggerRoar(owner)
    end
end

function Roar.Destroy(self)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Maid:Destroy()
end

return Roar
