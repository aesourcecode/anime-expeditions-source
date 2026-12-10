local ServerScriptService = game:GetService("ServerScriptService")

local MaidClass = require("@packages/Maid")
local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every BurrowInterval seconds, burrows (untargetable + frozen) for BurrowDuration.
-- Reference migration onto ModifierClass: the burrow is an activation, so it can be
-- gated. Suppression ends a burrow in progress; ticks while suppressed are skipped.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local DURATION: number = modifier.Data.BurrowDuration
    local INTERVAL: number = modifier.Data.BurrowInterval

    local timeManager = enemy.TimeManager
    local lastTick = -1
    local skippedFirst = false

    -- Pause's timer threads for the burrow in progress
    local burrow: { Untargetable: thread?, Freeze: thread? }? = nil

    local function getCurrentTick(): number
        return math.floor(timeManager.Time / (INTERVAL + DURATION))
    end

    -- A thread still in its enemy.Maid slot and not finished: nothing has replaced or
    -- ended it since
    local function isRunning(slot: string, burrowThread: thread?): boolean
        return burrowThread ~= nil and enemy.Maid[slot] == burrowThread and coroutine.status(burrowThread) ~= "dead"
    end

    local function endBurrow()
        local current = burrow
        burrow = nil
        if not current or not next(enemy) or not enemy.Alive then
            return
        end

        if isRunning("UntargetableThread", current.Untargetable) and enemy:IsUntargetableByModifier() then
            enemy:MakeTargetable()
        end
        if isRunning("FreezeThread", current.Freeze) then
            enemy:Unfreeze()
        end
    end

    -- Only suppression cuts it short; a burrow outlives its modifier being removed, as
    -- before
    modifier:WhileActive(function(activeMaid)
        activeMaid:Add(function()
            if modifier:IsSuppressed() then
                endBurrow()
            end
        end)
    end)

    maid:Add(task.spawn(function()
        while task.wait(0.1) do
            if not enemy or not next(enemy) then
                break
            end

            local newTick = getCurrentTick()

            -- Already burrowed (or otherwise untargetable): don't queue another burrow.
            if enemy:IsUntargetable() then
                lastTick = newTick
                continue
            end

            if newTick <= lastTick then
                continue
            end

            -- Skip the very first window so enemies don't burrow on spawn.
            if not skippedFirst then
                skippedFirst = true
                lastTick = newTick
                continue
            end

            -- Suppressed: this window is skipped, not saved for the release.
            if modifier:IsSuppressed() then
                lastTick = newTick
                continue
            end

            -- A cancelled attempt leaves lastTick alone, so we retry on the next poll
            -- until the window passes or the gate (e.g. AizenPassive3) lets it through.
            modifier:Try("Interval", { Tick = newTick }, function()
                enemy:Pause(DURATION, true)
                burrow = {
                    Untargetable = enemy.Maid.UntargetableThread,
                    Freeze = enemy.Maid.FreezeThread
                }
                enemy.Replica:FireAllClients("vfx", "Burrow", { Duration = DURATION })
                lastTick = getCurrentTick()
            end)
        end
    end))
end
