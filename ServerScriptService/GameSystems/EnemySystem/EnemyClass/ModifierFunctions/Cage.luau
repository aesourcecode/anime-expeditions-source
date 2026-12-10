local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local TagInfo = Information.EnemyModifiers.List.Cage

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local MAX_CAGES = TagInfo.MaxCages or 1

-- [gameId] = number of active cages
local ActiveCages = {}

local function getCageTarget(gameId: string): any?
    local eligible = {}

    for _, unit in Nodes.GET_ALL_UNITS:InvokeSelf(gameId) do
        if not unit or not next(unit) or unit.IsDestroying then
            continue
        end
        if unit:GetGameID() ~= gameId then
            continue
        end
        if unit:IsFarm() then
            continue
        end
        if unit:GetAttribute("StatusEffectImmune") then
            continue
        end
        if unit:GetAttribute("Caged") then
            continue
        end
        table.insert(eligible, unit)
    end

    if #eligible > 1 then
        table.sort(eligible, function(a, b)
            return (a:GetStat("Damage") or 100) > (b:GetStat("Damage") or 100)
        end)
    end

    return eligible[1]
end

-- Cages the highest-damage eligible unit (disables attacks, passives, abilities). Caging
-- is an activation; if cancelled it retries on the next unit added/removed, as before.
-- Suppression frees the caged unit; on release it cages again (picked the same way, as a
-- new activation).
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local gameClass = enemy.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    local gameId = enemy:GetGameID()
    local cageMaid = MaidClass.new()
    maid:Add(cageMaid)

    local selectedUnit = nil

    local ownsCage = false
    local function uncage(unit)
        if not ownsCage then
            return
        end
        ownsCage = false
        ActiveCages[gameId] = math.max(0, (ActiveCages[gameId] or 1) - 1)
        if not unit or not next(unit) or unit.IsDestroying then
            return
        end
        unit:SetAttribute("Caged", nil)
        unit:SetPassivesDisabled(false)
        unit:SetAbilitiesDisabled(false)
        unit:ResumeAttackLoop()
    end

    local function cage(unit)
        if not unit or not next(unit) or unit.IsDestroying then
            return
        end
        if unit:GetAttribute("Caged") then
            return
        end

        cageMaid:DoCleaning()
        ActiveCages[gameId] = (ActiveCages[gameId] or 0) + 1
        ownsCage = true

        unit:SetAttribute("Caged", true)
        unit:SetPassivesDisabled(true)
        unit:SetAbilitiesDisabled(true)
        unit:PauseAttackLoop()

        cageMaid:Add(unit.Destroying:Once(function()
            uncage(unit)
        end))
        cageMaid:Add(function()
            uncage(unit)
        end)
    end

    local function tryFindAndCage()
        if selectedUnit and next(selectedUnit) then
            return
        end
        if (ActiveCages[gameId] or 0) >= MAX_CAGES then
            return
        end

        local target = getCageTarget(gameId)
        if not target then
            return
        end

        modifier:Try("Cage", { Target = target }, function()
            selectedUnit = target
            cage(target)
        end)
    end

    modifier:WhileActive(function(activeMaid)
        tryFindAndCage()

        activeMaid:Add(gameClass.UnitAdded:Connect(function()
            tryFindAndCage()
        end))

        activeMaid:Add(gameClass.UnitRemoved:Connect(function(unit)
            if selectedUnit then
                if selectedUnit ~= unit then
                    return
                end
                selectedUnit = nil
                cageMaid:DoCleaning()
            end
            tryFindAndCage()
        end))

        activeMaid:Add(function()
            selectedUnit = nil
            cageMaid:DoCleaning()
        end)
    end)
end
