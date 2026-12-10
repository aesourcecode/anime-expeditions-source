local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SessionRewards = require(ReplicatedStorage.Shared.SessionRewards)

local SessionRewardTracker = {}
SessionRewardTracker.__index = SessionRewardTracker

local FLUSH_INTERVAL = 0.25

export type Class = typeof(setmetatable(
    {} :: {
        Replica: any,
        Entries: { [string]: SessionRewards.Entry },
        Dirty: { [string]: boolean },
        Pending: thread?,
        Restored: boolean,
        Destroyed: boolean
    },
    SessionRewardTracker
))

function SessionRewardTracker.new(replica): Class
    return setmetatable({
        Replica = replica,
        Entries = {},
        Dirty = {},
        Pending = nil,
        Restored = false,
        Destroyed = false
    }, SessionRewardTracker)
end

function SessionRewardTracker.Flush(self: Class)
    if self.Destroyed or not next(self.Dirty) then
        return
    end

    local updates = {}
    for key in self.Dirty do
        -- Replica records must never alias the authoritative accumulator.
        updates[key] = table.clone(self.Entries[key])
    end
    table.clear(self.Dirty)
    self.Replica:SetValues({ "SessionRewards" }, updates)
end

function SessionRewardTracker.Add(self: Class, data: any)
    if self.Destroyed then
        return
    end

    local entry = SessionRewards.Normalize(data)
    if not entry then
        return
    end

    local key = SessionRewards.Key(entry.Asset, entry.Shiny)
    local current = self.Entries[key]
    if current then
        local total = current.Amount + entry.Amount
        if total == math.huge then
            return
        end
        current.Amount = total
    else
        self.Entries[key] = entry
    end
    self.Dirty[key] = true

    -- No polling loop, and one network update for a burst of rewards.
    if not self.Pending then
        self.Pending = task.delay(FLUSH_INTERVAL, function()
            self.Pending = nil
            self:Flush()
        end)
    end
end

function SessionRewardTracker.AddEntries(self: Class, entries: { any })
    for _, entry in entries do
        self:Add(entry)
    end
end

function SessionRewardTracker.Snapshot(self: Class): SessionRewards.Snapshot
    local entries = {}
    for _, entry in self.Entries do
        table.insert(entries, table.clone(entry))
    end
    -- Includes grants awaiting replication; teleport never waits for the UI batch.
    return {
        Version = 1,
        Entries = entries
    }
end

function SessionRewardTracker.Restore(self: Class, snapshot: any)
    if self.Destroyed or self.Restored then
        return
    end
    if type(snapshot) ~= "table" or snapshot.Version ~= 1 or type(snapshot.Entries) ~= "table" then
        return
    end

    -- Existing-server auto rejoin can deliver the same player payload repeatedly. Merge
    -- once so rewards granted during arrival are also retained.
    self.Restored = true
    self:AddEntries(snapshot.Entries)
    self:Flush()
end

function SessionRewardTracker.Destroy(self: Class)
    self.Destroyed = true
    if self.Pending then
        task.cancel(self.Pending)
        self.Pending = nil
    end
    table.clear(self.Entries)
    table.clear(self.Dirty)
end

return SessionRewardTracker
