local EventClass = require("../EventClass")

local WorldBoss = {}
WorldBoss.__index = WorldBoss

export type WorldBoss = typeof(setmetatable({} :: {}, WorldBoss))
export type Class = WorldBoss & EventClass.Class

function WorldBoss.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, WorldBoss) :: Class
    setmetatable(WorldBoss, EventClass)

    return self
end

function WorldBoss.OnStart(self: Class)
    EventClass.OnStart(self)

    self.ActiveMaid:GiveTask(task.spawn(function()
        while true do
            self:CheckBossAreaCycle()
            task.wait(2)
        end
    end))
end

-- Returns seconds elapsed since the start of the current 30-minute cycle
function WorldBoss.GetCycleElapsed(self: Class): number
    local now = os.time()
    local cycleLength = 30 * 60 -- 30 minutes in seconds
    local secondsIntoHour = now % 3600
    -- Cycles start at :00 and :30
    return secondsIntoHour % cycleLength
end

function WorldBoss.CheckBossAreaCycle(self: Class)
    local elapsed = self:GetCycleElapsed()

    local areaOpenTime = (self.EventInfo.SpawnInterval - self.EventInfo.DespawnInterval) * 60
    local areaCloseTime = self.EventInfo.SpawnInterval * 60

    local areaIsOpen = elapsed >= areaOpenTime and elapsed < areaCloseTime
    local shouldTeleport = elapsed >= areaCloseTime and elapsed < areaCloseTime + 3 -- small window to fire once

    if areaIsOpen then
        if not self.BossAreaOpen then
            self:OpenBossArea()
        end
    else
        if self.BossAreaOpen then
            self:CloseBossArea()
        end
    end

    -- Teleport window: fires in the ~3 seconds after close time
    if shouldTeleport and not self.TeleportFired then
        self.TeleportFired = true
        self:TeleportPlayersToBoss()
    elseif not shouldTeleport then
        self.TeleportFired = false
    end
end

function WorldBoss.OpenBossArea(self: Class)
    self.BossAreaOpen = true
    -- TODO: Open the staging area in the lobby
end

function WorldBoss.CloseBossArea(self: Class)
    self.BossAreaOpen = false
    -- TODO: Close the staging area in the lobby
end

function WorldBoss.TeleportPlayersToBoss(self: Class)
    -- TODO: Get players currently inside the staging area and teleport them Not sure how
    -- the boss logic is yet.. waiting for more info
end

return WorldBoss
