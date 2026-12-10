local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Time = require(ReplicatedStorage.Shared.Utils.Time)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local RiftClass = require(game.ServerScriptService.GameSystems.RiftSystem.RiftClass)
local EventClass = require(script.Parent.Parent.EventClass)

local RiftAlertMessage = "Rifts have appeared all across the lobby! Find them before they disappear!"
local RiftAlertLifetime = 10
local RiftAlertInterval = 60 * 3
local GuaranteedSpawnCount = 2
local MinimumExtraSpawnCount = 3
local MaximumExtraSpawnCount = 4

local StarrkRift = {}
StarrkRift.__index = StarrkRift

export type Class =
    typeof(setmetatable(
        {} :: {
            Rifts: { [string]: RiftClass.Class },
            ForcedOpen: boolean?,
            ForcedClosed: boolean?,
            SelectedSpawnNames: { [string]: boolean }?,
            SelectedSpawnCycle: number?,
            WarnedMissingSpawns: boolean?,
            AlertLoopStarted: boolean?
        },
        StarrkRift
    ))
    & EventClass.Class

function StarrkRift.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, StarrkRift) :: Class
    setmetatable(StarrkRift, EventClass)
    self.Rifts = {}
    return self
end

function StarrkRift.OnStart(self: Class)
    if self.AlertLoopStarted then
        return
    end
    self.AlertLoopStarted = true
    self.ActiveMaid:GiveTask(function()
        self.AlertLoopStarted = nil
    end)

    self.ActiveMaid:GiveTask(task.spawn(function()
        while true do
            self:SpawnRifts()
            task.wait(2)
        end
    end))

    local lastAlertTime = 0
    local revealKey = self.EventInfo.TutorialReveal

    local function canAlert()
        local now = os.time()
        local alertCooldown = 20
        return now - lastAlertTime >= alertCooldown
    end

    -- Players who can't see lobby rifts yet aren't told about them either.
    local function alert(player: Player)
        if RiftClass.IsRevealedFor(revealKey, player) then
            Nodes.CLIENT_SUCCESS:FireClient(player, RiftAlertMessage, RiftAlertLifetime)
        end
    end

    self.ActiveMaid:GiveTask(task.spawn(function()
        while true do
            if self:CheckSpawnability() then
                if canAlert() then
                    for _, player in Players:GetPlayers() do
                        alert(player)
                    end
                    lastAlertTime = os.time()
                end
                task.wait(RiftAlertInterval)
            else
                task.wait(2)
            end
        end
    end))

    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player)
        task.delay(5, function()
            if not self:CheckSpawnability() then
                return
            end
            if canAlert() then
                alert(player)
                lastAlertTime = os.time()
            end
        end)
    end))
end

function StarrkRift.GetCycleElapsed(self: Class): (number, number)
    local _, cycleStartTime = Time:GetRemainingTimeInInterval(self.EventInfo.SpawnInterval)
    local elapsed = os.time() - cycleStartTime
    return elapsed, cycleStartTime
end

function StarrkRift.IsWithinSpawnWindow(self: Class): boolean
    local elapsed = self:GetCycleElapsed()
    return elapsed < self.EventInfo.ActiveDuration
end

function StarrkRift.ShouldAcceptPlayers(self: Class): boolean
    if self.ForcedClosed then
        return false
    end
    if self.ForcedOpen then
        return true
    end
    return self:IsWithinSpawnWindow()
end

function StarrkRift.GetQueueData(self: Class, hostUserId: number?): {}
    return {
        Gamemode = "Rift",
        MapName = "StarrkRift",
        ActName = "Act 1",
        Difficulty = "Hard",
        HostUserId = hostUserId
    }
end

function StarrkRift.GetSpawnPoints(self: Class): { { Name: string, CFrame: CFrame } }
    local spawnParts = script.SpawnLocations:GetChildren()
    table.sort(spawnParts, function(a, b)
        local aNumber, bNumber = tonumber(a.Name), tonumber(b.Name)
        if aNumber and bNumber and aNumber ~= bNumber then
            return aNumber < bNumber
        end
        return a.Name < b.Name
    end)

    local spawnPoints = {}
    for _, spawnPart in spawnParts do
        if not spawnPart:IsA("BasePart") then
            continue
        end
        table.insert(spawnPoints, {
            Name = spawnPart.Name,
            CFrame = spawnPart:GetPivot()
        })
    end
    return spawnPoints
end

function StarrkRift.SelectSpawnPoints(self: Class, spawnPoints: { { Name: string, CFrame: CFrame } })
    local selectedNames = {}
    local extraPoints = {}

    for index, spawnPoint in spawnPoints do
        if index <= GuaranteedSpawnCount then
            selectedNames[spawnPoint.Name] = true
        else
            table.insert(extraPoints, spawnPoint)
        end
    end

    local extraCount = math.min(#extraPoints, math.random(MinimumExtraSpawnCount, MaximumExtraSpawnCount))
    for _ = 1, extraCount do
        local index = math.random(1, #extraPoints)
        local spawnPoint = table.remove(extraPoints, index)
        selectedNames[spawnPoint.Name] = true
    end
    self.SelectedSpawnNames = selectedNames
end

function StarrkRift.SpawnRift(self: Class, spawnName: string, spawnCFrame: CFrame)
    local existingRift = self.Rifts[spawnName]
    if existingRift and existingRift.Replica then
        return
    end

    if not AssetLoader:GetAsset("StarrkRift", nil, "Rift") then
        warn(`no rift model named StarrkRift`)
    end

    local eventInfo = self.EventInfo
    local rift = RiftClass.new({
        RiftName = "StarrkRift",
        SpawnCFrame = spawnCFrame,
        AppearOnSpawn = true,
        MaxPlayers = eventInfo.FullPartyCount,
        QueueData = self:GetQueueData(nil),
        StartDuration = eventInfo.StartDuration,
        FullPartyStartDuration = eventInfo.FullPartyStartDuration,
        FullPartyCount = eventInfo.FullPartyCount,
        ActionText = "Join Rift",
        TutorialReveal = eventInfo.TutorialReveal
    })
    self.Rifts[spawnName] = rift
    rift.OnDestroyed = function()
        if self.Rifts[spawnName] ~= rift then
            return
        end
        self.Rifts[spawnName] = nil
        self:SpawnRifts()
    end
end

function StarrkRift.CheckSpawnability(self: Class): boolean
    if not self:ShouldAcceptPlayers() then
        return false
    end
    return #self:GetSpawnPoints() > 0
end

function StarrkRift.SpawnRifts(self: Class)
    if self.ForcedClosed and not self.ForcedOpen and not self:IsWithinSpawnWindow() then
        self.ForcedClosed = nil
    end

    for spawnName, rift in self.Rifts do
        if not rift.Replica then
            self.Rifts[spawnName] = nil
        end
    end

    local canSpawn = self:CheckSpawnability()

    if self:ShouldAcceptPlayers() and #self:GetSpawnPoints() == 0 then
        if not self.WarnedMissingSpawns then
            self.WarnedMissingSpawns = true
            warn(`SpawnLocations has no parts`)
        end
    else
        self.WarnedMissingSpawns = nil
    end

    local spawnPoints = self:GetSpawnPoints()
    if canSpawn then
        local _, cycleStartTime = self:GetCycleElapsed()
        if not self.SelectedSpawnNames or self.SelectedSpawnCycle ~= cycleStartTime then
            self:SelectSpawnPoints(spawnPoints)
            self.SelectedSpawnCycle = cycleStartTime
        end
    else
        self.SelectedSpawnNames = nil
        self.SelectedSpawnCycle = nil
    end

    local selectedNames = self.SelectedSpawnNames or {}
    for _, spawnPoint in spawnPoints do
        local rift = self.Rifts[spawnPoint.Name]
        local isSelected = canSpawn and selectedNames[spawnPoint.Name] == true
        if isSelected and (not rift or not rift.Replica) then
            self:SpawnRift(spawnPoint.Name, spawnPoint.CFrame)
        elseif rift and rift.Replica then
            rift:SetActive(isSelected)
        end
    end
end

function StarrkRift.ForceWindow(self: Class, isOpen: boolean)
    self.ForcedOpen = isOpen
    self.ForcedClosed = not isOpen
    self:SpawnRifts()
end

function StarrkRift.SetStartTimer(self: Class, seconds: number): boolean
    local updated = false
    for _, rift in self.Rifts do
        if rift.SetStartTimer then
            rift:SetStartTimer(seconds)
            updated = true
        end
    end
    return updated
end

return StarrkRift
