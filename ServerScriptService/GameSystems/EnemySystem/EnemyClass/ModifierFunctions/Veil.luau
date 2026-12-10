local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Veil

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- [otherEnemy] = number of Veils currently shrouding it. Shared across Veils.
local VeilSources = {}

local function canApply(otherEnemy): boolean
    return not otherEnemy:HasModifier("Veil", false)
end

local function updateTargetable(otherEnemy)
    local count = VeilSources[otherEnemy]
    if count and count > 0 then
        otherEnemy:MakeUntargetable(nil, true)
    elseif count and count <= 0 then
        -- Untargetable from something else (a boss mechanic) isn't Veil's to lift
        if otherEnemy:IsUntargetableByModifier() then
            otherEnemy:MakeTargetable()
        end
        VeilSources[otherEnemy] = nil
    end
end

local function addSource(otherEnemy)
    if not VeilSources[otherEnemy] then
        VeilSources[otherEnemy] = 0
        otherEnemy.Maid:Add(function()
            VeilSources[otherEnemy] = nil
        end)
    end
    VeilSources[otherEnemy] += 1
    updateTargetable(otherEnemy)
end

local function removeSource(otherEnemy)
    if not VeilSources[otherEnemy] then
        return
    end
    VeilSources[otherEnemy] -= 1
    updateTargetable(otherEnemy)
end

-- Gains overhealth on spawn (not gated, never re-granted). While it lasts, enemies
-- entering Range become untargetable; each shroud is an activation, and suppression lifts
-- every shroud. When overhealth hits 0 the modifier removes itself.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:WhileActive(function(activeMaid)
        -- Owned by activeMaid, which dies with the modifier (RemoveModifiers) or the
        -- enemy.
        local zone = enemy:CreateZone({
            Size = TagInfo.Range,
            FollowOwner = true,
            Hidden = true
        }, activeMaid)

        local applied = {}

        activeMaid:Add(zone.Entered:Connect(function(otherEnemy)
            if not otherEnemy or not next(otherEnemy) then
                return
            end
            if not canApply(otherEnemy) then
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
            applied[otherEnemy] = nil
            removeSource(otherEnemy)
        end))

        zone.Maid:Add(function()
            for otherEnemy in applied do
                if otherEnemy and next(otherEnemy) then
                    removeSource(otherEnemy)
                end
            end
            table.clear(applied)
        end)
    end)

    enemy:SetOverhealth(enemy:GetMaxHealth() * (TagInfo.OverhealthPercent / 100))

    maid:Add(enemy.OverhealthChanged:Connect(function(newOverhealth)
        if newOverhealth > 0 then
            return
        end
        -- Removing the modifier destroys this maid, which destroys the zone and releases
        -- every shroud.
        enemy:RemoveModifiers({ "Veil" })
    end))
end
