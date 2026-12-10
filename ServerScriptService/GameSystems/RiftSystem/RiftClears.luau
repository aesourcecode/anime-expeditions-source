local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Time = require(ReplicatedStorage.Shared.Utils.Time)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local Rules = require(ReplicatedStorage.Shared.RiftRules)
local MaxClears = Rules.MaxClears

local RiftClears = {}

export type Clears = {
    HourStart: number,
    Count: number,
    InProgress: number?
}

local function GetHourStart(): number
    local _, hourStart = Time:GetRemainingTimeInInterval(Rules.ResetInterval)
    return hourStart
end

local function WriteClears(playerClass, clears: Clears)
    playerClass:ReconcileSet({ "RiftClears" }, {
        HourStart = clears.HourStart,
        Count = clears.Count,
        InProgress = clears.InProgress
    })
end

function RiftClears.Read(playerClass): Clears
    local hourStart = GetHourStart()
    local data = playerClass:Get({ "RiftClears" })
    if typeof(data) ~= "table" then
        local clears = {
            HourStart = hourStart,
            Count = 0,
            InProgress = nil
        }
        WriteClears(playerClass, clears)
        return clears
    end

    if data.HourStart ~= hourStart then
        local clears = {
            HourStart = hourStart,
            Count = 0,
            InProgress = nil
        }
        WriteClears(playerClass, clears)
        print(`{playerClass.Player.Name} rift clears reset for the new hour`)
        return clears
    end

    return {
        HourStart = data.HourStart,
        Count = data.Count or 0,
        InProgress = data.InProgress
    }
end

function RiftClears.CanEnter(playerClass): boolean
    local clears = RiftClears.Read(playerClass)
    return clears.Count < MaxClears and clears.InProgress == nil
end

function RiftClears.AtCap(playerClass): boolean
    local clears = RiftClears.Read(playerClass)
    return clears.Count >= MaxClears
end

function RiftClears.SetInProgress(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local clears = RiftClears.Read(playerClass)
    clears.InProgress = GetHourStart()
    WriteClears(playerClass, clears)
    print(`{player.Name} rift clear in progress`)
end

function RiftClears.ClearInProgress(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local clears = RiftClears.Read(playerClass)
    if clears.InProgress == nil then
        return
    end

    clears.InProgress = nil
    WriteClears(playerClass, clears)
    print(`{player.Name} rift clear in progress cleared, Count: {clears.Count}`)
end

function RiftClears.TryFinishClear(player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local clears = RiftClears.Read(playerClass)
    if clears.Count >= MaxClears then
        clears.InProgress = nil
        WriteClears(playerClass, clears)
        print(`{player.Name} is at the rift clear cap, rewards skipped`)
        return false
    end

    clears.Count += 1
    clears.InProgress = nil
    WriteClears(playerClass, clears)
    print(`{player.Name} rift clear counted, Count: {clears.Count}`)
    return true
end

function RiftClears.SetCount(player: Player, count: number): string
    if count < 0 or count > MaxClears then
        return `count must be between 0 and {MaxClears}`
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "data still loading"
    end

    local clears = RiftClears.Read(playerClass)
    clears.Count = count
    WriteClears(playerClass, clears)
    return `rift clears set to {count}`
end

function RiftClears.Describe(player: Player): string
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "data still loading"
    end

    local clears = RiftClears.Read(playerClass)
    local inProgress = if clears.InProgress ~= nil then tostring(clears.InProgress) else "nil"
    return `{player.Name} rift clears, Count: {clears.Count}, InProgress: {inProgress}`
end

return RiftClears
