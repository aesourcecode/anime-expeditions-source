--[[

FavoredUnits

Every so often a few of the player's units get favored: bigger and buffed for a while. The
rest of the branch hooks in here:
- FavoredStoredEnemies: kills by favored units are stored and respawn when it ends, with a
  chance at rewards
- FavoredElites: every ConvertRate stored enemies respawn as one elite with their health
  added up, elites use the better reward table
- FavoredAura: units near a favored unit get part of its buffs
- FavoredPriority: units the player picked (saved FavoredPriority option) get favored
  first

Numbers are in the Rift tree's Tuning.Favored.

--]]

const Maid = require("@packages/Maid")
const RiftEnemies = require("./RiftEnemies")
const RiftMath = require("./RiftMath")
const UnitBuffs = require("../UnitBuffs")
const t = require("@packages/t")

type Stored = { Type: string, Health: number }

const REWARD_CHECK = t.array(t.strictInterface({
    Asset = t.string,
    Amount = t.optional(t.numberMin(0)),
    Chance = t.optional(t.numberConstrained(0, 100))
}))

const TUNING_CHECK = t.interface({
    FirstDelay = t.numberMin(0),
    Interval = t.numberMin(1),
    Duration = t.numberMin(0),
    Count = t.integer,
    Scale = t.numberMin(0),
    Buffs = t.map(t.string, t.number),
    AuraRange = t.numberMin(0),
    AuraFraction = t.numberMin(0),
    MaxStored = t.integer,
    StoreTypes = t.array(t.string),
    RespawnSpacing = t.numberMin(0),
    StoredRewards = REWARD_CHECK,
    EliteRewards = REWARD_CHECK
})

-- Stats that buff by a fraction, everything else adds the percent (see StatBuffs)
const MULTIPLY_STATS = table.freeze({ Damage = true, SPA = true, Range = true, Cost = true })

const ROUND_KEY = "FavoredRound"
const LOOP_KEY = "FavoredLoop"

const random = Random.new()

const FavoredUnits = {}

FavoredUnits.TUNING_CHECK = TUNING_CHECK

const function buffParams(stat: string, percent: number, stackId: string)
    const multiply = MULTIPLY_STATS[stat] == true
    return {
        Stat = stat,
        Type = if multiply then "Multiply" else "Add",
        Value = if multiply then percent / 100 else percent,
        StackId = stackId,
        SourceText = "Favored"
    }
end

const function getCandidates(self: any): { any }
    const candidates = {}
    const gamePlayer = self.Game.GamePlayers[self.Player]
    if not gamePlayer then
        return candidates
    end
    for _, unit in gamePlayer.GameUnits do
        if UnitBuffs.isAlive(unit) and not unit:IsFarm() then
            table.insert(candidates, unit)
        end
    end
    return candidates
end

const function getPriority(self: any): ((any) -> boolean)?
    if not self:HasNode("FavoredPriority") then
        return nil
    end
    const ids = self:GetOption("FavoredPriority")
    if type(ids) ~= "table" or #ids == 0 then
        return nil
    end
    const wanted = {}
    for _, id in ids do
        wanted[id] = true
    end
    return function(unit: any): boolean
        return wanted[unit:GetUnitID()] == true
    end
end

const function buffAura(self: any, tuning: any, favored: any, round: Maid.Class, favoredSet: { [any]: boolean })
    const range = tuning.AuraRange
    const function tryBuff(unit: any)
        if favoredSet[unit] or not UnitBuffs.isAlive(unit) or not UnitBuffs.isAlive(favored) then
            return
        end
        if not favored:IsUnitInRange(unit, range) then
            return
        end
        for stat, percent in tuning.Buffs do
            UnitBuffs.give(unit, buffParams(stat, percent * tuning.AuraFraction, `FavoredAura{stat}`), round)
        end
    end

    for _, unit in favored:GetUnitsInRange(range) do
        tryBuff(unit)
    end
    round:GiveTask(self.Game.UnitAdded:Connect(tryBuff))
end

const function favor(
    self: any,
    tuning: any,
    unit: any,
    round: Maid.Class,
    stored: { Stored },
    favoredSet: { [any]: boolean }
)
    unit:ScaleTo(unit:GetScale() * tuning.Scale)
    unit:SetAttribute("Favored", true)
    round:GiveTask(function()
        if UnitBuffs.isAlive(unit) then
            unit:ScaleTo(unit:GetScale() / tuning.Scale)
            unit:SetAttribute("Favored", nil)
        end
    end)

    for stat, percent in tuning.Buffs do
        UnitBuffs.give(unit, buffParams(stat, percent, `Favored{stat}`), round)
    end

    if self:HasNode("FavoredStoredEnemies") then
        round:GiveTask(unit.Killed:Connect(function(enemy: any)
            if #stored >= tuning.MaxStored or RiftEnemies.isFromTree(enemy) then
                return
            end
            const enemyType = enemy:GetType()
            if type(enemyType) ~= "string" or enemy:IsBoss() or enemy:GetHostEnemyID() then
                return
            end
            if not table.find(tuning.StoreTypes, RiftEnemies.getKind(enemyType)) then
                return
            end
            table.insert(stored, { Type = enemyType, Health = enemy:GetMaxHealth() })
        end))
    end

    if self:HasNode("FavoredAura") then
        buffAura(self, tuning, unit, round, favoredSet)
    end
end

const function spawnStored(self: any, tuning: any, enemyType: string, health: number, isElite: boolean)
    const enemy = RiftEnemies.spawn(self.Game, {
        Type = enemyType,
        Health = math.max(1, health),
        DisabledBaseDamage = true
    })
    if not enemy then
        return
    end
    const rewards = if isElite then tuning.EliteRewards else tuning.StoredRewards
    enemy.Died:Once(function()
        self:GiveRewards(RiftMath.rollRewards(rewards, 1, random))
    end)
end

-- Elites are made from the last stored enemies, their health added up
const function respawnStored(self: any, tuning: any, stored: { Stored })
    if #stored == 0 then
        return
    end
    const rate = if self:HasNode("FavoredElites") then self:GetValues("FavoredElites").ConvertRate else nil
    local normals, elites = RiftMath.splitElites(#stored, rate)
    const eliteType = if elites > 0 then RiftEnemies.findType(self.Game, "Elite") else nil
    if not eliteType then
        normals, elites = #stored, 0
    end

    const timeManager = self.Game.TimeManager
    for index = 1, normals do
        if self:IsDestroyed() or not self.Game:IsActive() then
            return
        end
        spawnStored(self, tuning, stored[index].Type, stored[index].Health, false)
        timeManager:Wait(tuning.RespawnSpacing)
    end
    for elite = 1, elites do
        if self:IsDestroyed() or not self.Game:IsActive() then
            return
        end
        local health = 0
        const first = normals + (elite - 1) * rate + 1
        for index = first, first + rate - 1 do
            health += stored[index].Health
        end
        spawnStored(self, tuning, eliteType :: string, health, true)
        timeManager:Wait(tuning.RespawnSpacing)
    end
end

const function runRound(self: any, tuning: any)
    if not self.Game:IsActive() then
        return
    end
    const picked = RiftMath.pickFavored(getCandidates(self), tuning.Count, random, getPriority(self))
    if #picked == 0 then
        return
    end

    const round = Maid.new()
    self.Maid[ROUND_KEY] = round
    const stored: { Stored } = {}
    const favoredSet = {}
    for _, unit in picked do
        favoredSet[unit] = true
    end
    for _, unit in picked do
        favor(self, tuning, unit, round, stored, favoredSet)
    end

    self.Game.TimeManager:Wait(tuning.Duration)
    if self:IsDestroyed() then
        return
    end
    self.Maid[ROUND_KEY] = nil
    respawnStored(self, tuning, stored)
end

-- NodeEffect for FavoredUnits
function FavoredUnits.start(self: any)
    const tuning = self:GetTuning("Favored")
    assert(TUNING_CHECK(tuning))

    const timeManager = self.Game.TimeManager
    self.Maid[LOOP_KEY] = task.spawn(function()
        timeManager:Wait(tuning.FirstDelay)
        while not self:IsDestroyed() do
            const startTime = timeManager.Time
            const ok, problem = pcall(runRound, self, tuning)
            if not ok then
                warn(`[SkillTree] Favored units failed for {self.Player}: {problem}`)
                self.Maid[ROUND_KEY] = nil
            end
            -- a destroyed TimeManager stops waiting, so don't spin on it
            if self:IsDestroyed() or next(timeManager) == nil then
                break
            end
            timeManager:Wait(math.max(1, tuning.Interval - (timeManager.Time - startTime)))
        end
    end)
end

return table.freeze(FavoredUnits)
