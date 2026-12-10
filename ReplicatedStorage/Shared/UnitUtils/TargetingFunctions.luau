local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local HitboxFunctions = require(script.Parent.HitboxFunctions)

local TargetingFunctions = {}

-- Enemies to be freed rather than stopped (WinterGamemode's frozen units). Only targeted
-- with the Frozen priority, or when nothing else is in range
const CAPTIVE_TAG = "Captive"
-- The captain's ice is a captive too, but only the Frozen priority targets it
const CAPTAIN_TAG = "WinterCaptain"
const FLAT = Vector3.new(1, 0, 1)

local function getRemainingDistance(enemyId: string, enemyCFrame: CFrame, enemyInfo: {})
    return EnemyUtils:GetRemainingPathDistance(
        enemyCFrame.Position,
        enemyInfo.MapID,
        enemyInfo.PathIndex,
        enemyInfo.WaypointIndex,
        enemyId
    )
end

local function isEnemyTargetable(enemyInfo, gameId: string?)
    local targetable = enemyInfo and not enemyInfo.Untargetable and enemyInfo.GameID == gameId
    local predicted = enemyInfo and enemyInfo.DeathPredicted and enemyInfo.GameID == gameId

    return targetable and not predicted
end

-- Keep the hitbox dictionary's iteration order: several priorities use it to break ties.
-- Store IDs directly instead of allocating one table per enemy.
local function hasTag(enemyInfo, tag: string): boolean
    return enemyInfo.Tags ~= nil and table.find(enemyInfo.Tags, tag) ~= nil
end

local function getTargets(
    origin: CFrame,
    range: number,
    gameId: string,
    withProgress: boolean?,
    preferCaptives: boolean?
)
    local targets = HitboxFunctions.Full({
        OriginCFrame = origin,
        Range = range
    }) or {}
    local enemyIds = {}

    for enemyId in targets do
        table.insert(enemyIds, enemyId)
    end

    local infos = Nodes.GET_ENEMY_INFOS:InvokeSelf(enemyIds)
    local output = table.create(#enemyIds)
    local captives = {}
    local progresses = if withProgress then {} else nil

    for enemyId, enemyCFrame in targets do
        local enemyInfo = infos[enemyId]
        if not isEnemyTargetable(enemyInfo, gameId) then
            continue
        end

        local targetRadius = enemyInfo.TargetRadius
        if targetRadius and ((enemyCFrame.Position - origin.Position) * FLAT).Magnitude > targetRadius then
            continue
        end

        local isCaptive = hasTag(enemyInfo, CAPTIVE_TAG)
        if isCaptive and not preferCaptives and hasTag(enemyInfo, CAPTAIN_TAG) then
            continue
        end
        table.insert(if isCaptive then captives else output, enemyId)
        if progresses then
            progresses[enemyId] = getRemainingDistance(enemyId, enemyCFrame, enemyInfo)
        end
    end

    if #output == 0 or (preferCaptives and #captives > 0) then
        output = captives
    end

    return output, targets, infos, progresses
end

-- Ascending remaining distance: First = closest to base, Last = furthest from base.
local function sortByProgress(targets, progresses)
    if #targets > 1 then
        table.sort(targets, function(a, b)
            return progresses[a] < progresses[b]
        end)
    end
end

local function selectProgressTarget(targets, progresses, first: boolean): string?
    local target = targets[1]
    if not target then
        return nil
    end

    local bestProgress = progresses[target]
    local tied = false
    local invalidProgress = bestProgress ~= bestProgress

    for index = 2, #targets do
        local enemyId = targets[index]
        local progress = progresses[enemyId]
        local better = if first then progress < bestProgress else progress > bestProgress

        if better then
            target = enemyId
            bestProgress = progress
            tied = false
        elseif progress == bestProgress then
            tied = true
        end

        if progress ~= progress then
            invalidProgress = true
        end
    end

    -- Luau's sort is not stable. On a winning tie, run the original comparator over the
    -- original candidate order so existing target choices stay intact. Non-finite
    -- comparisons containing NaN also retain the original sort path.
    if tied or invalidProgress then
        sortByProgress(targets, progresses)
        return targets[if first then 1 else #targets]
    end

    return target
end

local function selectClosest(targets, cframes, origin: CFrame): string?
    local target = nil
    local minMag = math.huge

    for _, enemyId in targets do
        local magnitude = (origin.Position - cframes[enemyId].Position).Magnitude
        if magnitude < minMag then
            minMag = magnitude
            target = enemyId
        end
    end

    return target
end

function TargetingFunctions.Closest(origin: CFrame, range: number, gameId: string): string?
    local targets, cframes = getTargets(origin, range, gameId)
    return selectClosest(targets, cframes, origin)
end

function TargetingFunctions.Frozen(origin: CFrame, range: number, gameId: string): string?
    local targets, cframes = getTargets(origin, range, gameId, false, true)
    return selectClosest(targets, cframes, origin)
end

function TargetingFunctions.First(origin: CFrame, range: number, gameId: string): string?
    local targets, _, _, progresses = getTargets(origin, range, gameId, true)
    return selectProgressTarget(targets, progresses, true)
end

function TargetingFunctions.Last(origin: CFrame, range: number, gameId: string): string?
    local targets, _, _, progresses = getTargets(origin, range, gameId, true)
    return selectProgressTarget(targets, progresses, false)
end

function TargetingFunctions.Strongest(origin: CFrame, range: number, gameId: string): string?
    local targets, _, infos = getTargets(origin, range, gameId)

    local target = nil
    local maxHealth = 0

    for _, enemyId in targets do
        local info = infos[enemyId]

        local health = info.Health or 0
        local shield = info.Shield or 0
        local overhealth = info.Overhealth or 0
        local totalHealth = health + shield + overhealth

        if totalHealth > maxHealth then
            maxHealth = totalHealth
            target = enemyId
        end
    end

    return target
end

local function selectBossTarget(targets, infos, progresses)
    local target = nil
    local minProg = math.huge
    local targetTied = false
    local invalidProgress = false

    local bossTarget = nil
    local bossMinProg = math.huge
    local bossTied = false

    local anyBossFallbackTarget = nil -- any boss at all fallback, such as miniboss
    local anyBossFallbackMinProg = math.huge
    local anyBossTied = false

    for _, enemyId in targets do
        local info = infos[enemyId]
        local progress = progresses[enemyId]
        if progress ~= progress then
            invalidProgress = true
        end

        if progress < minProg then
            minProg = progress
            target = enemyId
            targetTied = false
        elseif target and progress == minProg then
            targetTied = true
        end

        local anyBossFallback = info.Type and string.find(string.lower(info.Type), "boss")
        local isMainBoss = info.Type
            and string.find(info.Type, "Boss")
            and not string.find(string.lower(info.Type), "mini")

        if anyBossFallback then -- any boss at all
            if progress < anyBossFallbackMinProg then
                anyBossFallbackMinProg = progress
                anyBossFallbackTarget = enemyId
                anyBossTied = false
            elseif anyBossFallbackTarget and progress == anyBossFallbackMinProg then
                anyBossTied = true
            end
        end

        if isMainBoss then -- main BOSS only
            if progress < bossMinProg then
                bossMinProg = progress
                bossTarget = enemyId
                bossTied = false
            elseif bossTarget and progress == bossMinProg then
                bossTied = true
            end
        end
    end

    local tied = if bossTarget then bossTied elseif anyBossFallbackTarget then anyBossTied else targetTied
    return bossTarget or anyBossFallbackTarget or target, tied or invalidProgress
end

function TargetingFunctions.Boss(origin: CFrame, range: number, gameId: string): string?
    local targets, _, infos, progresses = getTargets(origin, range, gameId, true)
    local target, needsSort = selectBossTarget(targets, infos, progresses)

    if needsSort then
        sortByProgress(targets, progresses)
        target = selectBossTarget(targets, infos, progresses)
    end

    return target
end

function TargetingFunctions.Weakest(origin: CFrame, range: number, gameId: string): string?
    local targets, _, infos = getTargets(origin, range, gameId)

    local target = nil
    local minHealth = math.huge

    for _, enemyId in targets do
        local health = infos[enemyId].Health or 0
        if health < minHealth then
            minHealth = health
            target = enemyId
        end
    end

    return target
end

function TargetingFunctions.Shielded(origin: CFrame, range: number, gameId: string): string?
    local targets, _, infos = getTargets(origin, range, gameId)

    local target = nil
    local maxShield = 0

    for _, enemyId in targets do
        local shield = infos[enemyId].Shield or 0
        if shield > maxShield then
            maxShield = shield
            target = enemyId
        end
    end

    return target or targets[1]
end

function TargetingFunctions.Fastest(origin: CFrame, range: number, gameId: string): string?
    local targets, _, infos = getTargets(origin, range, gameId)

    local target = nil
    local maxSpeed = 0

    for _, enemyId in targets do
        local speed = infos[enemyId].Speed or 0
        if speed > maxSpeed then
            maxSpeed = speed
            target = enemyId
        end
    end

    return target
end

function TargetingFunctions.None()
    return nil
end

return TargetingFunctions
