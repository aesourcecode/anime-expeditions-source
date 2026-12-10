local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Commander

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- [otherEnemy] = number of Commanders currently granting Soldier. Shared across
-- Commanders.
local EffectSources = {}

local function canApply(otherEnemy): boolean
    if otherEnemy:GetTypeKey() == "Boss" then
        return false
    end
    if otherEnemy:HasModifier("Soldier", false) then
        return false
    end
    if otherEnemy:HasModifier("Commander", false) then
        return false
    end
    return true
end

local function updateEffect(otherEnemy)
    local count = EffectSources[otherEnemy]
    if count and count > 0 then
        otherEnemy:AddModifiers({ "Soldier" })
    elseif count and count <= 0 then
        otherEnemy:RemoveModifiers({ "Soldier" })
        EffectSources[otherEnemy] = nil
    end
end

local function addSource(otherEnemy)
    if not EffectSources[otherEnemy] then
        EffectSources[otherEnemy] = 0
        otherEnemy.Maid:Add(function()
            EffectSources[otherEnemy] = nil
        end)
    end
    EffectSources[otherEnemy] += 1
    updateEffect(otherEnemy)
end

local function removeSource(otherEnemy)
    if not EffectSources[otherEnemy] then
        return
    end
    EffectSources[otherEnemy] -= 1
    updateEffect(otherEnemy)
end

-- Aura: non-boss enemies entering BuffRange gain the Soldier modifier. Each grant is an
-- activation; targets already granted keep Soldier (no mid-way cancel). Suppression stops
-- new grants.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    -- Only targets THIS Commander actually granted, so a cancelled grant never decrements
    -- the shared count.
    local applied = {}

    local function release(otherEnemy)
        applied[otherEnemy] = nil
        if otherEnemy and next(otherEnemy) then
            removeSource(otherEnemy)
        end
    end

    local function releaseAll()
        for otherEnemy in table.clone(applied) do
            release(otherEnemy)
        end
    end

    modifier:WhileActive(function(activeMaid)
        -- Owned by activeMaid, which dies with the modifier (RemoveModifiers) or the
        -- enemy.
        local zone = enemy:CreateZone({
            Size = TagInfo.BuffRange,
            FollowOwner = true,
            Hidden = true
        }, activeMaid)

        -- Grants kept through a suppression, for targets that left range during it
        for otherEnemy in table.clone(applied) do
            if not next(otherEnemy) or not zone:IsInRange(otherEnemy) then
                release(otherEnemy)
            end
        end

        activeMaid:Add(zone.Entered:Connect(function(otherEnemy)
            if not otherEnemy or not next(otherEnemy) then
                return
            end
            if applied[otherEnemy] or not canApply(otherEnemy) then
                return
            end

            modifier:Try("Aura", { Target = otherEnemy }, function()
                applied[otherEnemy] = true
                addSource(otherEnemy)
            end)
        end))

        activeMaid:Add(zone.Exited:Connect(function(otherEnemy)
            if not applied[otherEnemy] then
                return
            end
            release(otherEnemy)
        end))

        zone.Maid:Add(function()
            -- Suppression keeps the grants: taking Soldier away would change its targets'
            -- max health
            if modifier:IsSuppressed() then
                return
            end
            releaseAll()
        end)
    end)

    maid:Add(releaseAll)
end
