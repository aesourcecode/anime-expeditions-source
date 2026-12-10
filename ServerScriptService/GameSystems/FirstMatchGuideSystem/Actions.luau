local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local UnitUtils = require(Shared.UnitUtils)
local EnemyUtils = require(Shared.EnemyUtils)
local Information = require(Shared.Information)
local AutoPlayUtils = require(Shared.Information.AutoPlayUtils)
local Policy = require(script.Parent.Policy)

local Actions = {}

export type PlacePlan = {
    Kind: "Place",
    SlotIndex: number,
    Asset: string,
    AssetId: string,
    CFrame: CFrame,
    Point: Vector3?,
    HalfHeight: number
}

export type UpgradePlan = {
    Kind: "Upgrade",
    Unit: any,
    UnitId: string,
    FromUpgrade: number,
    TargetUpgrade: number,
    Point: Vector3?
}

export type Plan = PlacePlan | UpgradePlan

local function isCost(value): boolean
    return type(value) == "number" and value >= 0 and value < math.huge
end

local function getPlacementData(gamePlayer, slotIndex: number)
    local hotbar = gamePlayer.HotbarClass
    local hotbarData = hotbar.Replica.Data
    local requiredLevel = (hotbarData.SlotLevels or {})[tostring(slotIndex)] or 0
    if hotbarData.PlacementAllowed ~= true or gamePlayer.PlayerClass:GetPlayerLevel() < requiredLevel then
        return
    end
    local slot = hotbar:GetSlotData(slotIndex)
    if not slot or slot.Disabled then
        return
    end
    return hotbar:GetAssetDataFromSlotIndex(slotIndex), hotbar:GetAssetIDFromSlotIndex(slotIndex)
end

local function getCost(gamePlayer, plan: Plan): number?
    local cost
    if plan.Kind == "Place" then
        local data = gamePlayer.HotbarClass:GetAssetDataFromSlotIndex(plan.SlotIndex)
        cost = data and gamePlayer:GetPlacementCost(data)
    else
        cost = plan.Unit:GetUpgradeCost(plan.TargetUpgrade)
    end
    return if isCost(cost) then cost else nil
end

function Actions.IsCombatUnit(unit): boolean
    return unit.Replica ~= nil
        and unit.Replica:IsActive()
        and not unit:IsClone()
        and not unit:IsSubUnit()
        and not unit:IsFarm()
        and (unit:GetStat("Damage") or 0) > 0
        and (unit:GetStat("Range") or 0) > 0
end

function Actions.HasCombatUnit(gamePlayer): boolean
    for _, unit in gamePlayer.GameUnits do
        if Actions.IsCombatUnit(unit) then
            return true
        end
    end
    return false
end

-- With a policy, choose an approaching threat; without one, choose the leader.
function Actions.FindEnemy(match, config, canUse: ((any) -> boolean)?)
    local best, bestTime
    for _, enemy in match.Enemies do
        if not enemy.Alive or not enemy.Replica then
            continue
        end
        local data = enemy.Replica.Data
        if data.Finished or data.ForcedCFrame or enemy:IsDisabledBaseDamage() then
            continue
        end
        if EnemyUtils:IsReversed(data) then
            continue
        end
        if canUse and not canUse(enemy) then
            continue
        end
        local path = match.MapClass:GetPath(enemy:GetPathIndex())
        if not path then
            continue
        end
        local lengths = Policy.GetPathLengths(path)
        local remaining, total = Policy.RemainingDistance(lengths, enemy:GetWaypointIndex(), enemy.PathProgress)
        local speed = data.Speed or 0
        if remaining <= 0 or speed <= 0 then
            continue
        end
        if config and not Policy.IsThreat(remaining, total, speed, config) then
            continue
        end
        local timeLeft = remaining / speed
        if not bestTime or timeLeft < bestTime then
            best, bestTime = enemy, timeLeft
        end
    end
    return best
end

local function getAheadPoint(match, enemy, fallback)
    if not enemy then
        return fallback
    end
    local path = match.MapClass:GetPath(enemy:GetPathIndex())
    if not path then
        return fallback
    end
    local position = fallback
    local remaining = 5
    for index = enemy:GetWaypointIndex() + 1, #path do
        local target = path[index]
        local length = ((target - position) * Vector3.new(1, 0, 1)).Magnitude
        if length >= remaining then
            return position:Lerp(target, remaining / length)
        end
        remaining -= length
        position = target
    end
    return position
end

function Actions.GetInitialPoint(match): Vector3?
    -- Stable choice, including maps whose path keys are strings.
    local paths = match.MapClass:GetPaths()
    local keys = {}
    for key in paths do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    for _, key in keys do
        local path = paths[key]
        if #path >= 2 then
            return path[1]:Lerp(path[2], 0.4)
        end
    end
    return nil
end

-- Planning may ignore funds; execution always uses the normal game's validation.
function Actions.IsValid(gamePlayer, plan: Plan, ignoreFunds: boolean?): boolean
    if plan.Kind == "Place" then
        local data, id = getPlacementData(gamePlayer, plan.SlotIndex)
        if not data or data.Asset ~= plan.Asset or id ~= plan.AssetId then
            return false
        end
        local cost = getCost(gamePlayer, plan)
        return cost ~= nil
            and (ignoreFunds == true or gamePlayer:HasSufficientYen(cost))
            and gamePlayer:CanPlaceUnit(data, id, plan.CFrame, false) == true
    end

    local unit = gamePlayer.GameUnits[plan.UnitId]
    if not unit or unit ~= plan.Unit or not Actions.IsCombatUnit(unit) then
        return false
    end
    if unit:GetUpgrade() ~= plan.FromUpgrade or not unit:HasUpgrade(plan.TargetUpgrade) then
        return false
    end
    if plan.TargetUpgrade > unit:GetMaxUpgrade() or not unit:IsUpgradeable() then
        return false
    end
    if plan.Point and not unit:IsPositionInRange(plan.Point) then
        return false
    end
    local cap = gamePlayer.GameClass.GameModifiers:GetUpgradeCap({ Player = gamePlayer.Player, Unit = unit })
    if cap and gamePlayer:GetTotalUpgradeCount() >= cap then
        return false
    end
    local cost = getCost(gamePlayer, plan)
    return cost ~= nil and (ignoreFunds == true or gamePlayer:HasSufficientYen(cost))
end

function Actions.GetUpgradePlan(gamePlayer, unit, point: Vector3?): UpgradePlan?
    if not Actions.IsCombatUnit(unit) then
        return nil
    end
    local plan: UpgradePlan = {
        Kind = "Upgrade",
        Unit = unit,
        UnitId = unit.ID,
        Point = point,
        FromUpgrade = unit:GetUpgrade(),
        TargetUpgrade = unit:GetUpgrade() + 1
    }
    return if Actions.IsValid(gamePlayer, plan, true) then plan else nil
end

function Actions.GetFundingTarget(gamePlayer, plan: Plan, upgrades: number): number?
    local total = getCost(gamePlayer, plan)
    if not total or plan.Kind == "Upgrade" then
        return total
    end
    local data = gamePlayer.HotbarClass:GetAssetDataFromSlotIndex(plan.SlotIndex)
    if not data then
        return nil
    end
    local parameters = gamePlayer:GetUnitStatParameters(data)
    for upgrade = 1, upgrades do
        local stats = UnitUtils:GetUpgradeStats(data.Asset, upgrade)
        if not stats or not isCost(stats.Cost) then
            break
        end
        local cost = UnitUtils:GetCalculatedStat("Cost", stats.Cost, parameters)
        if not isCost(cost) then
            break
        end
        total += cost
    end
    return if isCost(total) then total else nil
end

local function findPlacement(match, gamePlayer, point: Vector3, config, random, threat): PlacePlan?
    local ahead = getAheadPoint(match, threat, point)
    local map = match.MapClass:GetMap()
    for slotIndex = 1, gamePlayer.HotbarClass:GetMaxSlots() do
        local data, id = getPlacementData(gamePlayer, slotIndex)
        if not data or Information:GetAssetType(data.Asset) ~= "Unit" then
            continue
        end
        local stats = UnitUtils:GetUpgradeStats(data.Asset, 0)
        if not stats or stats.Unplaceable or stats.HitboxType == "Farm" or stats.HitboxType == "Support" then
            continue
        end
        local params = gamePlayer:GetUnitStatParameters(data)
        local range = UnitUtils:GetCalculatedStat("Range", stats.Range, params) or 0
        local damage = UnitUtils:GetCalculatedStat("Damage", stats.Damage, params) or 0
        local cost = gamePlayer:GetPlacementCost(data)
        if range <= 0 or damage <= 0 or not isCost(cost) then
            continue
        end
        local halfHeight = UnitUtils:GetUnitBoundingBoxSize(data.Asset).Y / 2
        local bestPlan, bestScore
        for _ = 1, config.PlacementAttempts do
            local cframe = AutoPlayUtils:GetRandomPlacementCFrame(
                CFrame.new(ahead),
                0,
                math.min(range * 0.75, config.PlacementSearchRadius),
                halfHeight,
                map,
                random
            )
            if (cframe.Position - point).Magnitude > range * 0.8 then
                continue
            end
            if (cframe.Position - ahead).Magnitude > range * 0.8 then
                continue
            end
            local plan: PlacePlan = {
                Kind = "Place",
                SlotIndex = slotIndex,
                Asset = data.Asset,
                AssetId = id,
                CFrame = cframe,
                Point = point,
                HalfHeight = halfHeight
            }
            if Actions.IsValid(gamePlayer, plan, true) then
                local score = (cframe.Position - ahead).Magnitude
                if not bestScore or score < bestScore then
                    bestPlan, bestScore = plan, score
                end
            end
        end
        if bestPlan then
            return bestPlan
        end
    end
end

local function findUpgrade(gamePlayer, point: Vector3): UpgradePlan?
    local best, bestCost
    for _, unit in gamePlayer.GameUnits do
        local plan = Actions.GetUpgradePlan(gamePlayer, unit, point)
        if not plan then
            continue
        end
        local cost = getCost(gamePlayer, plan)
        if cost and (not bestCost or cost < bestCost) then
            best, bestCost = plan, cost
        end
    end
    return best
end

function Actions.Choose(match, gamePlayer, point: Vector3, config, random, threat): (Plan?, string?)
    local plan = findPlacement(match, gamePlayer, point, config, random, threat) or findUpgrade(gamePlayer, point)
    return plan, if plan then nil else "NoLegalAction"
end

function Actions.GetCompletedUnit(gamePlayer, plan: Plan, existingUnits)
    -- A real server-accepted placement counts anywhere. The marker is advisory.
    if plan.Kind == "Place" then
        for _, unit in gamePlayer.GameUnits do
            if not existingUnits[unit] and Actions.IsCombatUnit(unit) then
                return unit
            end
        end
        return
    end
    local unit = gamePlayer.GameUnits[plan.UnitId]
    if unit == plan.Unit and Actions.IsCombatUnit(unit) and unit:GetUpgrade() >= plan.TargetUpgrade then
        return unit
    end
end

return Actions
