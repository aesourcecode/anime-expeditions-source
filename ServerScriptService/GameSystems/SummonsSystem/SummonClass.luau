local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Utils = require(ReplicatedStorage.Shared.Utils)

local EnemySystem = ServerScriptService.GameSystems.EnemySystem
local EnemyClass = require(EnemySystem.EnemyClass)
local EnemyStream = require(EnemySystem.EnemyStream)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local replicaToken = ReplicaService.Token("GameSpawnedSummon")
local activeSummons = {}

local SUMMON_LIMIT = 400
local SERVER_UPDATE_LIMIT = 1 / 30
local CLIENT_UPDATE_LIMIT = 1 / 5

-- How close (studs) a summon and an enemy come before they touch
local HIT_RADIUS = 2

-- // TEMPORARY contact debugging. On the server, set workspace attribute
-- DebugSummonContacts to true (every summon) or to a summon's ModelName (e.g.
-- "PeronaSpecialGhost"). Remove once the contact bug is found
local DEBUG_INTERVAL = 0.25
local DEBUG_NEARBY = 1

-- A marker at a server position, shown to every client for one DEBUG_INTERVAL
local function debugMarker(position: Vector3, color: Color3, size: number)
    local marker = Instance.new("Part")
    marker.Name = "SummonContactsMarker"
    marker.Shape = Enum.PartType.Ball
    marker.Size = Vector3.one * size
    marker.Position = position
    marker.Color = color
    marker.Material = Enum.Material.Neon
    marker.Transparency = 0.2
    marker.Anchored = true
    marker.CanCollide = false
    marker.CanQuery = false
    marker.CanTouch = false
    marker.Parent = workspace
    game:GetService("Debris"):AddItem(marker, DEBUG_INTERVAL)
end

local function isDebugging(summon): boolean
    local setting = workspace:GetAttribute("DebugSummonContacts")
    return setting == true or (setting ~= nil and setting == summon.Replica.Data.ModelName)
end

-- The path a summon or enemy walks, without the summon's reversal (a summon walks its
-- path backwards)
local function getBasePath(pathIndex: number | string): string
    if typeof(pathIndex) == "number" then
        return tostring(math.abs(pathIndex))
    end
    return (string.gsub(pathIndex, "^REVERSE_", ""))
end

local Summon = {}
Summon.__index = Summon
setmetatable(Summon, { __index = EnemyClass })

export type Class = typeof(setmetatable({} :: {}, Summon)) & EnemyClass.Class

export type SummonInfo = EnemyClass.EnemyInfo & {
    Damage: number?,
    HitDetectionDisabled: boolean?,
    ResetEnemiesHit: boolean?
}

-- Constructor
function Summon.new(enemyInfo: SummonInfo): Class
    if GeneralUtils:GetDictLength(activeSummons) > SUMMON_LIMIT then
        warn(`SUMMON LIMIT REACHED! CURRENT LIMIT: {SUMMON_LIMIT}!`)
        return
    end

    enemyInfo = enemyInfo or {}

    -- Reverse path
    local pathIndex = enemyInfo.PathIndex or 1
    if typeof(pathIndex) == "number" then
        enemyInfo.PathIndex = pathIndex > 0 and -pathIndex or pathIndex
    end
    if typeof(pathIndex) == "string" then
        enemyInfo.PathIndex = `REVERSE_{pathIndex}`
    end

    -- Base enemy class
    local baseClass = EnemyClass.new(enemyInfo)
    baseClass.Maid:Destroy() -- pu pu pu
    baseClass.Replica:Destroy() -- pu pu pu pu

    local self = setmetatable(baseClass, Summon)
    self.ClassName = "Summon"
    self.Replica = baseClass.CreateReplica(replicaToken, enemyInfo)
    self.Alive = true

    self.ResetEnemiesHit = enemyInfo.ResetEnemiesHit or nil
    self.HitDetectionDisabled = enemyInfo.HitDetectionDisabled or nil
    self.Wave = enemyInfo.Wave
    self.LastServerUpdate = tick() - SERVER_UPDATE_LIMIT
    self.LastClientUpdate = tick() - CLIENT_UPDATE_LIMIT

    self.IgnoreHitDamage = enemyInfo.IgnoreHitDamage
    self.Summoner = enemyInfo.Summoner
    self.Owner = enemyInfo.Owner
    self.DamageMultiplier = enemyInfo.DamageMultiplier or 1

    self.BonusStats = enemyInfo.BonusStats or {}
    self.StatusEffects = {}
    self.TakenDamage = {}
    self.Cooldowns = {}
    self.DamagedEnemies = {}
    self.PathGaps = {} -- [enemyId] = how far ahead of it along the path this summon was at the last check

    self.Touched = Signal.new()
    self.Finished = Signal.new()
    self.Died = Signal.new()
    self.Destroyed = Signal.new()
    self.Damaged = Signal.new()
    self.Maid = Maid.new()

    -- Calculate Default speed
    local enemyTypeKey = self:GetTypeKey()
    local defaultSpeed = enemyInfo.DefaultSpeed
        or enemyInfo.Speed
        or Information.Enemies:GetDefaultEnemySpeed(enemyTypeKey)
    self.Replica:Set({ "DefaultSpeed" }, defaultSpeed)

    -- Initialize Stats
    local health = EnemyUtils:GetHealth(enemyInfo)
    local shield = EnemyUtils:GetShield(enemyInfo)
    local speed = self:GetCalculatedSpeed()

    self.Replica:SetValues({}, {
        Damage = enemyInfo.Damage or math.round(enemyInfo.Health or health),
        MaxHealth = math.round(enemyInfo.MaxHealth or enemyInfo.Health or health),
        Health = math.round(enemyInfo.Health or health),
        Shield = enemyInfo.Shield or shield,
        Speed = speed
    })

    -- Time scale
    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:GiveTask(self.TimeManager)
    end

    self.Maid:GiveTask(self.TimeManager.Changed:Connect(function()
        self:SetSpeed(self:GetCalculatedSpeed())
    end))

    -- Movement loop
    self.Maid:GiveTask(task.defer(function()
        self.Maid.Movement = RunService.Heartbeat:Connect(function()
            if not self.Replica or not self.Replica:IsActive() or self.Replica.Data.Finished then
                return
            end
            self:UpdatePosition()
        end)
    end))

    -- Detection loop. CheckCollision scans every active enemy, so running it every
    -- Heartbeat per summon multiplies quickly; 30 Hz is safely above what a hit radius of
    -- 2 studs needs at summon movement speeds.
    local DETECTION_INTERVAL = 1 / 30
    local lastDetection = 0
    self.Maid.EnemyDetection = RunService.Heartbeat:Connect(function()
        if not self.Replica or not self.Replica:IsActive() then
            return
        end
        if self.Replica.Data.Finished or not self.Alive then
            return
        end
        if self.HitDetectionDisabled then
            return
        end

        local now = os.clock()
        if now - lastDetection < DETECTION_INTERVAL then
            return
        end
        lastDetection = now

        local collisionResult = self:CheckCollision()
        self:TryDealDamage(collisionResult)
    end)

    -- Cleanup
    for i, v in self do
        if Signal:Is(v) then
            self.Maid:Add(v)
        end
    end

    activeSummons[tostring(self.Replica.Id)] = self
    self.Maid:GiveTask(function()
        activeSummons[tostring(self.Replica.Id)] = nil
    end)

    return self
end

local function Visualize(cframe, size)
    local part = Instance.new("Part", game.Workspace.Terrain)
    part.CFrame = cframe
    part.Anchored = true
    part.Size = size
    part.CanCollide = false
    game.Debris:AddItem(part, 0.05)
end

function Summon.GetDamage(self: Class, summonerStats: {}?, isCrit: boolean?): number
    local summonerStats = summonerStats or {}
    local baseDamage = self.Replica.Data.Damage or 0
    local critDamage = summonerStats.CritDamage or 0

    local unitClass = Nodes.GET_GAME_UNIT_FROM_ID:InvokeSelf(self.Summoner)
    if unitClass then
        baseDamage = unitClass:GetDamage(baseDamage)
    end
    return isCrit and baseDamage * (1 + (critDamage / 100)) or baseDamage
end

function Summon.DisabledHitDetection(self: Class)
    self.HitDetectionDisabled = true
    -- Enemies it walks past with detection off weren't touched, so it starts over once
    -- it's back on
    self.PathGaps = {}
end

function Summon.EnableHitDetection(self: Class)
    self.HitDetectionDisabled = nil
end

function Summon.SetHealth(self: Class, health: number, damageIndicatorId: string)
    local oldHealth = self:GetHealth()
    self.HealthChanged:Fire(health, oldHealth)

    EnemyStream:Set(self.Replica, "Damage", health * self.DamageMultiplier)
    EnemyStream:Set(self.Replica, "Health", health)
end

function Summon.TryDealDamage(self: Class, collisionResult: {})
    if not self.Alive then
        return
    end

    local unitClass = Nodes.GET_GAME_UNIT_FROM_ID:InvokeSelf(self.Summoner)
    local summonCFrame = self:GetCFrame()

    local collisionResult = collisionResult or {}
    local orderedResult = {}

    for enemyId, position in collisionResult do
        table.insert(orderedResult, enemyId)
    end

    table.sort(orderedResult, function(a, b)
        local enemyAPosition = collisionResult[a]
        local enemyBPosition = collisionResult[b]
        if not enemyBPosition then
            return
        end

        local magA = Utils:GetMagnitude(enemyAPosition, summonCFrame)
        local magB = Utils:GetMagnitude(enemyBPosition, summonCFrame)
        return magA < magB
    end)

    for _, enemyId in orderedResult do
        if not self.Replica or not self.Replica:IsActive() or self.Replica.Data.Finished then
            return
        end

        if self.DamagedEnemies[enemyId] then
            continue
        end

        local unitStats = unitClass and unitClass:GetCurrentStats()
        local mergedStats = unitStats and table.clone(unitStats) or {}
        for key, value in self.BonusStats or {} do
            mergedStats[key] = (mergedStats[key] or 0) + value
        end

        local isCrit = UnitUtils:IsCrit(mergedStats.CritChance)
        local enemy = EnemyClass.Get(enemyId)
        local enemyDamage = self:GetDamage(mergedStats, isCrit)
        local recoilDmg = self:GetDamage(mergedStats, false)
        local enemyHealth = enemy:GetHealth() or 0

        local takenDamageInfo = {
            TakenDamage = 0,
            TakenShieldDamage = 0
        }

        if enemyDamage > 0 then
            takenDamageInfo = enemy:TakeDamage(enemyDamage / self.DamageMultiplier, {
                Unit = unitClass,
                SummonInfo = self.SpawnInfo, -- not the summon itself: it may be destroyed before the enemy's deferred death reads this
                Source = self.Summoner or "Game",
                IsSummon = true, -- provenance for boss weaknesses; no damage value changes
                Owner = self.Owner,
                IsCrit = isCrit
            })
        end

        if takenDamageInfo.TakenDamage > 0 and (unitClass and unitClass.Replica and unitClass.Replica:IsActive()) then
            local replicaData = unitClass.Replica.Data
            unitClass:AddTotalDamage(takenDamageInfo.TakenDamage)
            unitClass.DealtDamage:Fire(takenDamageInfo.TakenDamage, enemy, takenDamageInfo)
        end

        local shieldDamage = takenDamageInfo.TakenShieldDamage or 0
        local healthDamage = takenDamageInfo.TakenDamage or 0
        local summonDamage = shieldDamage > 0 and 0 or healthDamage

        self.DamagedEnemies[enemyId] = true
        if isDebugging(self) then -- TEMPORARY (debugging)
            local source = self.DebugSources and self.DebugSources[enemyId] or "?"
            print(
                `[SummonContacts] TOUCHED {self.Replica.Data.ModelName} {self.Replica.Id} -> enemy {enemyId} via {source}, gap {self.PathGaps[enemyId]}`
            )
        end
        self.Touched:Fire(enemy)

        if summonDamage > 0 and not self.IgnoreHitDamage then
            local health = self.Replica.Data.Health
            local healthAfterHit = self.Replica.Data.Health - summonDamage

            local takenDamage = math.min(recoilDmg, enemyHealth)
            self:TakeDamage(takenDamage)
            if healthAfterHit <= 0 then
                return
            end
        end
    end
end

-- Enemies on this summon's path that it touches: within HIT_RADIUS along the path, or
-- passed since the last check (the gap between them changed sign). Both are measured from
-- their exact path progress, so however fast they close on each other between checks, a
-- summon can't walk through an enemy on its path
function Summon.GetPathContacts(self: Class): { [string]: CFrame }
    local contacts = {}
    local gaps = {}
    local lastGaps = self.PathGaps
    self.PathGaps = gaps

    local replicaData = self.Replica.Data
    if replicaData.ForcedCFrame then
        return contacts
    end

    local mapId = replicaData.MapID
    local pathIndex = replicaData.PathIndex
    local walked = EnemyUtils:GetDistanceAlongPath(
        mapId,
        pathIndex,
        self:GetWaypointIndex(),
        self.PathProgress,
        EnemyUtils:IsReversed(replicaData)
    )
    if not walked then
        return contacts
    end

    -- Measured the enemies' way round
    local position = EnemyUtils:GetPathLength(mapId, pathIndex) - walked
    local basePath = getBasePath(pathIndex)

    for enemyId, enemy in EnemyClass.GetAll(self:GetGameID(), mapId) do
        local enemyData = enemy.Replica.Data
        if enemy:IsUntargetable() or enemyData.ForcedCFrame then
            continue
        end
        if getBasePath(enemyData.PathIndex) ~= basePath then
            continue
        end

        local enemyPosition = EnemyUtils:GetDistanceAlongPath(
            mapId,
            enemyData.PathIndex,
            enemy:GetWaypointIndex(),
            enemy.PathProgress,
            EnemyUtils:IsReversed(enemyData)
        )
        if not enemyPosition then
            continue
        end

        local gap = position - enemyPosition
        local lastGap = lastGaps[enemyId]
        gaps[enemyId] = gap

        local passed = lastGap ~= nil and (lastGap > 0) ~= (gap > 0)
        if math.abs(gap) <= HIT_RADIUS or passed then
            contacts[enemyId] = enemy:GetCFrame()
        end
    end
    return contacts
end

-- TEMPORARY (debugging): what each check found, and every DEBUG_INTERVAL the summon's
-- path position next to the DEBUG_NEARBY enemies physically closest to it, whatever path
-- they're on
function Summon.DebugContacts(self: Class, summonCFrame: CFrame, radiusHits: {}, pathContacts: {}, lastGaps: {})
    local sources = {}
    for enemyId in radiusHits do
        sources[enemyId] = "radius"
    end
    for enemyId in pathContacts do
        sources[enemyId] = if sources[enemyId] then "radius+path" else "path"
    end
    self.DebugSources = sources

    local now = os.clock()
    if now - (self.LastDebugPrint or 0) < DEBUG_INTERVAL then
        return
    end
    self.LastDebugPrint = now

    local replicaData = self.Replica.Data
    local mapId = replicaData.MapID
    local pathIndex = replicaData.PathIndex
    local walked = EnemyUtils:GetDistanceAlongPath(
        mapId,
        pathIndex,
        self:GetWaypointIndex(),
        self.PathProgress,
        EnemyUtils:IsReversed(replicaData)
    )
    local position = walked and EnemyUtils:GetPathLength(mapId, pathIndex) - walked
    local basePath = getBasePath(pathIndex)

    local lines = {
        `[SummonContacts] {replicaData.ModelName} {self.Replica.Id}: path {pathIndex} (base {basePath}) waypoint {self:GetWaypointIndex()} progress {self.PathProgress} reversed {EnemyUtils:IsReversed(
            replicaData
        )} forced {replicaData.ForcedCFrame ~= nil} | along {position} | at {summonCFrame.Position}`
    }

    local nearby = {}
    for enemyId, enemy in EnemyClass.GetAll(self:GetGameID(), mapId) do
        local enemyCFrame = enemy:GetCFrame()
        if enemyCFrame then
            table.insert(nearby, {
                Id = enemyId,
                Enemy = enemy,
                Distance = (enemyCFrame.Position - summonCFrame.Position).Magnitude
            })
        end
    end
    table.sort(nearby, function(a, b)
        return a.Distance < b.Distance
    end)

    -- How many enemies this summon can see, against every enemy alive (any game or map)
    local aliveCount = 0
    for _ in EnemyClass.GetAll() do
        aliveCount += 1
    end
    table.insert(
        lines,
        `    sees {#nearby} enemies on map {mapId} (game {self:GetGameID()}), {aliveCount} alive in total`
    )

    -- Server positions next to the models: cyan = this summon, orange = every enemy it
    -- sees, red = touching
    debugMarker(summonCFrame.Position, Color3.fromRGB(0, 255, 255), 1.5)
    for _, entry in nearby do
        local touching = sources[entry.Id] ~= nil
        debugMarker(
            entry.Enemy:GetCFrame().Position,
            if touching then Color3.fromRGB(255, 0, 0) else Color3.fromRGB(255, 150, 0),
            1
        )
    end

    for index = 1, math.min(DEBUG_NEARBY, #nearby) do
        local entry = nearby[index]
        local enemy = entry.Enemy
        local enemyData = enemy.Replica.Data
        local enemyPosition = EnemyUtils:GetDistanceAlongPath(
            mapId,
            enemyData.PathIndex,
            enemy:GetWaypointIndex(),
            enemy.PathProgress,
            EnemyUtils:IsReversed(enemyData)
        )
        local gap = if position and enemyPosition then position - enemyPosition else nil

        table.insert(
            lines,
            string.format(
                "    enemy %s: path %s (same %s) waypoint %s progress %s reversed %s untargetable %s forced %s | dist %.1f | along %s gap %s lastGap %s | contact %s",
                entry.Id,
                tostring(enemyData.PathIndex),
                tostring(getBasePath(enemyData.PathIndex) == basePath),
                tostring(enemy:GetWaypointIndex()),
                tostring(enemy.PathProgress),
                tostring(EnemyUtils:IsReversed(enemyData)),
                tostring(enemy:IsUntargetable()),
                tostring(enemyData.ForcedCFrame ~= nil),
                entry.Distance,
                tostring(enemyPosition),
                tostring(gap),
                tostring(lastGaps[entry.Id]),
                sources[entry.Id] or "none"
            )
        )
    end
    if #nearby == 0 then
        table.insert(lines, "    no enemies on this map")
    end

    print(table.concat(lines, "\n"))
end

-- Enemies within HIT_RADIUS of it, plus the ones on its path it touched
-- (GetPathContacts), which the radius alone misses when they close fast. Enemies on other
-- paths can only be found by the radius
function Summon.CheckCollision(self: Class)
    local summonCFrame = self:GetCFrame()
    if not summonCFrame then
        return
    end

    local hitboxSize = Vector3.one
    local hitboxResult = UnitUtils:CastHitbox({
        HitboxType = "Full",
        HitboxSize = hitboxSize,
        OriginCFrame = summonCFrame,
        TargetCFrame = nil,
        Range = HIT_RADIUS,
        GameID = self:GetGameID()
    })
    local lastGaps = self.PathGaps -- TEMPORARY (debugging)
    local pathContacts = self:GetPathContacts()
    if isDebugging(self) then
        self:DebugContacts(summonCFrame, hitboxResult, pathContacts, lastGaps)
    end
    for enemyId, enemyCFrame in pathContacts do
        hitboxResult[enemyId] = enemyCFrame
    end

    for enemyId in self.DamagedEnemies do
        if not hitboxResult[enemyId] then
            self.DamagedEnemies[enemyId] = nil
        end
    end

    return hitboxResult
end

function Summon.Die(self: Class)
    self.Alive = false
    self.Died:Fire()
    self:Destroy()
end

function Summon.AddResistance() end
function Summon.RemoveResistance() end

function Summon.Get(summonId: string): Class?
    return activeSummons[summonId]
end

function Summon.GetAll(): { [string]: Class }
    return activeSummons
end

return Summon
