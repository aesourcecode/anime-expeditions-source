--[[

TreasureGoblins

Each wave the player has a chance at a treasure goblin, a tanky fast enemy that doesn't
hurt the base and drops loot for its owner. There's no goblin model yet so it's one of the
map's own enemies (Tuning.Goblin.EnemyType) renamed and resized.
- GoblinDecay: drops shrink the longer it lives
- GoblinSpawnChance: adds to the spawn chance
- GoblinExtraDrop: chance at an extra Item, set in the node's values
- GoblinBossConvert: chance per goblin kill to turn the final boss into a big goblin with
  BossRewardMultiplier times the loot

Each player's goblins are their own, someone else killing yours still pays you.

--]]

const RiftEnemies = require("./RiftEnemies")
const RiftMath = require("./RiftMath")
const t = require("@packages/t")

const TUNING_CHECK = t.interface({
    EnemyType = t.string,
    ModelName = t.optional(t.string),
    Name = t.string,
    HealthMultiplier = t.numberMin(0),
    SpeedMultiplier = t.numberMin(0),
    Scale = t.numberMin(0),
    SpawnDelay = t.numberMin(0),
    Rewards = t.array(t.strictInterface({
        Asset = t.string,
        Amount = t.optional(t.numberMin(0)),
        Chance = t.optional(t.numberConstrained(0, 100))
    })),
    BossScale = t.numberMin(0),
    BossRewardMultiplier = t.numberMin(0)
})

const random = Random.new()

const TreasureGoblins = {}

TreasureGoblins.TUNING_CHECK = TUNING_CHECK

const function giveLoot(self: any, tuning: any, multiplier: number)
    const rewards = RiftMath.rollRewards(tuning.Rewards, multiplier, random)
    if self:HasNode("GoblinExtraDrop") then
        const extra = self:GetValues("GoblinExtraDrop")
        if random:NextNumber() * 100 < extra.Chance then
            table.insert(rewards, { Asset = extra.Item, Amount = extra.Amount })
        end
    end
    self:GiveRewards(rewards)
end

const function onGoblinKilled(self: any, tuning: any, aliveTime: number)
    local multiplier = 1
    if self:HasNode("GoblinDecay") then
        const decay = self:GetValues("GoblinDecay")
        multiplier = RiftMath.goblinDropMultiplier(aliveTime, decay.DropLossPercent, decay.LossInterval)
    end
    giveLoot(self, tuning, multiplier)

    if self:HasNode("GoblinBossConvert") and not self.GoblinBossPending then
        if random:NextNumber() * 100 < self:GetValues("GoblinBossConvert").Chance then
            self.GoblinBossPending = true
            self.GamePlayer:SendGameWarning({
                Text = "Goblin King!",
                SubText = "The final boss will drop treasure",
                Duration = 4
            })
        end
    end
end

const function spawnGoblin(self: any, tuning: any, wave: number)
    const gameClass = self.Game
    const enemyType = RiftEnemies.findType(gameClass, tuning.EnemyType)
    if not enemyType then
        return
    end

    const goblin = RiftEnemies.spawn(gameClass, {
        Type = enemyType,
        Health = math.max(1, RiftEnemies.getWaveHealth(gameClass, enemyType, wave) * tuning.HealthMultiplier),
        Name = tuning.Name,
        ModelName = tuning.ModelName,
        Speed = RiftEnemies.getDefaultSpeed(enemyType) * tuning.SpeedMultiplier,
        Scale = tuning.Scale,
        DisabledBaseDamage = true
    })
    if not goblin then
        return
    end

    const timeManager = gameClass.TimeManager
    const spawnTime = timeManager.Time
    goblin.Died:Once(function()
        if not self:IsDestroyed() then
            onGoblinKilled(self, tuning, timeManager.Time - spawnTime)
        end
    end)
    self.GamePlayer:SendGameWarning({
        Text = "Treasure Goblin!",
        SubText = "Kill it before it gets away",
        Duration = 4
    })
end

-- The final boss turns into a goblin for this player if a goblin kill rolled it
const function watchFinalBoss(self: any, tuning: any)
    self.Maid:GiveTask(self.Game.EnemyAdded:Connect(function(enemy: any)
        if not self.GoblinBossPending or not enemy:IsBoss() or enemy.Wave ~= self.Game:GetMaxWave() then
            return
        end
        self.GoblinBossPending = false
        RiftEnemies.grow(enemy, tuning.BossScale)
        enemy.Died:Once(function()
            if not self:IsDestroyed() then
                giveLoot(self, tuning, tuning.BossRewardMultiplier)
            end
        end)
    end))
    self.Maid:GiveTask(self.Game.GameRestarted:Connect(function()
        self.GoblinBossPending = false
    end))
end

-- NodeEffect for TreasureGoblin
function TreasureGoblins.start(self: any)
    const tuning = self:GetTuning("Goblin")
    assert(TUNING_CHECK(tuning))

    const gameClass = self.Game
    self.Maid:GiveTask(gameClass.WaveStarted:Connect(function(wave: number)
        local chance = self:GetValues("TreasureGoblin").SpawnChance
        if self:HasNode("GoblinSpawnChance") then
            chance = RiftMath.goblinSpawnChance(chance, self:GetValues("GoblinSpawnChance").Percent)
        end
        if random:NextNumber() * 100 >= chance then
            return
        end
        self.Maid:GiveTask(gameClass.TimeManager:Delay(tuning.SpawnDelay, function()
            if self:IsDestroyed() then
                return
            end
            const ok, problem = pcall(spawnGoblin, self, tuning, wave)
            if not ok then
                warn(`[SkillTree] Treasure goblin failed to spawn for {self.Player}: {problem}`)
            end
        end))
    end))

    if self:HasNode("GoblinBossConvert") then
        watchFinalBoss(self, tuning)
    end
end

return table.freeze(TreasureGoblins)
