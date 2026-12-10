local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
On activation:
- Stops Time for all enemies on the map
- This unit flies into the air and constantly throw knives in all directions

While this ability is active:
- This unit stops attacking, and The Universe will attack in its stead
- All units besides this unit will attack {1}% slower
- All enemy mechanics are overwritten by this unit and cease to exist

Duration: {2}s

Done here: the time stop on enemies, the slow on units and the enemy mechanics (their
modifiers are suppressed, see Enemy.SuppressModifiers). The knives and The Universe
aren't.

"{1}% slower" slows the units' own clocks (Unit.AddTimeScale), not their SPA: 30 runs
everything on them (attack interval, windups, local cooldowns, timers) at 70% speed, 100
stops them. Every unit is slowed, clones and sub-units too, except this unit and any other
DioOH. "On the map" is this player's map only: the Testing Zone shares one game between
players, whose units and enemies are told apart by GameID / MapID.
]]

local Ability = {}

local TIME_STOP = "TimeStop"

type MapEntity = UnitClass.Class | UnitClass.Enemy

-- Only this unit's map (see above)
local function isOwnMap(unit: UnitClass.Class, other: MapEntity): boolean
    local gameId = unit:GetGameID()
    local mapId = unit:GetMapID()
    if gameId and other:GetGameID() ~= gameId then
        return false
    end
    if mapId and other:GetMapID() ~= mapId then
        return false
    end
    return true
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local slowPercent = parameters[1] or 50
    local duration = parameters[2] or 10
    local timeScale = math.clamp(1 - slowPercent / 100, 0, 1)

    local abilityName = script.Name
    local unitName = unit:GetUnitName()
    -- The time stop is on the map rather than on this unit, so it runs on match time
    local timeManager = unit.MatchTimeManager

    local timeStopMaid = Maid.new()
    local endTime = timeManager.Time + duration

    -- Scheduled before anything that could error, so the time stop always ends
    timeManager:Delay(duration, function()
        timeStopMaid:DoCleaning()
    end)

    local function canStop(enemy: UnitClass.Enemy): boolean
        return PassiveUtils:IsValidEnemy(enemy) and enemy.Alive and isOwnMap(unit, enemy)
    end

    local function suppressEnemy(enemy: UnitClass.Enemy)
        timeStopMaid:Add(enemy:SuppressModifiers())
    end

    local function stopEnemy(enemy: UnitClass.Enemy)
        local remaining = endTime - timeManager.Time
        if remaining <= 0 then
            return
        end

        local timeStopEffect = unit:ApplyStatusEffect(enemy, TIME_STOP, {
            Duration = remaining,
            Cooldown = 0,
            IgnoreCooldown = true,
            -- Mustn't be refused by an enemy's crowd control cap, nor use it up
            IgnoreApplyCount = true,
            CountTowardCap = false
        })
        if not timeStopEffect then
            return
        end

        timeStopMaid:Add(function()
            if next(timeStopEffect) then
                timeStopEffect:Destroy()
            end
        end)
    end

    local function isDioOH(otherUnit: UnitClass.Class): boolean
        return otherUnit == unit or otherUnit:GetUnitName() == unitName or otherUnit:HasAbility(abilityName)
    end

    -- Units stay slowed until the ability ends, including those placed or made during it
    local function slowUnit(otherUnit: UnitClass.Class)
        if not next(otherUnit) or otherUnit.IsDestroying then
            return
        end
        if isDioOH(otherUnit) or not isOwnMap(unit, otherUnit) then
            return
        end

        timeStopMaid:Add(otherUnit:AddTimeScale(timeScale))
    end

    local enemies = {}
    for _, enemy in EnemyClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
        if canStop(enemy) then
            table.insert(enemies, enemy)
        end
    end

    -- Before a recast lets go of the last cast's hold, so modifiers don't come back in
    -- between
    for _, enemy in enemies do
        suppressEnemy(enemy)
    end

    -- On the unit, not abilityMaid: disabling abilities mid-stop mustn't let everything
    -- go early. Selling this unit ends it
    unit.Maid.DioOHTimeStop = timeStopMaid

    -- After their modifiers are off, so none (Immunity, StatusCleanse) can refuse or
    -- strip it
    for _, enemy in enemies do
        stopEnemy(enemy)
    end

    -- Enemies that spawn during it
    timeStopMaid:Add(gameClass.EnemyAdded:Connect(function(enemy: UnitClass.Enemy)
        if not canStop(enemy) then
            return
        end
        suppressEnemy(enemy)
        stopEnemy(enemy)
    end))

    for _, otherUnit in UnitClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
        slowUnit(otherUnit)
    end
    timeStopMaid:Add(UnitClass.Created:Connect(slowUnit))
end

return Ability
