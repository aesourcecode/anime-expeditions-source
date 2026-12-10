local DamageIndicatorBatcher = {}
DamageIndicatorBatcher.__index = DamageIndicatorBatcher

local MAX_EXACT_INTEGER = 9_007_199_254_740_991

function DamageIndicatorBatcher.new(send: (any, any, number) -> (), window: number?)
    return setmetatable({
        Window = window or 0.1,
        Send = send,
        BucketsByEnemy = {},
        Pending = {}
    }, DamageIndicatorBatcher)
end

function DamageIndicatorBatcher.Flush(self, bucket, now: number)
    local amount = bucket.Amount
    if amount == nil then
        return
    end

    bucket.Amount = nil
    bucket.NextSendAt = now + self.Window
    self.Pending[bucket] = nil
    self.Send(bucket.Enemy, bucket.Player, amount)
end

function DamageIndicatorBatcher.Queue(self, enemy, player, amount: number, now: number)
    local buckets = self.BucketsByEnemy[enemy]
    if not buckets then
        buckets = {}
        self.BucketsByEnemy[enemy] = buckets
    end

    local bucket = buckets[player]
    if not bucket then
        bucket = {
            Enemy = enemy,
            Player = player,
            Amount = nil,
            NextSendAt = 0
        }
        buckets[player] = bucket
    end

    if bucket.Amount ~= nil and bucket.Amount > MAX_EXACT_INTEGER - amount then
        self:Flush(bucket, now)
    end

    bucket.Amount = (bucket.Amount or 0) + amount
    if now >= bucket.NextSendAt then
        self:Flush(bucket, now)
    else
        self.Pending[bucket] = true
    end
end

function DamageIndicatorBatcher.Step(self, now: number)
    for bucket in self.Pending do
        if now >= bucket.NextSendAt then
            self:Flush(bucket, now)
        end
    end
end

function DamageIndicatorBatcher.FlushEnemy(self, enemy, now: number)
    local buckets = self.BucketsByEnemy[enemy]
    if not buckets then
        return
    end

    self.BucketsByEnemy[enemy] = nil
    for _, bucket in buckets do
        self:Flush(bucket, now)
        self.Pending[bucket] = nil
    end
end

function DamageIndicatorBatcher.FlushAll(self, now: number)
    for enemy in self.BucketsByEnemy do
        self:FlushEnemy(enemy, now)
    end
end

function DamageIndicatorBatcher.RemovePlayer(self, player)
    for enemy, buckets in self.BucketsByEnemy do
        local bucket = buckets[player]
        if bucket then
            self.Pending[bucket] = nil
            buckets[player] = nil
            if not next(buckets) then
                self.BucketsByEnemy[enemy] = nil
            end
        end
    end
end

return DamageIndicatorBatcher
