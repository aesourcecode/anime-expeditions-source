local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Cid's passives, equipment passive and ability (not a passive itself)
local CidKit = {}

CidKit.Passives = {
    ArchetypeNuclear = "CidPassive1",
    PhantomNuclear = "CidPassive2",
    RisingNuclear = "CidPassive3"
}
CidKit.TotalAreaNuclear = "CidAbility1"

-- Applied by $CidPassive3, refreshed by the placement that applied it, and consumed by
-- $CidAbility1
CidKit.Radiation = "Radiation"

-- $CidPassive2's cooldown is shared by all of a player's Cid placements
CidKit.PhantomNuclearCooldownName = "CidPhantomNuclear"
-- Fired with the owner whenever a placement starts that cooldown, so every placement can
-- show it
CidKit.PhantomNuclearCooldownStarted = Signal.new() :: Signal.Signal<Player, CooldownClass.Class>

-- Shared by the base and equipment Archetype Nuclear, so the two never stack
CidKit.StackIds = {
    BasicDamage = "CidArchetypeNuclear_BasicDamage",
    EliteCritChance = "CidArchetypeNuclear_EliteCritChance",
    BossRange = "CidArchetypeNuclear_BossRange",
    BossCritDamage = "CidArchetypeNuclear_BossCritDamage"
}

-- // Archetype Nuclear
export type ArchetypeNuclearValues = {
    Duration: number,
    BasicDamage: number,
    EliteCritChance: number,
    BossRange: number,
    BossCritDamage: number
}

-- A Boss counts as a Basic and an Elite enemy too, so it triggers every buff. Cid treats
-- a Miniboss as an Elite (only within this kit)
local ARCHETYPE_BUFFS_BY_TYPE = {
    Basic = { "BasicDamage" },
    Elite = { "EliteCritChance" },
    Miniboss = { "EliteCritChance" },
    Boss = { "BasicDamage", "EliteCritChance", "BossRange", "BossCritDamage" }
}

local ARCHETYPE_BUFF_STATS = {
    BasicDamage = { Stat = "Damage", Type = "Multiply" },
    EliteCritChance = { Stat = "CritChance", Type = "Add" },
    BossRange = { Stat = "Range", Type = "Multiply" },
    BossCritDamage = { Stat = "CritDamage", Type = "Add" }
}

function CidKit.ApplyArchetypeNuclear(
    unit: UnitClass.Class,
    maid: Maid.Class,
    sourceText: string,
    values: ArchetypeNuclearValues
)
    local buffs = {}
    -- [key] = when it was last triggered. One attack hits all its enemies in the same
    -- frame, and a buff triggered this frame already lasts its full duration, so it's
    -- triggered once per attack
    local triggeredAt = {}

    -- Re-triggering an active buff restarts its timer instead of adding another one
    local function triggerBuff(key: string)
        local now = unit.TimeManager.Time
        if triggeredAt[key] == now then
            return
        end
        triggeredAt[key] = now

        local buff = buffs[key]
        if buff and next(buff) then
            local elapsed = buff.TimeManager.Time - buff:GetData().StartTime
            buff:SetDuration(elapsed + values.Duration)
            return
        end

        local buffStat = ARCHETYPE_BUFF_STATS[key]
        buffs[key] = unit:ApplyBuff(unit, {
            Stat = buffStat.Stat,
            Type = buffStat.Type,
            Value = values[key],
            Duration = values.Duration,
            StackId = CidKit.StackIds[key],
            SourceText = sourceText
        })
    end

    local function triggerForEnemy(enemy: UnitClass.Enemy)
        local keys = ARCHETYPE_BUFFS_BY_TYPE[enemy:GetTypeKey()]
        if not keys then
            return
        end

        for _, key in keys do
            triggerBuff(key)
        end
    end

    -- Armed by the target's type when the attack starts, so that attack already gets the
    -- buffs (its damage and crit are read right after)
    maid:Add(unit:BeforeAttackDamage(function(attackParams, targetId)
        local attackType = attackParams.AttackType
        if attackType ~= nil and attackType ~= "Default" then
            return
        end

        local enemy = unit:GetEnemyFromId(targetId)
        if enemy and next(enemy) then
            triggerForEnemy(enemy)
        end
    end))

    -- Other enemies the attack hits (e.g. an Elite in an AOE aimed at a Basic) still
    -- trigger theirs, for the next attack
    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        triggerForEnemy(damageInfo.Enemy)
    end))

    maid:Add(function()
        for _, buff in buffs do
            if buff and next(buff) then
                buff:Destroy()
            end
        end
        table.clear(buffs)
        table.clear(triggeredAt)
    end)
end

-- // Radiation Boost, ResetBoosts and Refresh change it in place (see
-- StatusEffectClass/Radiation)
function CidKit.FindRadiation(enemy: UnitClass.Enemy): {}?
    local radiation = enemy:GetStatusEffectByName(CidKit.Radiation)
    if radiation and next(radiation) then
        return radiation
    end
    return nil
end

-- The base effect is one stack and each boost is one more, for $CidPassive3's counter and
-- $CidAbility1's damage
function CidKit.GetRadiationStacks(radiation: any): number
    return 1 + radiation:GetStacks()
end

-- // Radiation stacks Every Radiation stack on the map, which $CidAbility1 consumes.
-- Stacks have no change signal (boosts, resets, deaths and expiry all move them), so
-- they're recounted every 0.25s: once per game for all the Cids watching, not once per
-- placement
local STACK_RECOUNT_INTERVAL = 0.25

type StackCount = {
    Stacks: number,
    Watchers: { [(stacks: number) -> ()]: true },
    Connection: RBXScriptConnection?
}

-- [gameClass] = its stack count, while any Cid watches it
local stackCounts: { [any]: StackCount } = {}

local function countStacks(gameClass): number
    local stacks = 0
    for _, enemy in gameClass.Enemies do
        if not PassiveUtils:IsValidEnemy(enemy) then
            continue
        end

        local radiation: any = CidKit.FindRadiation(enemy)
        if radiation then
            stacks += CidKit.GetRadiationStacks(radiation)
        end
    end
    return stacks
end

-- Calls `onChanged` with the map's stack count now and whenever it changes, until the
-- returned function is called
function CidKit.WatchRadiationStacks(gameClass, onChanged: (stacks: number) -> ()): () -> ()
    local stackCount = stackCounts[gameClass]
    if not stackCount then
        local newCount: StackCount = { Stacks = 0, Watchers = {} }
        local timeManager = gameClass.TimeManager
        local lastTime = timeManager.Time

        newCount.Connection = RunService.Heartbeat:Connect(function()
            if timeManager.Time - lastTime < STACK_RECOUNT_INTERVAL then
                return
            end
            lastTime = timeManager.Time

            local stacks = countStacks(gameClass)
            if stacks == newCount.Stacks then
                return
            end
            newCount.Stacks = stacks

            for watcher in newCount.Watchers do
                watcher(stacks)
            end
        end)

        stackCounts[gameClass] = newCount
        stackCount = newCount
    end

    stackCount.Watchers[onChanged] = true
    onChanged(stackCount.Stacks)

    return function()
        stackCount.Watchers[onChanged] = nil
        if next(stackCount.Watchers) then
            return
        end

        if stackCount.Connection then
            stackCount.Connection:Disconnect()
        end
        if stackCounts[gameClass] == stackCount then
            stackCounts[gameClass] = nil
        end
    end
end

return CidKit
