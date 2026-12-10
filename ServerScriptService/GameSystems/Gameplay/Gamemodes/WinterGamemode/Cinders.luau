local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.WinterRules)

-- In-match Cinders, never saved: one team pool on the game replica, or with Shared off, a
-- balance per player on their game player replica. Callers pass the acting player either
-- way.

const POOL = "Pool"

local Cinders = {}
Cinders.__index = Cinders

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: any,
        IsShared: boolean,
        Balances: { [Player | string]: number }
    },
    Cinders
))

function Cinders.new(gameClass): Class
    local self = setmetatable({
        GameClass = gameClass,
        IsShared = Rules.Cinders.Shared,
        Balances = {}
    }, Cinders)

    if self.IsShared then
        self:Set(POOL, Rules.Cinders.Starting)
    else
        for player in gameClass.GamePlayers do
            self:AddPlayer(player)
        end
    end

    return self
end

function Cinders.GetDrop(enemy): number
    local drops = Rules.Cinders.Drops
    return drops[enemy:GetTypeKey()] or drops.Default
end

function Cinders.GetKey(self: Class, player: Player): Player | string
    return if self.IsShared then POOL else player
end

function Cinders.AddPlayer(self: Class, player: Player)
    if self.IsShared or self.Balances[player] then
        return
    end
    self:Set(player, Rules.Cinders.Starting)
end

function Cinders.RemovePlayer(self: Class, player: Player)
    if self.IsShared then
        return
    end
    self.Balances[player] = nil
end

function Cinders.Get(self: Class, player: Player): number
    return self.Balances[self:GetKey(player)] or 0
end

function Cinders.Set(self: Class, key: Player | string, amount: number)
    self.Balances[key] = amount

    if key == POOL then
        self.GameClass.Replica:Set({ "Cinders" }, amount)
        return
    end
    local gamePlayer = self.GameClass:GetGamePlayer(key)
    if gamePlayer then
        gamePlayer.Replica:Set({ "Cinders" }, amount)
    end
end

function Cinders.Give(self: Class, player: Player, amount: number)
    local key = self:GetKey(player)
    if amount <= 0 or not self.Balances[key] then
        return
    end
    self:Set(key, self.Balances[key] + amount)
end

function Cinders.GiveAll(self: Class, amount: number)
    if amount <= 0 then
        return
    end
    for key, balance in self.Balances do
        self:Set(key, balance + amount)
    end
end

function Cinders.TrySpend(self: Class, player: Player, amount: number): boolean
    local key = self:GetKey(player)
    local balance = self.Balances[key]
    if not balance or amount < 0 or balance < amount then
        return false
    end
    self:Set(key, balance - amount)
    return true
end

return Cinders
