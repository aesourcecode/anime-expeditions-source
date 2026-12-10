local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyTargetBounds = require(ReplicatedStorage.Shared.EnemyTargetBounds)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

local PassiveUtils = {}

-- How long ConnectAttack remembers which enemies an attack has hit
local ATTACK_MEMORY = 5

-- // Types
export type EnemyArraySortType = "Distance" | "Progress"?

export type summonInfo = {
    Name: string?,
    Health: number?,
    Damage: number?,

    ModelName: string?,

    IgnoreHitDamage: boolean?,
    HitDetectionDisabled: boolean?,

    Speed: number?,

    ForcedCFrame: CFrame?,

    WaypointIndex: number?,
    PathProgress: number?,
    PathIndex: number?
} & UnitClass.EnemyInfo

-- An object on the path that acts on enemies inside its zone (e.g. $GutsSpill). See
-- AddPathTrap
export type PathTrap = {
    Owner: UnitClass.Class, -- the unit that placed it
    Source: UnitClass.Class, -- the unit its effects go out under; another unit can take it over
    Zone: ZoneClass.Class,
    StatusEffect: string?, -- the effect it applies, e.g. "Bleed"
    DamageMultiplier: number,
    DespawnTime: number?,
    Permanent: boolean?,
    Enhanced: boolean? -- set by the unit that enhanced it, so it's only enhanced once
}

-- // Main utility functions
local function verifyValue(value: any, message: string): boolean
    if not value then
        warn(message, debug.traceback())
        return false
    end
    return true
end

local runCallback = function<Args...>(callback: (Args...) -> ...unknown, ...: Args...): unknown
    local success, result = pcall(callback, ...)
    verifyValue(success, result)
    return success and result
end :: (<Result, Args..., Results...>((Args...) -> (Result, Results...), Args...) -> Result | false) & (<Args...>((Args...) -> (), Args...) -> nil | false)

-- // Stuff
function PassiveUtils:SafeCall(callback): any
    local success, result = pcall(function()
        return callback()
    end)
    if not success then
        warn(result)
    end
    return success and result
end

-- Make sure to pass "ConstantSize = true" when using flat "Size" :ricky:
function PassiveUtils:CreateZone(unit: UnitClass.Class, params: ZoneClass.Params): ZoneClass.Class
    local zoneParams = TableUtils.Merge({
        Owner = unit,
        CFrame = unit:GetCFrame(),
        Size = unit:GetStat("Range")
    }, params or {})

    -- Create zone
    local newZone = ZoneClass.New(zoneParams)
    newZone:ConnectTargets(unit.GameClass)
    unit.Maid:Add(newZone)

    -- Listen to cframe changes
    local updateCFrame = unit.CFrameChanged:Connect(function(newCFrame)
        newZone:SetProperty("CFrame", newCFrame)
    end)
    newZone.Maid:Add(updateCFrame)

    -- Listen to range changes
    if not params.ConstantSize then
        local oldRange = unit:GetStat("Range")
        local updateSize = unit.StatsChanged:Connect(function(newStats, oldStats)
            local newRange = unit:GetStat("Range")
            if oldRange ~= newRange then
                newZone:SetProperty("Size", newRange)
                oldRange = newRange
            end
        end)
        newZone.Maid:Add(updateSize)
    end

    return newZone
end

function PassiveUtils:IsValidEnemy(enemy: UnitClass.Enemy): boolean
    if not enemy or not next(enemy) or not enemy.Alive then
        return false
    end
    return true
end

function PassiveUtils:IsValidUnit(unit: UnitClass.Class?): boolean
    if not unit or not next(unit) then
        return false
    end
    return true
end

function PassiveUtils:CanDestroy(object: { Destroy: () -> nil }): boolean
    if object and next(object) and object.Destroy then
        return true
    end
    return false
end

function PassiveUtils:IncrementForObject(
    object: { Maid: Maid.Class },
    tbl: {},
    amount: number?,
    min: number,
    max: number?
)
    if not tbl[object] then
        tbl[object] = 0
        object.Maid:Add(function()
            tbl[object] = nil
        end)
    end

    local newValue = tbl[object] + (amount or 1)
    tbl[object] = math.clamp(newValue, min or -math.huge, max or math.huge)
end

function PassiveUtils:SetForObject(object: { Maid: Maid.Class }, tbl: {}, value: any)
    if not tbl[object] then
        object.Maid:Add(function()
            tbl[object] = nil
        end)
    end
    tbl[object] = value
end

function PassiveUtils:GetSafeValueForObject(object: { Maid: Maid.Class }, tbl: {}): number
    return tbl[object] or 0
end

function PassiveUtils:GetValueForObject(object: { Maid: Maid.Class }, tbl: {}): any?
    return tbl[object]
end

function PassiveUtils:FindRelevantPathIndex(unit: UnitClass.Class, origin: CFrame?, range: number?): number?
    local origin = origin or unit:GetCFrame()
    local range = range or unit:GetStat("Range")
    local pathIndex = nil

    -- Get all enemies
    local enemiesInRange = PassiveUtils:GetEnemiesInRange(unit, {
        Range = range,
        SortType = "Progress"
    })

    -- Find closest enemy on path that is in range
    for _, enemy: UnitClass.Enemy in enemiesInRange do
        local enemyPathIndex = enemy:GetPathIndex()
        if enemyPathIndex and self:IsPathInRange(unit, enemyPathIndex, origin, range) then
            pathIndex = enemyPathIndex
            break
        end
    end

    -- Fallback
    if not pathIndex then
        pathIndex = self:FindClosestPathIndex(unit, origin, range)
    end

    return pathIndex
end

function PassiveUtils:IsWaypointsInRange(unit: UnitClass.Class, waypoints: {}, origin: CFrame?, range: number?): boolean
    local originCF = origin or unit:GetCFrame()
    local originPos = originCF.Position
    local rangeVal = range or unit:GetStat("Range")

    for i = 2, #waypoints do
        local p0 = waypoints[i - 1]
        local p1 = waypoints[i]

        local segment = p1 - p0
        local lengthSq = segment:Dot(segment)

        if lengthSq > 0 then
            local t = (originPos - p0):Dot(segment) / lengthSq
            t = math.clamp(t, 0, 1)

            local closest = p0 + segment * t

            if (closest - originPos).Magnitude <= rangeVal then
                return true
            end
        end
    end

    return false
end

function PassiveUtils:IsPathInRange(unit: UnitClass.Class, pathIndex: number, origin: CFrame?, range: number?): boolean
    local origin = origin or unit:GetCFrame()
    local range = range or unit:GetStat("Range")
    local waypoints = unit.MapClass:GetPath(pathIndex)

    return self:IsWaypointsInRange(unit, waypoints, origin, range)
end

function PassiveUtils:FindPathsInRange(
    unit: UnitClass.Class,
    origin: CFrame?,
    range: number,
    isSummon: boolean?
): { [number]: { [number]: Vector3 } }
    local origin = origin or unit:GetCFrame()
    local range = range or unit:GetStat("Range")

    local paths = isSummon and unit.MapClass:GetSummonPaths() or unit.MapClass:GetPaths() or {}
    local pathsInRange = {}

    for pathIndex, waypoints in paths do
        if self:IsWaypointsInRange(unit, waypoints, origin, range) then
            pathsInRange[pathIndex] = waypoints
        end
    end

    return pathsInRange
end

function PassiveUtils:FindClosestPathIndex(
    unit: UnitClass.Class,
    origin: CFrame?,
    range: number?,
    isSummon: boolean?
): number?
    local origin = origin or unit:GetCFrame()
    local range = range or unit:GetStat("Range")
    local pathsInRange = self:FindPathsInRange(unit, origin, range, isSummon)

    if GeneralUtils:GetDictLength(pathsInRange) <= 0 then
        warn("PATH IN RANGE NOT FOUND!")
        return
    end

    return EnemyUtils:GetClosestPathIndex(pathsInRange, origin.Position)
end

function PassiveUtils:ZoneTickDamage(
    unit: UnitClass.Class,
    zone: ZoneClass.Class,
    params: {
        AttackType: string?,
        DamageMulti: number?,
        ForcedDamage: number?,
        Interval: number?
    }?
)
    local params = params or {}
    local interval = params.Interval or 1
    -- A zone is in the world, so it ticks on match time
    local connection = PassiveUtils:RunInterval(unit, interval, function()
        for _, enemy in zone.Inside do
            local damageMulti = params.DamageMulti or 1
            local damage = params.ForcedDamage or (unit:GetDamage() * damageMulti)
            unit:DamageEnemy(enemy, { Damage = damage, AttackType = params.AttackType or "Zone" })
        end
    end, unit.MatchTimeManager)
    zone.Maid:Add(connection)
    return connection
end

--[[
The interval and time helpers below run on the unit's own clock by default, so they slow
down with the unit (see Unit.AddTimeScale). Pass `unit.MatchTimeManager` as `timeManager`
for anything timed on an enemy or in the world (a zone's ticks, a mark on an enemy, a
stamp other units read), which mustn't slow down with the unit.
]]

-- If NUMBER returned in callback overwrite interval
function PassiveUtils:RunInterval(
    unit: UnitClass.Class,
    interval: number,
    callback: (TotalExecutions: number) -> number?,
    timeManager: TimeManager.Class?
): RBXScriptConnection
    local timeManager = timeManager or unit.TimeManager

    local lastTime = timeManager.Time
    local totalExecutions = 0

    local connection = RunService.Heartbeat:Connect(function()
        if timeManager.Time - lastTime >= interval then
            local newInterval = runCallback(callback, totalExecutions)
            if newInterval and tonumber(newInterval) then
                interval = newInterval
            end

            lastTime = timeManager.Time
            totalExecutions += 1
        end
    end)
    unit.Maid:Add(connection)
    return connection
end

-- If FALSE returned in callback tries to perform callback every Heartbeat until success
-- If NUMBER returned in callback overwrite interval
function PassiveUtils:TryInterval(
    unit: UnitClass.Class,
    interval: number,
    callback: (TotalExecutions: number) -> number? | false?,
    timeManager: TimeManager.Class?
): RBXScriptConnection
    local timeManager = timeManager or unit.TimeManager

    local lastTime = timeManager.Time
    local totalExecutions = 0

    local connection = RunService.Heartbeat:Connect(function()
        if timeManager.Time - lastTime >= interval then
            local result = runCallback(callback, totalExecutions)
            if result == false then
                return
            end
            if result and tonumber(result) then
                interval = result
            end

            lastTime = timeManager.Time
            totalExecutions += 1
        end
    end)
    unit.Maid:Add(connection)
    return connection
end

function PassiveUtils:OnTakedownInterval(
    unit: UnitClass.Class,
    takedowns: number,
    callback: (TotalExecutions: number) -> nil
): RBXScriptConnection
    local totalExecutions = 0
    local totalTakedown = 0

    local connection = unit.Takedown:Connect(function()
        totalTakedown += 1
        if totalTakedown > 0 and totalTakedown % takedowns == 0 then
            totalExecutions += 1
            runCallback(callback, totalExecutions)
        end
    end)
    return connection
end

function PassiveUtils:OnAttackInterval(
    unit: UnitClass.Class,
    attacks: number,
    callback: (TotalExecutions: number) -> nil
): RBXScriptConnection
    local totalExecutions = 0
    local attackCount = 0

    local connection = unit.AttackEnded:Connect(function(attackName, attackType, attackInfo)
        if attackType ~= "Default" then
            return
        end

        attackCount += 1
        if attackCount > 0 and attackCount % attacks == 0 then
            runCallback(callback, totalExecutions)
            totalExecutions += 1
        end
    end)
    return connection
end

function PassiveUtils:CallOnEnemiesInRange(
    unit: UnitClass.Class,
    params: { Range: number?, Origin: CFrame }?,
    callback: (enemy: UnitClass.Enemy) -> nil
): nil
    local params = params or {}
    local allEnemies = unit:GetEnemiesInRange(params.Range, params.Origin)
    for _, enemy in allEnemies do
        runCallback(callback, enemy)
    end
end

function PassiveUtils:GetTotalPathProgress(enemy: UnitClass.Enemy): number
    return EnemyUtils:GetTotalPathProgress(
        enemy:GetCFrame().Position,
        enemy:GetMapID(),
        enemy:GetPathIndex(),
        enemy:GetWaypointIndex(),
        enemy:GetId()
    )
end

-- screw pure functions, we mutate here
function PassiveUtils:SortEnemyArrayByDistance(
    unit: UnitClass.Class,
    enemyArray: { UnitClass.Enemy },
    reverse: boolean?
): ()
    if #enemyArray > 1 then
        table.sort(enemyArray, function(a, b)
            local magA = GeneralUtils:GetMagnitude(unit:GetCFrame(), a:GetCFrame())
            local magB = GeneralUtils:GetMagnitude(unit:GetCFrame(), b:GetCFrame())

            -- Furthest
            if reverse then
                return magA > magB
            end
            -- Closest
            return magA < magB
        end)
    end
end

function PassiveUtils:SortEnemyArrayByProgress(
    unit: UnitClass.Class,
    enemyArray: { UnitClass.Enemy },
    reverse: boolean?
): ()
    if #enemyArray > 1 then
        table.sort(enemyArray, function(a, b)
            local progressA = self:GetTotalPathProgress(a)
            local progressB = self:GetTotalPathProgress(b)

            -- Furthest
            if reverse then
                return progressA > progressB
            end
            -- Closest
            return progressA < progressB
        end)
    end
end

function PassiveUtils:SortEnemyArrayByHealth(
    unit: UnitClass.Class,
    enemyArray: { UnitClass.Enemy },
    reverse: boolean?
): ()
    if #enemyArray > 1 then
        table.sort(enemyArray, function(a, b)
            local healthA = a:GetHealth()
            local healthB = b:GetHealth()

            -- Strongest
            if reverse then
                return healthA > healthB
            end
            -- Weakest
            return healthA < healthB
        end)
    end
end

function PassiveUtils:SortEnemyArrayByHealthShield(
    unit: UnitClass.Class,
    enemyArray: { UnitClass.Enemy },
    reverse: boolean?
): ()
    if #enemyArray > 1 then
        table.sort(enemyArray, function(a, b)
            local healthA = a:GetShield() + a:GetHealth()
            local healthB = b:GetShield() + b:GetHealth()

            -- Strongest
            if reverse then
                return healthA > healthB
            end
            -- Weakest
            return healthA < healthB
        end)
    end
end

-- screw pure functions, we mutate here
function PassiveUtils:ClampEnemyArray(unit: UnitClass.Class, enemyArray: { UnitClass.Enemy }, maxEnemies: number): ()
    if #enemyArray > maxEnemies then
        for i = #enemyArray, maxEnemies + 1, -1 do
            enemyArray[i] = nil
        end
    end
end

function PassiveUtils:IsAllowedType(
    enemy: UnitClass.Enemy,
    allowedTypes: { string }?,
    restrictedTypes: { string }?
): boolean
    local enemyTypeKey = enemy:GetTypeKey()
    local enemyType = enemy:GetType()
    if restrictedTypes then
        if table.find(restrictedTypes, enemyTypeKey) or table.find(restrictedTypes, enemyType) then
            return false
        end
    end
    if allowedTypes then
        if table.find(allowedTypes, enemyTypeKey) or table.find(allowedTypes, enemyType) then
            return true
        end
        return false
    end
    return true
end

function PassiveUtils:HasEnoughMatches(source: { string }, target: { string }, required: number): boolean
    local count = 0
    for _, value in source do
        if table.find(target, value) then
            count += 1
            if count == #source or count >= required then
                return true
            end
        end
    end
    return false
end

function PassiveUtils:IsAllowedModifier(
    enemy: UnitClass.Enemy,
    allowedModifiers: { string }?,
    restrictedModifiers: { string }?,
    allowedMatchLevel: number?,
    restrictedMatchLevel: number?
): boolean
    local enemyModifiers = enemy:GetModifiers()
    if restrictedModifiers then
        local allowedLevel = restrictedMatchLevel or 1
        if self:HasEnoughMatches(enemyModifiers, restrictedModifiers, allowedLevel) then
            return false
        end
    end
    if allowedModifiers then
        local allowedLevel = allowedMatchLevel or 1
        if self:HasEnoughMatches(enemyModifiers, allowedModifiers, allowedLevel) then
            return true
        end
    end
    return true
end

function PassiveUtils:SortEnemyArray(
    unit: UnitClass.Class,
    enemyArray: { UnitClass.Enemy },
    sortType: EnemyArraySortType,
    isReverse: boolean?
)
    if sortType == "Distance" then
        self:SortEnemyArrayByDistance(unit, enemyArray, isReverse)
    elseif sortType == "Progress" then
        self:SortEnemyArrayByProgress(unit, enemyArray, isReverse)
    end
end

function PassiveUtils:GetEnemiesInRange(
    unit: UnitClass.Class,
    params: {
        Range: number?,
        Origin: CFrame?,
        MaxEnemies: number?,

        SortType: EnemyArraySortType,
        ReverseSort: boolean?,

        Blacklist: { UnitClass.Enemy }?,

        AllowedModifiers: {}?,
        AllowedTypes: {}?,

        restrictedModifiers: {}?,
        restrictedTypes: {}?
    }
): { UnitClass.Enemy? }
    local params = params or {}
    local blackList = params.Blacklist or {}

    local allowedModifiers = params.AllowedModifiers
    local allowedTypes = params.AllowedTypes
    local restrictedModifiers = params.restrictedModifiers
    local restrictedTypes = params.restrictedTypes

    local output = {}
    local allEnemies = unit:GetEnemiesInRange(params.Range, params.Origin)

    for _, enemy in allEnemies do
        if table.find(blackList, enemy) then
            continue
        end
        if not self:IsAllowedType(enemy, allowedTypes, restrictedTypes) then
            continue
        end
        if not self:IsAllowedModifier(enemy, allowedModifiers, restrictedModifiers) then
            continue
        end
        table.insert(output, enemy)
    end

    if params.SortType and #output > 1 then
        self:SortEnemyArray(unit, output, params.SortType, params.ReverseSort)
    end
    if params.MaxEnemies then
        self:ClampEnemyArray(unit, output, params.MaxEnemies)
    end
    return output
end

function PassiveUtils:GetEnemyInRange(
    unit: UnitClass.Class,
    params: {
        Range: number?,
        Origin: CFrame?,
        SortType: EnemyArraySortType,
        Blacklist: { UnitClass.Enemy }?,
        ReverseSort: boolean?,

        AllowedModifiers: {}?,
        AllowedTypes: {}?,

        restrictedModifiers: {}?,
        restrictedTypes: {}?
    }
): UnitClass.Enemy?
    local params = params or {}
    params.MaxEnemies = 1

    local enemies = self:GetEnemiesInRange(unit, params)
    return enemies[1]
end

function PassiveUtils:GetUnitsInRange(
    unit: UnitClass.Class,
    params: { Range: number?, Owner: Player? }?
): { UnitClass.Class }
    local output = {}
    local params = params or {}

    for _, otherUnit: UnitClass.Class in unit:GetUnitsInRange(params.Range) do
        if params.Owner and otherUnit:GetOwner() ~= params.Owner then
            continue
        end
        if otherUnit == unit then
            continue
        end
        table.insert(output, otherUnit)
    end
    return output
end

function PassiveUtils:CallOnUnitsInRange(
    unit: UnitClass.Class,
    params: { Range: number?, Owner: Player? }?,
    callback: (otherUnit: UnitClass.Class) -> nil
): nil
    local params = params or {}
    for _, otherUnit: UnitClass.Class in self:GetUnitsInRange(unit, params) do
        if otherUnit == unit then
            continue
        end
        runCallback(callback, otherUnit)
    end
end

-- called on units entering range for ANY reason
function PassiveUtils:ConnectUnitsInRange(
    unit: UnitClass.Class,
    params: {
        Range: number?,
        Owner: Player?,
        IncludePlacedUnits: boolean?,
        IncludePhantoms: boolean?
    }?,
    onEntered: (otherUnit: UnitClass.Class) -> (),
    onLeft: ((otherUnit: UnitClass.Class) -> ())?
): Maid.Class
    local gameClass = unit.GameClass
    if not verifyValue(gameClass, `GameClass not found`) then
        return
    end

    local params = params or {}
    local includePlacedUnits = if params.IncludePlacedUnits == nil then true else params.IncludePlacedUnits
    local includePhantoms = if params.IncludePhantoms == nil then true else params.IncludePhantoms

    local newMaid = Maid.new()
    local tracked = {}
    local inRange = {}
    local oldRange = unit:GetStat("Range")

    local function getRange()
        return params.Range or unit:GetStat("Range")
    end

    local function passesOwnerFilter(otherUnit: UnitClass.Class)
        if params.Owner and otherUnit:GetOwner() ~= params.Owner then
            return false
        end
        return true
    end

    local function setLeft(otherUnit: UnitClass.Class) -- unit left the area
        if not inRange[otherUnit] then
            return
        end
        inRange[otherUnit] = nil
        if onLeft then
            runCallback(onLeft, otherUnit)
        end
    end

    local function refreshUnit(otherUnit: UnitClass.Class)
        if otherUnit == unit then
            return
        end
        if not otherUnit or not next(otherUnit) then
            return
        end
        if not passesOwnerFilter(otherUnit) then
            setLeft(otherUnit)
            return
        end

        local nowInRange = unit:IsUnitInRange(otherUnit, getRange())
        local wasInRange = inRange[otherUnit] == true

        if nowInRange and not wasInRange then
            inRange[otherUnit] = true
            runCallback(onEntered, otherUnit)
        elseif wasInRange and not nowInRange then
            setLeft(otherUnit)
        end
    end

    local function refreshAll()
        for otherUnit in tracked do
            refreshUnit(otherUnit)
        end
    end

    -- Keyed by unit, so a unit's connections go with it rather than piling up in newMaid
    local function untrackUnit(otherUnit: UnitClass.Class)
        setLeft(otherUnit)
        tracked[otherUnit] = nil
        newMaid[otherUnit] = nil
    end

    local function trackUnit(otherUnit: UnitClass.Class)
        if otherUnit == unit then
            return
        end
        if not otherUnit or not next(otherUnit) then
            return
        end
        if tracked[otherUnit] then
            refreshUnit(otherUnit)
            return
        end

        tracked[otherUnit] = true

        newMaid[otherUnit] = {
            otherUnit.CFrameChanged:Connect(function()
                refreshUnit(otherUnit)
            end),
            otherUnit.Destroying:Connect(function()
                untrackUnit(otherUnit)
            end)
        }

        if includePlacedUnits then
            refreshUnit(otherUnit)
        end
    end

    for _, otherUnit in gameClass:GetGamePlayerUnits(includePhantoms) do
        trackUnit(otherUnit :: UnitClass.Class)
    end

    newMaid:Add(gameClass.UnitAdded:Connect(trackUnit))

    newMaid:Add(gameClass.UnitRemoved:Connect(untrackUnit))

    newMaid:Add(unit.CFrameChanged:Connect(refreshAll))

    newMaid:Add(unit.StatsChanged:Connect(function()
        local newRange = unit:GetStat("Range")
        if newRange == oldRange then
            return
        end
        oldRange = newRange
        refreshAll()
    end))

    newMaid:Add(function()
        table.clear(tracked)
        table.clear(inRange)
    end)

    unit.Maid:Add(newMaid)
    return newMaid
end
-- called on units being SPAWNED in range

function PassiveUtils:ConnectUnitAddedInRange(
    unit: UnitClass.Class,
    params: { Range: number?, Owner: Player?, IncludePlacedUnits: boolean? }?,
    callback: (otherUnit: UnitClass.Class) -> nil
): RBXScriptConnection
    local gameClass = unit.GameClass
    if not verifyValue(gameClass, `GameClass not found`) then
        return
    end

    local params = params or {}
    local tracked = {}
    local oldRange = unit:GetStat("Range")
    local newMaid = Maid.new()

    if params.IncludePlacedUnits then
        self:CallOnUnitsInRange(unit, params, function(otherUnit)
            if tracked[otherUnit] then
                return
            end
            tracked[otherUnit] = true
            -- runCallback(callback, otherUnit)
            newMaid:Add(task.spawn(runCallback, callback, otherUnit))
        end)
    end

    newMaid:Add(gameClass.UnitAdded:Connect(function(otherUnit)
        local range = params.Range or unit:GetStat("Range")
        if otherUnit == unit then
            return
        end
        if range and not unit:IsUnitInRange(otherUnit, range) then
            return
        end
        if params.Owner and otherUnit:GetOwner() ~= params.Owner then
            return
        end
        if tracked[otherUnit] then
            return
        end
        runCallback(callback, otherUnit)
    end))

    newMaid:Add(unit.StatsChanged:Connect(function()
        local newRange = unit:GetStat("Range")
        if newRange == oldRange then
            return
        end
        oldRange = newRange

        self:CallOnUnitsInRange(unit, params, function(otherUnit)
            if tracked[otherUnit] then
                return
            end
            tracked[otherUnit] = true
            runCallback(callback, otherUnit)
        end)
    end))

    newMaid:Add(function()
        table.clear(tracked)
    end)

    unit.Maid:Add(newMaid)
    return newMaid
end

-- 0 - 1
function PassiveUtils:ConnectEnemyHealthPercent(
    unit: UnitClass.Class,
    enemy: UnitClass.Enemy,
    percent: number,
    callback: () -> nil
): RBXScriptConnection
    local connection = enemy.HealthChanged:Connect(function(newHealth)
        if newHealth <= 0 then
            return
        end
        if enemy:GetRemainHealthPercent() >= percent then
            return
        end
        runCallback(callback)
    end)

    unit.Maid:Add(connection)
    return connection
end

-- USES TIME MANAGER ELAPLSED TIME!
function PassiveUtils:IsTimePassed(
    unit: UnitClass.Class,
    startTime: number,
    duraton: number,
    timeManager: TimeManager.Class?
): boolean
    return (timeManager or unit.TimeManager).Time - startTime >= duraton
end

function PassiveUtils:TryCallInterval(
    unit: UnitClass.Class,
    lastTime: number,
    interval: number,
    callback: () -> number,
    timeManager: TimeManager.Class?
): number
    local now = (timeManager or unit.TimeManager).Time
    if now - lastTime >= interval then
        return runCallback(callback)
    end
    return lastTime
end

function PassiveUtils:CreateCooldown(unit: UnitClass.Class, params: CooldownClass.CooldownParams): CooldownClass.Class
    local newCooldown = CooldownClass.new(params)
    newCooldown:Apply(unit)
    return newCooldown
end

function PassiveUtils:ConnectUnitRemovedInRange(
    unit: UnitClass.Class,
    params: { Range: number?, Owner: Player? }?,
    callback: (otherUnit: UnitClass.Class) -> nil
): RBXScriptConnection
    local gameClass = unit.GameClass
    if not verifyValue(gameClass, `GameClass not found`) then
        return
    end

    local params = params or {}
    local connection = gameClass.UnitRemoved:Connect(function(otherUnit)
        if params.Range and not unit:IsUnitInRange(otherUnit, params.Range) then
            return
        end
        if params.Owner and otherUnit:GetOwner() ~= params.Owner then
            return
        end
        runCallback(callback, otherUnit)
    end)

    unit.Maid:Add(connection)
    return connection
end

function PassiveUtils:ReplaceStatusEffect(
    unit: UnitClass.Class,
    enemy: UnitClass.Enemy,
    effectToRemove: string,
    effectToAdd: string,
    effectParams: UnitClass.StatusEffectParams?
): boolean
    if enemy:RemoveStatusEffectByName(effectToRemove) then
        unit:ApplyStatusEffect(enemy, effectToAdd, effectParams)
        return true
    end
    return false
end

function PassiveUtils:OnAttributeChanged(
    unit: UnitClass.Class,
    attributeName: string,
    callback: (value: any) -> nil
): RBXScriptConnection
    local connection = unit.AttributeChanged:Connect(function(attribute, newValue)
        if attribute ~= attributeName then
            return
        end
        runCallback(callback, newValue)
    end)
    unit.Maid:Add(connection)
    return connection
end

function PassiveUtils:OnStatChanged(
    unit: UnitClass.Class,
    statName: Types.UnitStat,
    callback: (value: any) -> nil
): RBXScriptConnection
    local oldStat = unit:GetStat(statName)
    if not oldStat then
        warn(`{oldStat} is not valid unit stat`)
        return
    end

    local connection = unit.StatsChanged:Connect(function()
        local newStat = unit:GetStat(statName)
        if newStat == oldStat then
            return
        end

        oldStat = newStat
        runCallback(callback, newStat)
    end)

    unit.Maid:Add(connection)
    return connection
end

function PassiveUtils:SpawnSummon(unit: UnitClass.Class, summonInfo: summonInfo?): UnitClass.Enemy
    local gameClass = unit.GameClass
    local owner = unit:GetOwner()

    -- A unit can set where its path summons start (see unit.SummonSpawnRule). Summons
    -- placed explicitly (ForcedCFrame or a WaypointIndex) keep their spot
    if unit.SummonSpawnRule == "EndOfRange" and not summonInfo.ForcedCFrame and not summonInfo.WaypointIndex then
        local spawnParams = PassiveUtils:GetEndOfRangeSpawn(unit)
        if spawnParams then
            summonInfo.PathIndex = spawnParams.PathIndex
            summonInfo.WaypointIndex = spawnParams.WaypointIndex
            summonInfo.PathProgress = spawnParams.PathProgress
        end
    end

    local summonInfo = TableUtils.Reconcile(summonInfo, {
        Name = summonInfo.Name or "Default",
        ModelName = summonInfo.ModelName or "Default",

        Health = summonInfo.Health or 100,
        IgnoreHitDamage = summonInfo.IgnoreHitDamage,

        Speed = summonInfo.Speed or 2.4,
        Summoner = unit.ID,
        Owner = owner,

        ForcedCFrame = summonInfo.ForcedCFrame,

        WaypointIndex = summonInfo.WaypointIndex or 1,
        PathProgress = summonInfo.PathProgress or 0,
        PathIndex = summonInfo.PathIndex or 1
    })

    local newSummon = gameClass:SpawnSummon(summonInfo, owner)
    if not newSummon then
        return
    end
    unit.Maid:Add(newSummon)
    return newSummon
end

function PassiveUtils:SpawnSummonOnEnemy(
    unit: UnitClass.Class,
    enemy: UnitClass.Enemy,
    summonInfo: summonInfo?
): UnitClass.Enemy
    local summonInfo = summonInfo or {}
    local pathIndex = enemy.Replica.Data.PathIndex or 1
    local waypointIndex = enemy.Replica.Data.WaypointIndex or 1
    local mapId = enemy:GetMapID()
    local path = EnemyUtils:GetPath(mapId, pathIndex)

    summonInfo.WaypointIndex = math.max(1, #path - waypointIndex)
    summonInfo.PathIndex = pathIndex
    local progress = enemy.PathProgress or 0
    summonInfo.PathProgress = EnemyUtils:IsReversed(enemy.Replica.Data) and progress or (1 - progress)
    return self:SpawnSummon(unit, summonInfo)
end

-- Where a path summon starts to begin at the end of a unit's range (the point in range
-- nearest the base), so it walks back through the whole range. Nil when no path is in
-- range. RemainingDistance is how far that point is from the base (studs left along the
-- path), for picking between several units' spawn points
function PassiveUtils:GetEndOfRangeSpawn(
    unit: UnitClass.Class,
    range: number?
): {
    PathIndex: number,
    WaypointIndex: number,
    PathProgress: number,
    RemainingDistance: number
}?
    local origin = unit:GetCFrame()
    local unitRange = range or unit:GetStat("Range")

    local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, nil, unitRange * 2)
    if not pathIndex then
        return
    end

    local waypoints = unit.MapClass:GetPath(pathIndex)
    local positionOnPath = EnemyUtils:FindFurthestCFrameOnPath(waypoints, origin.Position, unitRange, true)
    if not positionOnPath then
        return
    end

    local waypoint, progress = EnemyUtils:FindWaypointIndexFromCFrame(waypoints, positionOnPath)

    -- `waypoint` is the end of the segment the point is on
    local remainingDistance = (waypoints[waypoint] - positionOnPath.Position).Magnitude
    for index = waypoint + 1, #waypoints do
        remainingDistance += (waypoints[index] - waypoints[index - 1]).Magnitude
    end

    return {
        PathIndex = pathIndex,
        WaypointIndex = EnemyUtils:ReverseWaypointIndex(waypoints, waypoint - 1),
        PathProgress = EnemyUtils:ReversePathProgress(progress),
        RemainingDistance = remainingDistance
    }
end

-- [unit] = { [poolName]: { summons } }. Lives on the unit, not a passive maid, so
-- re-adding the passive doesn't forget summons that are still walking
local summonPoolsByUnit = setmetatable({}, { __mode = "k" })

-- How many summons from this pool are alive
function PassiveUtils:GetPooledSummonCount(unit: UnitClass.Class, poolName: string): number
    local pools = summonPoolsByUnit[unit]
    local active = pools and pools[poolName]
    return if active then #active else 0
end

-- Spawns a path summon only while fewer than `cap` summons from this pool are alive. With
-- `enemy`, it spawns where that enemy is (as SpawnSummonOnEnemy). Returns the summon, or
-- nil when the pool is full or the summon couldn't spawn
function PassiveUtils:SpawnPooledSummon(
    unit: UnitClass.Class,
    poolName: string,
    cap: number,
    summonInfo: summonInfo,
    enemy: UnitClass.Enemy?
): UnitClass.Enemy?
    local pools = summonPoolsByUnit[unit]
    if not pools then
        pools = {}
        summonPoolsByUnit[unit] = pools
    end

    local active = pools[poolName]
    if not active then
        active = {}
        pools[poolName] = active
    end
    if #active >= cap then
        return
    end

    local newSummon = if enemy
        then PassiveUtils:SpawnSummonOnEnemy(unit, enemy, summonInfo)
        else PassiveUtils:SpawnSummon(unit, summonInfo)
    if not newSummon then
        return
    end

    table.insert(active, newSummon)
    newSummon.Maid:Add(function()
        local index = table.find(active, newSummon)
        if index then
            table.remove(active, index)
        end
    end)
    return newSummon
end

function PassiveUtils:UpdateBuff(
    unit: UnitClass.Class,
    buff: BuffClass.Class?,
    buffParams: BuffClass.Parameters
): BuffClass.Class
    if buff and next(buff) then
        if buffParams and buffParams.Value == 0 then
            buff:Destroy()
            buff = nil
        end
        return nil
    end
    if not buff or not next(buff) then
        buff = unit:ApplyBuff(unit, buffParams)
        return buff
    end
    for key, value in buff:GetData() do
        if buffParams[key] and value ~= buffParams[key] then
            local functionName = "Set" .. key
            local success, result = pcall(buff[functionName], buff, value)
            if not success then
                warn(result)
            end
        end
    end
    return buff
end

function PassiveUtils:ConnectAttack(
    unit: UnitClass.Class,
    attackType: Types.UnitAttackType?,
    callback: (damageInfo: Types.DamageInfo, attackCount: number) -> Types.DamageInfo
): () -> nil
    -- Each attack counts once per enemy, however many ticks it has. An attack is
    -- forgotten once it hasn't hit a new enemy for ATTACK_MEMORY seconds; hits without an
    -- AttackId can't repeat, so each is its own attack
    local attacks: { [string]: { LastHit: number, Enemies: { [any]: true } } } = {}
    local attackCount = 0

    local function forgetOldAttacks(now: number)
        for attackId, attack in attacks do
            if now - attack.LastHit >= ATTACK_MEMORY then
                attacks[attackId] = nil
            end
        end
    end

    local cleanup = unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        local attackId = damageInfo.AttackId
        local type = damageInfo.AttackType or "Default"

        if attackType and type ~= attackType then
            return
        end
        if not self:IsEnemyAlive(enemy) then
            return
        end

        if not attackId then
            attackCount += 1
            return runCallback(callback, damageInfo, attackCount)
        end

        local now = unit.TimeManager.Time
        local attack = attacks[attackId]
        if not attack then
            forgetOldAttacks(now)
            attack = { LastHit = now, Enemies = {} }
            attacks[attackId] = attack
            attackCount += 1
        end

        if attack.Enemies[enemy] then
            return
        end
        attack.Enemies[enemy] = true
        attack.LastHit = now

        return runCallback(callback, damageInfo, attackCount)
    end)

    return cleanup
end

function PassiveUtils:SortUnits(
    tbl: { UnitClass.Class },
    sortFunction: (UnitClass.Class, UnitClass.Class) -> boolean
): {}
    if #tbl > 1 then
        table.sort(tbl, sortFunction)
    end
    return tbl
end

function PassiveUtils:FilterUnits(
    tbl: { [number]: UnitClass.Class },
    filter: (object: UnitClass.Class) -> boolean
): { [number]: UnitClass.Class? }
    local objectsToRemove = {}
    for _, object in tbl do
        local success, result = pcall(filter, object)
        if not success then
            warn(result)
        end
        if result == false then
            table.insert(objectsToRemove, object)
            continue
        end
    end

    for _, object in objectsToRemove do
        local index = table.find(tbl, object)
        if index then
            table.remove(tbl, index)
        end
    end

    return tbl
end

function PassiveUtils:FilterEnemies(
    tbl: { [number]: UnitClass.Enemy },
    filter: (object: UnitClass.Enemy) -> boolean
): { [number]: UnitClass.Enemy? }
    return PassiveUtils:FilterUnits(tbl, filter)
end

function PassiveUtils:DamageEnemiesFromPosition(
    unit: UnitClass.Class,
    range: number,
    origin: CFrame,
    attackInfo: UnitClass.AttackParams?
): nil
    local enemiesInRange = unit:GetEnemiesInRange(range, origin)
    local attackInfo = TableUtils.Merge({
        AttackType = "Extra"
    }, attackInfo or {})

    for _, enemy in enemiesInRange do
        unit:DamageEnemy(enemy, attackInfo)
    end
end

function PassiveUtils:FollowUp(
    unit: UnitClass.Class,
    skillName: string?,
    priority: number?,
    attackInfo: UnitClass.AttackParams
): UnitClass.QueuedAttack
    local attackInfo = TableUtils.Merge({
        AttackType = "FollowUp"
    }, attackInfo or {})

    local attack = unit:QueueAttack(skillName, attackInfo, priority or -1)
    return attack
end

-- True while the attack loop's own attack is running but hasn't found a target yet (no
-- enemy in range). It holds the unit as attacking, so queued follow-ups can't start until
-- it does. Once it's still in the queue it isn't running: whatever is attacking is
-- something else. Once it has started it's a real swing, which follow-ups wait for
function PassiveUtils:IsDefaultAttackSearching(unit: UnitClass.Class): boolean
    local currentAttack = unit.CurrentAttack
    if not currentAttack or not next(currentAttack) then
        return false
    end
    if not unit:IsAttacking() or currentAttack.HasStarted then
        return false
    end

    for _, queue in unit.QueuedAttacks do
        if table.find(queue, currentAttack) then
            return false
        end
    end
    return true
end

-- FollowUp that starts as soon as the unit's current real attack ends, without cutting
-- it:
-- - a default attack still searching for a target is cut, since nothing has played yet
-- - if the follow-up is cancelled before it starts (e.g. StrictTarget), the queue is
--   moved on, so attacks queued behind it don't wait for the attack loop's next swing
function PassiveUtils:FollowUpNow(
    unit: UnitClass.Class,
    skillName: string?,
    priority: number?,
    attackInfo: UnitClass.AttackParams
): UnitClass.QueuedAttack
    if PassiveUtils:IsDefaultAttackSearching(unit) then
        unit:StopAttack()
    end

    local attack = PassiveUtils:FollowUp(unit, skillName, priority, attackInfo)

    local started = false
    attack.Started:Once(function()
        started = true
    end)
    attack.Stopped:Once(function()
        if started then
            return
        end
        task.defer(function()
            if not unit or not next(unit) then
                return
            end
            unit:NextAttack()
        end)
    end)

    return attack
end

-- Hitbox of the upgrade that uses `skillName` (the latest one reached, else the next
-- one), with the unit's HitboxSize buffs applied. A skill no upgrade uses (only cast by
-- passives or abilities) takes it from its SkillInfo instead; without a HitboxSize there,
-- CastHitbox uses the unit's own. Pass it into a FollowUp of a skill other than the
-- current one, since CastHitbox otherwise falls back to the current upgrade's hitbox.
function PassiveUtils:GetSkillHitbox(
    unit: UnitClass.Class,
    skillName: string
): { HitboxType: string?, HitboxSize: number? }
    local unitName = unit:GetUnitName()
    local currentUpgrade = unit:GetUpgrade()
    local skillStats = nil

    for upgrade = currentUpgrade, 0, -1 do
        local upgradeStats = UnitUtils:GetUpgradeStats(unitName, upgrade)
        if upgradeStats and upgradeStats.SkillName == skillName then
            skillStats = upgradeStats
            break
        end
    end

    local upgrade = currentUpgrade + 1
    while not skillStats do
        local upgradeStats = UnitUtils:GetUpgradeStats(unitName, upgrade)
        if not upgradeStats then
            break
        end
        if upgradeStats.SkillName == skillName then
            skillStats = upgradeStats
        end
        upgrade += 1
    end

    if not skillStats then
        skillStats = Information:GetUnitSkillInfo(unitName, skillName)
    end

    local hitboxSize = skillStats.HitboxSize
    local baseHitboxSize = unit:GetBaseStats().HitboxSize
    if hitboxSize and baseHitboxSize and baseHitboxSize > 0 then
        hitboxSize *= (unit:GetStat("HitboxSize") or baseHitboxSize) / baseHitboxSize
    end

    return {
        HitboxType = skillStats.HitboxType,
        HitboxSize = hitboxSize
    }
end

-- // Kit helpers
export type SkillFollowUpParams = {
    SkillName: string,
    Target: UnitClass.Enemy,
    Damage: number?,
    GetDamage: (() -> number)?, -- read when the attack starts, so buffs gained while queued count
    StatusEffects: { [string]: Types.StatusEffectInfo }?,
    Range: number?, -- hitbox range, e.g. for a target outside the unit's own range
    HitboxType: string?, -- overrides the skill's hitbox, e.g. for a skill with no sheet row
    HitboxSize: number?,
    Priority: number?, -- defaults to -1, like FollowUp
    PendingKey: string?, -- skipped while a follow-up with this key is still waiting or running
    OnStarted: (() -> ())?, -- e.g. commit a cooldown only once the attack really starts
    OnCompleted: (() -> ())?, -- only when the attack plays to its end (not cancelled or interrupted)
    Maid: Maid.Class? -- cancels the follow-up if destroyed before it starts
}

-- [unit] = { [pendingKey]: true }
local pendingFollowUps = setmetatable({}, { __mode = "k" })

-- FollowUpNow on one enemy with `SkillName`'s own hitbox, cancelled (not retargeted) if
-- the enemy is gone by the time it starts. Returns nil if skipped
function PassiveUtils:QueueSkillFollowUp(unit: UnitClass.Class, params: SkillFollowUpParams): UnitClass.QueuedAttack?
    local target = params.Target
    if not self:IsValidEnemy(target) then
        return nil
    end

    local pendingKey = params.PendingKey
    local pending = pendingFollowUps[unit]
    if pendingKey then
        if not pending then
            pending = {}
            pendingFollowUps[unit] = pending
        end
        if pending[pendingKey] then
            return nil
        end
        pending[pendingKey] = true
    end

    local skillHitbox = self:GetSkillHitbox(unit, params.SkillName)
    local attackParams = {
        SkillName = params.SkillName,
        TargetId = target:GetId(),
        StrictTarget = true,
        Range = params.Range,
        HitboxType = params.HitboxType or skillHitbox.HitboxType,
        HitboxSize = params.HitboxSize or skillHitbox.HitboxSize,
        Damage = params.Damage,
        StatusEffects = params.StatusEffects
    }
    local attack = self:FollowUpNow(unit, params.SkillName, params.Priority or -1, attackParams)
    -- FollowUp queues a merged copy, and that copy is what the attack reads and
    -- AttackEnded carries
    attackParams = attack.AttackParams

    local started = false
    local stopped = false
    local completedConnection = nil

    attack.Started:Once(function()
        started = true
        -- Attack reads the damage right after Started fires
        if params.GetDamage then
            attackParams.Damage = runCallback(params.GetDamage) or attackParams.Damage
        end
        if params.OnCompleted then
            completedConnection = unit.AttackEnded:Connect(function(_, _, attackInfo)
                if attackInfo.AttackParams ~= attackParams then
                    return
                end
                completedConnection:Disconnect()
                runCallback(params.OnCompleted)
            end)
        end
        if params.OnStarted then
            runCallback(params.OnStarted)
        end
    end)
    attack.Stopped:Once(function()
        stopped = true
        if completedConnection then
            completedConnection:Disconnect()
        end
        if pendingKey and pending[pendingKey] then
            pending[pendingKey] = nil
        end
    end)

    if params.Maid then
        -- Only cancels while still queued; a swing already playing is left to finish
        local function cancel()
            if stopped or started then
                return
            end
            attack.Maid:Destroy()
        end

        if pendingKey then
            -- Keyed, so repeated follow-ups replace one task instead of piling up
            params.Maid[`FollowUp_{pendingKey}`] = cancel
        else
            params.Maid:Add(cancel)
        end
    end

    return attack
end

-- Calls `callback(enemy, effectName)` whenever a status effect matching `filter` is added
-- to an enemy in the unit's game, including enemies spawned later. Stops when `maid` is
-- destroyed
function PassiveUtils:OnEnemyStatusEffect(
    unit: UnitClass.Class,
    maid: Maid.Class,
    filter: { Name: string?, Tag: string? },
    callback: (enemy: UnitClass.Enemy, effectName: string) -> ()
)
    local gameClass = unit.GameClass
    if not verifyValue(gameClass, `GameClass not found`) then
        return
    end

    local enemyMaids = setmetatable({}, { __mode = "k" })

    local function matches(effectName: string): boolean
        if filter.Name and effectName ~= filter.Name then
            return false
        end
        if filter.Tag and not Information.StatusEffects:HasTag(effectName, filter.Tag) then
            return false
        end
        return true
    end

    local function track(enemy: UnitClass.Enemy)
        if not self:IsValidEnemy(enemy) or enemyMaids[enemy] then
            return
        end

        local enemyMaid = Maid.new()
        enemyMaids[enemy] = enemyMaid

        enemyMaid:Add(enemy.StatusEffectAdded:Connect(function(effectName)
            if not matches(effectName) then
                return
            end
            if not self:IsValidEnemy(enemy) then
                return
            end
            runCallback(callback, enemy, effectName)
        end))

        enemyMaid:Add(enemy.Destroyed:Once(function()
            enemyMaids[enemy] = nil
            task.defer(enemyMaid.Destroy, enemyMaid)
        end))
    end

    for _, enemy in gameClass.Enemies do
        track(enemy)
    end
    maid:Add(gameClass.EnemyAdded:Connect(track))

    maid:Add(function()
        for _, enemyMaid in enemyMaids do
            enemyMaid:Destroy()
        end
        table.clear(enemyMaids)
    end)
end

-- // Path traps Registered per game so other units can find, enhance or take them over
-- ($AlucardPassive2)
local pathTraps = setmetatable({}, { __mode = "k" })

-- Listed until `maid` is cleaned up
function PassiveUtils:AddPathTrap(gameClass, trap: PathTrap, maid: Maid.Class)
    local traps = pathTraps[gameClass]
    if not traps then
        traps = {}
        pathTraps[gameClass] = traps
    end

    table.insert(traps, trap)
    maid:Add(function()
        local index = table.find(traps, trap)
        if index then
            table.remove(traps, index)
        end
    end)
end

function PassiveUtils:GetPathTraps(gameClass, statusEffect: string?): { PathTrap }
    local output = {}
    for _, trap in pathTraps[gameClass] or {} do
        if not trap.Zone or not next(trap.Zone) then
            continue
        end
        if statusEffect and trap.StatusEffect ~= statusEffect then
            continue
        end
        table.insert(output, trap)
    end
    return output
end

-- Its Source while that unit is placed, otherwise its Owner
function PassiveUtils:GetPathTrapSource(trap: PathTrap): UnitClass.Class
    local source = trap.Source
    if source and next(source) and not source.IsDestroying then
        return source
    end
    return trap.Owner
end

-- Applied by the trap's source, but with its owner's damage (times the trap's
-- DamageMultiplier) and sheet info for the effect, so a taken-over trap hits as hard as
-- before. PathTrapOwner keeps who placed it
function PassiveUtils:ApplyPathTrapEffect(trap: PathTrap, enemy: UnitClass.Enemy, effectName: string, params: {}?): any?
    local owner = trap.Owner
    local source = self:GetPathTrapSource(trap)
    local damage = (owner:GetDamage() or 0) * (1 + (owner:GetStat("DoTDamage") or 0) / 100)

    local effectParams = TableUtils.Merge(owner:GetStatusEffectInfo(effectName), params or {})
    effectParams.Damage = damage * (trap.DamageMultiplier or 1)
    effectParams.PathTrapOwner = owner.ID
    return source:ApplyStatusEffect(enemy, effectName, effectParams)
end

-- Measured to the enemy's target bounds when it has them, the same way Full / Circle
-- hitboxes decide what they hit (Unit.IsEnemyInRange only checks the enemy's center)
function PassiveUtils:IsEnemyInRangeBounds(unit: UnitClass.Class, enemy: UnitClass.Enemy, range: number?): boolean
    if not self:IsValidEnemy(enemy) or enemy:IsUntargetable() then
        return false
    end

    local radius = range or unit:GetStat("Range") or 0
    local origin = unit:GetCFrame().Position
    local enemyCFrame = enemy:GetCFrame()

    local bounds = EnemyTargetBounds.FromReplica(enemy.Replica.Data, enemyCFrame)
    if bounds then
        return EnemyTargetBounds.InRadius(bounds, origin, radius)
    end
    return (enemyCFrame.Position - origin).Magnitude <= radius
end

-- Destroys every debuff on the unit and cleanses its stun. Uncleansable stuns stay
function PassiveUtils:CleanseSelf(unit: UnitClass.Class)
    for _, buff in table.clone(unit.ReceivedBuffs) do
        if buff and next(buff) and buff:IsDebuff() then
            buff:Destroy()
        end
    end
    unit:CleanseStun()
end

export type SelfBuffSlot = {
    Set: (self: SelfBuffSlot, value: number) -> boolean,
    Clear: (self: SelfBuffSlot) -> ()
}

-- One buff on the unit itself, updated in place. Set(0) removes it; destroying `maid`
-- clears it. Set returns false if the buff was refused (e.g. vetoed by a
-- BeforeBuffReceived hook)
function PassiveUtils:SelfBuffSlot(
    unit: UnitClass.Class,
    maid: Maid.Class,
    buffParams: BuffClass.Parameters
): SelfBuffSlot
    local buff: BuffClass.Class? = nil
    local slot = {} :: SelfBuffSlot

    function slot.Clear(_self: SelfBuffSlot)
        if buff and next(buff) then
            buff:Destroy()
        end
        buff = nil
    end

    function slot.Set(_self: SelfBuffSlot, value: number): boolean
        if value == 0 then
            slot:Clear()
            return true
        end

        if buff and next(buff) then
            if buff:GetValue() ~= value then
                buff:SetValue(value)
            end
            return true
        end

        buff = unit:ApplyBuff(unit, TableUtils.Merge(buffParams, { Value = value }))
        return buff ~= nil
    end

    maid:Add(function()
        slot:Clear()
    end)

    return slot
end

export type AttackCycle = {
    GetCount: (self: AttackCycle) -> number,
    Reset: (self: AttackCycle) -> ()
}

export type AttackCycleParams = {
    Key: string, -- names the cycle's state, its counter and its AttackParams.AttackCycles entry
    Length: number,
    Filter: ((attackParams: UnitClass.AttackParams) -> boolean)?, -- which attacks count; default attacks by default
    -- Before a counted attack starts, to change it. `position` is 1 to Length
    BeforeAttack: ((attackParams: UnitClass.AttackParams, position: number) -> ())?,
    -- When a counted attack starts; `position` == Length is the last attack of the cycle
    OnAttack: ((attackParams: UnitClass.AttackParams, position: number, attackInfo: {}) -> ())?,
    Counter: {}? -- shown when set: CounterClass parameters, MaxValue is Length
}

-- [unit] = { [key]: number }, so a cycle survives its passive being re-added
local attackCycleCounts = setmetatable({}, { __mode = "k" })

local function isDefaultAttack(attackParams: UnitClass.AttackParams): boolean
    return attackParams.AttackType == nil or attackParams.AttackType == "Default"
end

-- "Every Nth attack" kits. An attack only counts once it starts (finds a target), so one
-- cancelled before then is retried at the same position. Its position is kept on its own
-- AttackParams, so it stays right when attacks overlap (AttackParams.AllowOverlap). The
-- counter shows the position of the latest attack, so it's full from the last attack
-- until the next cycle starts
function PassiveUtils:AttackCycle(unit: UnitClass.Class, maid: Maid.Class, params: AttackCycleParams): AttackCycle
    local key = params.Key
    local length = params.Length
    local filter = params.Filter or isDefaultAttack

    local counts = attackCycleCounts[unit]
    if not counts then
        counts = {}
        attackCycleCounts[unit] = counts
    end
    counts[key] = counts[key] or 0

    local counter = nil
    if params.Counter then
        counter = unit:GetCounter(key, TableUtils.Merge(params.Counter, { MaxValue = length }))
        counter:Set(counts[key])
        maid:Add(counter)
    end

    local cycle = {} :: AttackCycle

    function cycle.GetCount(_self: AttackCycle): number
        return counts[key]
    end

    function cycle.Reset(_self: AttackCycle)
        counts[key] = 0
        if counter and next(counter) then
            counter:Set(0)
        end
    end

    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        if not filter(attackParams) then
            return
        end

        local position = (counts[key] % length) + 1
        attackParams.AttackCycles = attackParams.AttackCycles or {}
        attackParams.AttackCycles[key] = position

        if params.BeforeAttack then
            params.BeforeAttack(attackParams, position)
        end
    end))

    maid:Add(unit.AttackStarted:Connect(function(_skillName, _attackType, attackInfo)
        local attackParams = attackInfo and attackInfo.AttackParams
        local position = attackParams and attackParams.AttackCycles and attackParams.AttackCycles[key]
        if not position then
            return
        end

        counts[key] = position
        if counter and next(counter) then
            counter:Set(position)
        end

        if params.OnAttack then
            params.OnAttack(attackParams, position, attackInfo)
        end
    end))

    return cycle
end

export type CloneParams = {
    UnitName: string,
    Offset: CFrame?,
    BaseStatDerivations: { Damage: number?, Range: number?, SPA: number? }?,

    Upgrage: number?,
    Unupgradeable: boolean?,
    Unsellable: boolean?,

    CanRoam: boolean?,
    DynamicFollowOffset: boolean?,
    CanRelocate: boolean?,
    CanNeverRelocate: boolean?,
    IsSubUnit: boolean?,

    AccessoryDisabled: boolean?,
    SkinDisabled: boolean?,
    PassivesDisabled: boolean?,
    AbilitiesDisabled: boolean?
}

function PassiveUtils:FindClearCloneOffset(
    unit: UnitClass.Class,
    unitName: string,
    offsets: { CFrame },
    checkTerrain: boolean?
): CFrame?
    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local origin = unit:GetCFrame()
    local boundingBoxSize = UnitUtils:GetUnitBoundingBoxSize(unitName)
    local otherUnits = gameClass:GetGamePlayerUnits(true)

    local placementData = nil
    local excludedRoot = nil
    local rayParams = nil
    if checkTerrain then
        local mapClass = gameClass.MapClass
        local map = mapClass and mapClass:GetMap()
        if not map then
            return
        end

        placementData = {
            GameID = unit:GetGameID(),
            Player = unit:GetOwner(),
            PlacementRoot = map
        }
        if gameClass:GetGamemode() == "Expedition" then
            rayParams = RaycastParams.new()
            rayParams.ExcludeInstances = UnitUtils:GetPlacementIgnoreList()
            local parentSize = UnitUtils:GetUnitBoundingBoxSize(unit:GetUnitName())
            local halfY = parentSize.Y / 2
            local support = workspace:Blockcast(
                origin + Vector3.new(0, halfY, 0),
                parentSize,
                Vector3.new(0, -(halfY + 1), 0),
                rayParams
            )
            if not support or not support.Instance:IsDescendantOf(map) then
                return
            end

            local payload = mapClass:GetPayload()
            if payload and support.Instance:IsDescendantOf(payload) then
                placementData.PlacementRoot = payload
            else
                excludedRoot = payload
            end
        end
    end

    for _, offset in offsets do
        local targetCFrame = origin * offset
        if placementData then
            if excludedRoot then
                local halfY = boundingBoxSize.Y / 2
                local support = workspace:Blockcast(
                    targetCFrame + Vector3.new(0, halfY, 0),
                    boundingBoxSize,
                    Vector3.new(0, -(halfY + 1), 0),
                    rayParams
                )
                if not support or support.Instance:IsDescendantOf(excludedRoot) then
                    continue
                end
            end
            if not UnitUtils:IsPlacementAllowed(unitName, targetCFrame, placementData) then
                continue
            end
        end
        local isClear = true

        for _, otherUnit in otherUnits do
            if not otherUnit or not next(otherUnit) then
                continue
            end
            local otherCFrame = otherUnit:GetCFrame()
            if not otherCFrame then
                continue
            end

            local otherSize = UnitUtils:GetUnitBoundingBoxSize(otherUnit:GetUnitName())
            if GeneralUtils:IsBoxesCollide(otherCFrame, otherSize, targetCFrame, boundingBoxSize) then
                isClear = false
                break
            end
        end

        if isClear then
            return offset
        end
    end
end

function PassiveUtils:SpawnClone(unit: UnitClass.Class, params: CloneParams): UnitClass.Class
    local unitName = params.UnitName
    local boundingBoxSize = UnitUtils:GetUnitBoundingBoxSize(unitName)

    local offset = params.Offset or CFrame.new(2, 0, 0)
    local newData = table.clone(unit.Replica.Data.UnitData)
    newData.Asset = unitName

    local cloneParams = TableUtils.Merge({
        UnitData = newData,
        CFrame = unit:GetCFrame() * offset,
        SelectedOnPlacement = false
    }, params)
    local newClone: UnitClass.Class = unit:Clone(cloneParams)

    -- Can relocate
    newClone:SetCanRelocate(params.CanRelocate)

    -- Can move
    if not params.CanRoam then
        newClone.FollowUnit = unit
        newClone.FollowOffset = offset
        newClone.Maid:Add(unit.CFrameChanged:Connect(function(
            parentCFrame: CFrame,
            forcePlace: boolean?,
            speed: number?,
            doNotSave: boolean?,
            movementReason: string?
        )
            local currentParentCFrame = unit:GetCFrame()
            local isPayloadRestore = movementReason == "ExpeditionPayloadRestore"
                and parentCFrame == currentParentCFrame
            local followOffset = offset
            if params.DynamicFollowOffset then
                local gameClass = unit.GameClass :: any
                local isWaveNode = gameClass:GetGamemode() == "Expedition"
                    and gameClass:IsWaveNode(gameClass:GetStatus())
                -- Only an explicit current return event overrides ordinary defense
                -- following.
                if not isWaveNode or isPayloadRestore then
                    followOffset = newClone.FollowOffset or offset
                end
            end
            local newCFrame = currentParentCFrame * followOffset
            local parentWalkSpeed = unit.PendingWalkSpeed
            if isPayloadRestore then
                newClone:SetCFrame(newCFrame, true, nil, nil, movementReason)
            elseif parentWalkSpeed ~= nil then
                -- Walks alongside a walking parent (e.g. relocating) at its pace, like
                -- UnitAttachments
                local followSpeed = parentWalkSpeed
                local cloneMultiplier = newClone:GetMoveSpeedMultiplier()
                if cloneMultiplier > 0 then
                    followSpeed = parentWalkSpeed * unit:GetMoveSpeedMultiplier() / cloneMultiplier
                end
                newClone:MoveToCFrame(newCFrame, followSpeed, true)
            else
                newClone:SetCFrame(newCFrame, true)
            end
        end))
    end

    unit.GamePlayerClass:AddGameUnit(newClone, {
        Init = true,
        IgnorePlacementCount = true
    })

    return newClone
end

-- Chance in Percent
function PassiveUtils:RollRNG(chance: number, seed: number?): boolean
    return Random.new(seed):NextNumber() < (chance / 100)
end

function PassiveUtils:RollCrit(unit: UnitClass.Class): boolean?
    local critChance = unit:GetStat("CritChance")
    return self:RollRNG(critChance)
end

function PassiveUtils:IsEnemyAlive(enemy: UnitClass.Enemy): boolean
    return enemy and next(enemy) and enemy.Alive
end

function PassiveUtils:RemoveFromArray<T>(array: { [number]: T }, value: T): { [number]: T }
    local index = table.find(array, value)
    if index then
        table.remove(array, index)
    end
    return array
end

return PassiveUtils
