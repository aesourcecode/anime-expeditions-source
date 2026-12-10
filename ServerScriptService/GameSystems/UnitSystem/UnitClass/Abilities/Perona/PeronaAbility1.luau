local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityUses = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.AbilityUses)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local PeronaKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Perona.PeronaKit)
local UnitPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitPlacement)

--[[
Lover of Company: On activation:
- Select a spot within this unit's range to place a $PeronaSmallGhost
- $PeronaSmallGhosts have {1}% of this unit's damage and {2}% of this unit's range
- Sell a $PeronaSmallGhost to gain a use of this ability

For the purposes of this unit's mechanics:
- The range of $PeronaSmallGhosts is counted as part of this unit's range
- $PeronaSmallGhosts count as $OnePieceCategory units, but also count as this unit

Small Ghosts are sub-units ($PeronaKit.SmallGhostUnit) that attack on their own and stay
until sold, or until she's sold. Selling one gives no Yen, and its use only comes back
once the ability's cooldown has passed. The Small Ghost placed next waits out the sold
one's attack cooldown before its first attack, so selling and placing again can't skip it
(see takeGhostReadyTime). Their damage and range follow her current stats, buffs included.
At most {3} (PeronaKit.MaxSmallGhosts when the sheet has none): casting at the cap fails
and refunds the use. Placing by hand can quick place: each Small Ghost after the first
spends another use (see placeSmallGhosts). Auto-use places one on the valid spot in range
that adds the most path her range (Small Ghosts included) doesn't reach yet, so they
spread out; it waits while no path is left uncovered (see findAutoSpot)
]]

local Ability = {}

-- Auto-use: studs between path samples, and candidate spots per Small Ghost radius
local PATH_SAMPLE_SPACING = 1
local SPOTS_PER_GHOST_RADIUS = 4
-- How far above and below her the ground under a spot is searched for
local GROUND_SEARCH_HEIGHT = 50

-- Points along every open path, PATH_SAMPLE_SPACING apart, within `reach` of her that
-- neither she nor her Small Ghosts cover yet. Stops once it has `limit` of them
local function getUncoveredPath(unit: UnitClass.Class, reach: number, limit: number?): { Vector3 }
    local origin = unit:GetCFrame().Position
    local points = {}

    for _, waypoints in unit.MapClass:GetPaths() or {} do
        for index = 2, #waypoints do
            local from, to = waypoints[index - 1], waypoints[index]
            local steps = math.max(math.ceil((to - from).Magnitude / PATH_SAMPLE_SPACING), 1)

            for step = 0, steps - 1 do
                local point = from:Lerp(to, step / steps)
                if GeneralUtils:GetMagnitude(point, origin, true) > reach then
                    continue
                end
                if PeronaKit.IsPositionInRange(unit, CFrame.new(point)) then
                    continue
                end
                table.insert(points, point)
                if limit and #points >= limit then
                    return points
                end
            end
        end
    end
    return points
end

-- A Small Ghost's range in studs, from her current Range
local function getGhostRadius(unit: UnitClass.Class, ghostRange: number): number
    return (unit:GetStat("Range") or 0) * ghostRange
end

-- `position` dropped onto the ground under it, facing her way, if a Small Ghost can be
-- placed there (the same check as placing one by hand, which previews and checks a Small
-- Ghost too)
local function getGroundPlacement(unit: UnitClass.Class, position: Vector3, rayParams: RaycastParams): CFrame?
    local unitCFrame = unit:GetCFrame()
    local result = workspace:Raycast(
        Vector3.new(position.X, unitCFrame.Y + GROUND_SEARCH_HEIGHT, position.Z),
        Vector3.new(0, -GROUND_SEARCH_HEIGHT * 2, 0),
        rayParams
    )
    if not result then
        return
    end

    -- Unit CFrames sit at the center of their bounding box
    local size = UnitUtils:GetUnitBoundingBoxSize(PeronaKit.SmallGhostUnit)
    local cframe = CFrame.new(position.X, result.Position.Y + size.Y / 2, position.Z) * unitCFrame.Rotation

    if
        not UnitUtils:IsPlacementAllowed(PeronaKit.SmallGhostUnit, cframe, {
            GameID = unit:GetGameID(),
            MapID = unit:GetMapID()
        })
    then
        return
    end
    return cframe
end

-- Auto-use: scores a grid of spots over her range by the uncovered path a Small Ghost
-- there would add, then takes the best one it can actually be placed on. Spots that add
-- none are never picked
local function findAutoSpot(unit: UnitClass.Class, ghostRange: number): CFrame?
    local unitCFrame = unit:GetCFrame()
    if not unitCFrame then
        return
    end

    local origin = unitCFrame.Position
    local range = unit:GetStat("Range") or 0
    local ghostRadius = getGhostRadius(unit, ghostRange)
    if ghostRadius <= 0 then
        return
    end

    -- A Small Ghost at the edge of her range still reaches a ghost's range past it
    local pathPoints = getUncoveredPath(unit, range + ghostRadius)
    if #pathPoints == 0 then
        return
    end

    local spots = {}
    local spacing = ghostRadius / SPOTS_PER_GHOST_RADIUS
    local steps = math.floor(range / spacing)

    for x = -steps, steps do
        for z = -steps, steps do
            local position = origin + Vector3.new(x * spacing, 0, z * spacing)
            if GeneralUtils:GetMagnitude(position, origin, true) > range then
                continue
            end

            local path = 0
            for _, point in pathPoints do
                if GeneralUtils:GetMagnitude(position, point, true) <= ghostRadius then
                    path += 1
                end
            end
            if path == 0 then
                continue
            end

            table.insert(spots, { Position = position, Path = path })
        end
    end

    table.sort(spots, function(a, b)
        return a.Path > b.Path
    end)

    -- Best first, since the placement check is the expensive part
    local rayParams = RaycastParams.new()
    rayParams.ExcludeInstances = UnitUtils:GetRaycastIgnoreList()
    for _, spot in spots do
        local cframe = getGroundPlacement(unit, spot.Position, rayParams)
        if cframe then
            return cframe
        end
    end
end

-- When each sold Small Ghost's next attack was due (match time). A new Small Ghost takes
-- over the latest one still ahead and holds its first attack until then, so selling and
-- placing again can't skip a Small Ghost's attack cooldown
local function takeGhostReadyTime(unit: UnitClass.Class): number?
    local readyTimes = unit.SmallGhostReadyTimes
    if not readyTimes then
        return
    end

    local now = unit.MatchTimeManager.Time
    local latestIndex = nil
    for index = #readyTimes, 1, -1 do
        if readyTimes[index] <= now then
            table.remove(readyTimes, index)
        elseif not latestIndex or readyTimes[index] > readyTimes[latestIndex] then
            latestIndex = index
        end
    end
    return latestIndex and table.remove(readyTimes, latestIndex)
end

local function spawnSmallGhost(
    unit: UnitClass.Class,
    cframe: CFrame,
    ghostDamage: number,
    ghostRange: number,
    abilityName: string
): UnitClass.Class?
    local readyTime = takeGhostReadyTime(unit)

    local ghost = PassiveUtils:SpawnClone(unit, {
        UnitName = PeronaKit.SmallGhostUnit,
        CFrame = cframe,
        Unupgradeable = true,
        SelectedOnPlacement = false,
        DisablePlacementSound = true,
        SkinDisabled = true,
        AccessoryDisabled = true,
        -- Stays where it was placed instead of following her
        CanRoam = true,
        CanRelocate = false,
        CanNeverRelocate = true,
        IsSubUnit = true,
        PassivesDisabled = true,
        AbilitiesDisabled = true
    })
    if not ghost then
        -- Not used up: the next Small Ghost takes it instead
        if readyTime then
            table.insert(unit.SmallGhostReadyTimes, readyTime)
        end
        return
    end

    -- Its attack loop only runs from the next frame, so pausing here holds even its first
    -- attack
    if readyTime then
        ghost:PauseAttackLoop()
        ghost.Maid:Add(ghost.TimeManager:Delay(readyTime - unit.MatchTimeManager.Time, function()
            if not next(ghost) then
                return
            end
            ghost:ResumeAttackLoop()
        end))
    end

    -- Sold for a use of this ability, not Yen
    ghost.Replica:Set({ "SellValue" }, 0)

    -- Checked on every hit, so its attacks count as a One Piece unit's for $Gloom
    ghost:AddTag(PeronaKit.OnePieceTag)

    -- The ghost's GetDamage adds its own element / archetype bonuses on top of its Damage
    -- stat, so that's divided out for it to land on exactly {1}% of this unit's damage
    local function updateGhostStats()
        if not ghost or not next(ghost) then
            return
        end
        if not unit or not next(unit) then
            return
        end

        local ghostBonusMultiplier = ghost:GetDamage(1)
        if ghostBonusMultiplier <= 0 then
            ghostBonusMultiplier = 1
        end

        ghost:SetOverridedStats({
            Damage = unit:GetDamage() * ghostDamage / ghostBonusMultiplier,
            Range = unit:GetStat("Range") * ghostRange
        })
    end

    updateGhostStats()
    ghost:HideTraitAura()

    ghost.Maid:Add(unit.Upgraded:Connect(updateGhostStats))
    ghost.Maid:Add(unit.StatsChanged:Connect(updateGhostStats))

    -- The clone is in her Maid, so selling her removes it
    local ghosts = unit.SmallGhosts
    table.insert(ghosts, ghost)
    ghost.Destroying:Once(function()
        PassiveUtils:RemoveFromArray(ghosts, ghost)

        -- Sold (or otherwise removed) while she's still placed: she gets the use back
        -- once the ability's cooldown has passed, so a new Small Ghost can't attack
        -- straight away
        if not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
            return
        end

        -- Its next attack, for the Small Ghost that replaces it (it hasn't attacked yet:
        -- no cooldown to keep)
        if ghost.LastAttackTime > 0 then
            -- Time left on its own clock, stored as match time
            local remaining = ghost.LastAttackTime + (ghost:GetStat("SPA") or 0) - ghost.TimeManager.Time
            if remaining > 0 then
                unit.SmallGhostReadyTimes = unit.SmallGhostReadyTimes or {}
                table.insert(unit.SmallGhostReadyTimes, unit.MatchTimeManager.Time + remaining)
            end
        end

        local abilityInfo = Information.Abilities:GetInfo(abilityName) or {}
        unit.Maid:Add(unit.TimeManager:Delay(abilityInfo.Cooldown or 0, function()
            if not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
                return
            end
            unit:RestoreAbilityUses(abilityName, 1)
        end))
    end)

    return ghost
end

-- Placing by hand. Quick placing keeps the input open: the first Small Ghost is this
-- activation's use and each one after it spends another, until the uses or the cap run
-- out. Yields until placing ends, then returns how many were placed and, if none were,
-- why
local function placeSmallGhosts(
    unit: UnitClass.Class,
    parameters: {},
    abilityMaid: Maid.Class,
    ghostDamage: number,
    ghostRange: number,
    maxGhosts: number
): (number, string?)
    local abilityName = parameters.Ability or script.Name
    local placed = 0
    local pending = 0
    local inputEnded = false
    local failReason = nil
    local thread = coroutine.running()

    -- Previewed and checked as a Small Ghost, within her range
    local placementInput = UnitPlacementClass.new({
        Title = AbilityUtils:GetTitle(parameters) or "Unit Placement",
        Player = unit:GetOwner(),
        GameClass = unit.GameClass,
        Timeout = 30,
        UnitClass = unit,
        RestrictRange = true,
        QuickPlacementAllowed = true,
        PlacedUnitName = PeronaKit.SmallGhostUnit,
        PlacedUnitRange = (unit:GetStat("Range") or 0) * ghostRange
    } :: UnitPlacementClass.Parameters)
    abilityMaid:GiveTask(placementInput :: {})

    -- Placing ends once the input is gone and no Small Ghost is still spawning
    local function tryResume()
        if inputEnded and pending == 0 and coroutine.status(thread) == "suspended" then
            task.spawn(thread)
        end
    end

    local function stopPlacing()
        if next(placementInput) then
            placementInput:Destroy()
        end
    end

    local function canPlaceMore(): boolean
        if #unit.SmallGhosts + pending >= maxGhosts then
            return false
        end
        local remainingUses = unit:GetAbilityUses(abilityName)
        return remainingUses == nil or remainingUses > 0
    end

    placementInput:OnResponse(function(ghostCFrame: CFrame?)
        -- Canceled: the input ends itself
        if not ghostCFrame then
            return
        end
        if not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
            return
        end

        if #unit.SmallGhosts + pending >= maxGhosts then
            failReason = "Max Small Ghosts active!"
            unit.PlayerClass:SendWarning(failReason)
            stopPlacing()
            return
        end

        local isExtra = placed + pending > 0
        if isExtra and not AbilityUses.Consume(unit, abilityName) then
            stopPlacing()
            return
        end

        pending += 1
        local ghost = spawnSmallGhost(unit, ghostCFrame, ghostDamage, ghostRange, abilityName)
        pending -= 1

        if ghost then
            placed += 1
            if not canPlaceMore() then
                stopPlacing()
            end
        else
            failReason = "Unable to place a Small Ghost here!"
            if isExtra then
                unit:RestoreAbilityUses(abilityName, 1)
            end
        end
        tryResume()
    end)

    placementInput.Maid:GiveTask(function()
        inputEnded = true
        tryResume()
    end)

    coroutine.yield()

    if placed == 0 then
        return 0, failReason or "Placement canceled!"
    end
    return placed, nil
end

-- No enemies needed, so Small Ghosts go out before they arrive. Waits while every path in
-- reach is covered already (a spot that adds some but can't be placed on fails in Start,
-- refunding the use)
function Ability.CanAutoUse(unit: UnitClass.Class, parameters: {}): boolean
    local parameters = parameters or {}
    local ghostRange = parameters[2] and parameters[2] / 100 or 0.6
    local maxGhosts = parameters[3] or PeronaKit.MaxSmallGhosts
    if #PeronaKit.GetSmallGhosts(unit) >= maxGhosts then
        return false
    end
    if not unit:GetCFrame() then
        return false
    end

    local ghostRadius = getGhostRadius(unit, ghostRange)
    if ghostRadius <= 0 then
        return false
    end

    local range = unit:GetStat("Range") or 0
    return #getUncoveredPath(unit, range + ghostRadius, 1) > 0
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local parameters = parameters or {}
    local ghostDamage = parameters[1] and parameters[1] / 100 or 0.3
    local ghostRange = parameters[2] and parameters[2] / 100 or 0.6
    local maxGhosts = parameters[3] or PeronaKit.MaxSmallGhosts

    unit.SmallGhosts = unit.SmallGhosts or {}
    -- A string result refunds the use and removes the cooldown
    if #unit.SmallGhosts >= maxGhosts then
        return "Max Small Ghosts active!"
    end

    if not parameters.AutoUsed then
        -- Held while spots are picked, so the cooldown starts once placing ends
        local originalCooldown = cooldown:GetDuration()
        cooldown:SetDuration(999_999)

        local placed, failReason = placeSmallGhosts(unit, parameters, abilityMaid, ghostDamage, ghostRange, maxGhosts)
        if placed == 0 then
            return failReason
        end

        cooldown:ResetStartTime()
        cooldown:SetDuration(originalCooldown)
        return
    end

    local ghostCFrame = findAutoSpot(unit, ghostRange)
    if not ghostCFrame then
        return "No spot to place a Small Ghost!"
    end

    if not spawnSmallGhost(unit, ghostCFrame, ghostDamage, ghostRange, parameters.Ability or script.Name) then
        return "Unable to place a Small Ghost here!"
    end
end

return Ability
