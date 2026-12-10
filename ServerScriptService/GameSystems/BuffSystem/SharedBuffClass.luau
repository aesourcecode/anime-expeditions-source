local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require("@packages/Signal")

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)

local SharedBuff = setmetatable({}, BuffClass)
SharedBuff.__index = SharedBuff

export type Parameters = BuffClass.Parameters & {
    SharedKey: string?
}

type SharedBuffClass =
    typeof(setmetatable(
        {} :: {
            SharedKey: string,
            Host: any,
            Target: any
        },
        SharedBuff
    ))
    & BuffClass.Class
export type Class = SharedBuffClass

local ACTIVE_BUFFS: { [string]: { [any]: Class } } = {}

SharedBuff.Released = Signal.new()

function SharedBuff.GetKey(params: Parameters): string
    return params.SharedKey or params.SourceText or params.Stat
end

function SharedBuff.GetActive(sharedKey: string, target): Class?
    local buffs = ACTIVE_BUFFS[sharedKey]
    return buffs and buffs[target]
end

function SharedBuff.new(params: Parameters): Class
    local self = setmetatable(BuffClass.new(params) :: any, SharedBuff)
    self.SharedKey = SharedBuff.GetKey(params)
    return self
end

function SharedBuff.IsWeakerThan(self: Class, value: number): boolean
    local isReverse = self:GetType() == "Add" and self:GetStat() == "SPA"
    return if isReverse then self:GetValue() > value else self:GetValue() < value
end

function SharedBuff.BindHost(self: Class, host)
    self.Host = host

    self.Maid.HostDestroying = host.Destroying:Connect(function()
        self:Release(true)
    end)
end

function SharedBuff.Activate(self: Class, host, target)
    local buffs = ACTIVE_BUFFS[self.SharedKey]
    if not buffs then
        buffs = {}
        ACTIVE_BUFFS[self.SharedKey] = buffs
    end
    buffs[target] = self
    self.Target = target

    self:BindHost(host)

    self.Maid:GiveTask(self.Destroying:Once(function()
        local activeBuffs = ACTIVE_BUFFS[self.SharedKey]
        if activeBuffs and activeBuffs[target] == self then
            activeBuffs[target] = nil
            if not next(activeBuffs) then
                ACTIVE_BUFFS[self.SharedKey] = nil
            end
        end
    end))

    self.Maid.TargetDestroying = target.Destroying:Connect(function()
        self:Release()
    end)
end

function SharedBuff.Release(self: Class, notify: boolean?)
    local host, target, sharedKey = self.Host, self.Target, self.SharedKey
    self:Destroy()

    if notify then
        task.defer(SharedBuff.Released.Fire, SharedBuff.Released, host, target, sharedKey)
    end
end

return SharedBuff
