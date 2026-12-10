local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Time = require(ReplicatedStorage.Shared.Utils.Time)
local Utils = require(ReplicatedStorage.Shared.Utils)

local CrateSpawns = script:WaitForChild("CrateSpawns")

local LostShipmentEvent = {}
LostShipmentEvent.__index = LostShipmentEvent

type LostShipmentEvent = typeof(setmetatable({} :: {}, LostShipmentEvent))
export type Class = LostShipmentEvent & EventClass.Class

function LostShipmentEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, LostShipmentEvent) :: Class
    setmetatable(LostShipmentEvent, EventClass)

    return self
end

function LostShipmentEvent.OnStart(self: Class)
    EventClass.OnStart(self)

    self.ActiveMaid:GiveTask(task.spawn(function()
        while true do
            self:CheckSpawnability()
            self:SpawnCratesForPlayers()
            task.wait(2)
        end
    end))

    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        if playerClass:HasQuest(self.EventName, "LostShipment") then
            playerClass:Set({ "QuestData", self.EventName, "Quests", "LostShipment" }, nil)
        end

        -- for index = 1, 3 do local milestoneQuestName = `LostShipmentMilestones{index}`

        --  if not playerClass:HasQuest(self.EventName, milestoneQuestName) then
        --  playerClass:AddQuest(self.EventName, milestoneQuestName, "Testingg") end end
    end))

    self.ActiveMaid:GiveTask(Nodes.LOST_SHIPMENT_PICKUP_CRATE:HandleRequest(function(player: Player)
        return self:TryPickingUpCrate(player)
    end))

    self.ActiveMaid:GiveTask(Nodes.LOST_SHIPMENT_RETURN_CRATE:HandleRequest(function(player: Player)
        return self:TryReturningCrate(player)
    end))
end

function LostShipmentEvent.Request_StartQuest(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if self:ReachedCrateLimit(player) then
        playerClass:SendWarning(`You've turned in the maximum crates!`)
        return
    end

    if playerClass:HasQuest(self.EventName, "LostShipment") then
        if playerClass:IsQuestCompleted(self.EventName, "LostShipment") then
            -- Stale completed-but-unclaimed quest from before AutoClaim was added to the
            -- quest
            playerClass:RemoveQuest(self.EventName, "LostShipment")
        else
            return
        end
    end

    playerClass:SessionSet({ "LostShipmentCrateSpawned" }, nil)
    playerClass:SessionSet({ "LostShipmentActive" }, true)
    playerClass:AddQuest(self.EventName, "LostShipment", "You started the quest 'Lost Shipment'!")
end

function LostShipmentEvent.ReachedCrateLimit(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    return playerClass and playerClass:ReachedCounterTracker(self.EventName, self.EventInfo.CrateAmountPer)
end

function LostShipmentEvent.TryReturningCrate(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("ReturnCrate", 1) then
        print("returng crate deb")
        return
    end
    if not playerClass:SessionGet({ "LostShipmentActive" }) then
        return
    end

    local crate = playerClass.Maid.LostShipmentCrate
    if not crate then
        return
    end

    Nodes.LOST_SHIPMENT_CLEANUP:FireClient(player)
    crate:Destroy()
    playerClass.Maid.LostShipmentCrate = nil

    playerClass:AddCounterTracker(self.EventName, self.EventInfo.CrateInterval, 1)
    playerClass:IncrementQuestObjective("ReturnCrate", 1)
    playerClass:SessionSet({ "LostShipmentCrateSpawned" }, nil)
    playerClass:SessionSet({ "LostShipmentActive" }, false)
end

function LostShipmentEvent.SpawnCrateForPlayer(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:SessionGet({ "LostShipmentActive" }) then
        return
    end
    if self:ReachedCrateLimit(player) then
        return
    end
    if playerClass.Maid.LostShipmentCrate ~= nil then
        return
    end

    -- Spawn crate again every x time, in case it doesn't spawn for any reason..
    local crateSpawnTime = playerClass:SessionGet({ "LostShipmentCrateSpawned" })
    if crateSpawnTime and os.time() - crateSpawnTime <= 60 then
        return
    end

    playerClass:SessionSet({ "LostShipmentCrateSpawned" }, os.time())

    local spawnPoint = self:GetCrateSpawns(player, 1)[1]
    Nodes.LOST_SHIPMENT_SPAWN_CRATE:FireClient(player, spawnPoint)

    if not crateSpawnTime then
        playerClass:SendSuccess("A shipment has appeared nearby!", 5)
    end
end

function LostShipmentEvent.SpawnCratesForPlayers(self: Class)
    for player, playerClass in PlayerClasses do
        self:SpawnCrateForPlayer(player)
    end
end

function LostShipmentEvent.TryPickingUpCrate(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    if not playerClass:SessionGet({ "LostShipmentActive" }) then
        return false
    end
    if not playerClass:SessionGet({ "LostShipmentCrateSpawned" }) then
        return false
    end
    if playerClass.Maid.LostShipmentCrate ~= nil then
        return false
    end

    local character = Utils:GetValidCharacter(player)
    local torso = character and character:FindFirstChild("Torso")
    if not torso then
        return false
    end

    local crate = ReplicatedStorage.Assets.Misc.Crate:Clone()
    crate.PrimaryPart.CanCollide = false
    crate.PrimaryPart.Anchored = false
    crate:PivotTo(torso.CFrame)
    crate.Parent = character

    local joint = Instance.new("Motor6D")
    joint.Name = "Crate"
    joint.Part0 = torso
    joint.Part1 = crate.PrimaryPart
    joint.Parent = crate.PrimaryPart

    playerClass.Maid.LostShipmentCrate = crate
    playerClass.Maid:GiveTask(crate.Destroying:Once(function()
        playerClass.Maid.LostShipmentCrate = nil
        playerClass:SessionSet({ "LostShipmentCrateSpawned" }, nil)
    end))

    Nodes.LOST_SHIPMENT_CRATE_PICKED_UP:FireClient(player)
    return true
end

function LostShipmentEvent.GetCrateSpawns(self: Class, player: Player, amount: number): { CFrame }
    local now = os.time()
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return {}
    end
    local tracker = playerClass:GetCounterTracker(self.EventName)
    local crateCount = tracker and tracker.Count or 0
    local seed = (now - (now % self.EventInfo.CrateInterval)) + #player.Name + crateCount
    local random = Random.new(seed)
    local spawnPoints = table.clone(self:GetCrateSpawnPoints())

    local spawns = {}
    for i = 1, amount or 1 do
        table.insert(spawns, table.remove(spawnPoints, random:NextInteger(1, #spawnPoints)))
    end
    return spawns
end

function LostShipmentEvent.GetCrateSpawnPoints(self: Class)
    local spawns = {}
    for _, spawnPart in CrateSpawns:GetChildren() do
        table.insert(spawns, spawnPart.CFrame)
    end
    return spawns
end

-- NPC
function LostShipmentEvent.CheckSpawnability(self: Class)
    local shouldBeSpawned = self:IsWithinSpawnWindow()
    local isSpawned = self.NPC ~= nil

    if shouldBeSpawned and not isSpawned then
        self:SpawnEventNPC()
    elseif not shouldBeSpawned and isSpawned then
        self:DespawnEventNPC()
    end
end

function LostShipmentEvent.IsWithinSpawnWindow(self: Class): boolean
    local elapsed = self:GetCycleElapsed()
    return elapsed < self.EventInfo.DespawnInterval
end

function LostShipmentEvent.GetSpawnPoints(self: Class): { CFrame }
    local spawnParts = script.SpawnLocations:GetChildren()
    table.sort(spawnParts, function(a, b)
        return a.Name < b.Name
    end)

    local output = {}
    for _, part: BasePart in spawnParts do
        table.insert(output, part:GetPivot())
    end
    return output
end

function LostShipmentEvent.GetCycleSeed(self: Class): number
    local _, cycleStartTime = Time:GetRemainingTimeInInterval(self.EventInfo.SpawnInterval)
    return 67 * (cycleStartTime - Time:GetCurrentDay())
end

function LostShipmentEvent.GetCycleElapsed(self: Class): (number, number)
    local _, cycleStartTime = Time:GetRemainingTimeInInterval(self.EventInfo.SpawnInterval)
    local elapsed = os.time() - cycleStartTime
    return elapsed, cycleStartTime
end

function LostShipmentEvent.GetRandomSpawnPoint(self: Class): CFrame
    local seed = self:GetCycleSeed()
    local cframes = self:GetSpawnPoints()
    local seededRandom = Random.new(seed)
    return cframes[seededRandom:NextInteger(1, #cframes)]
end

function LostShipmentEvent.SpawnEventNPC(self: Class)
    if self.NPC then
        self.NPC:Destroy()
    end

    local npc = NPCClass.new(self.EventName, {
        Name = Information:GetAssetDisplayName(self.EventInfo.Unit),
        Gradient = self.EventInfo.Gradient,
        Unit = self.EventInfo.Unit,
        Dialogue = ReplicatedStorage.Dialogue:WaitForChild("LostShipmentNPC"),
        ExtraData = {
            Source = "LostShipment"
        }
    })
    npc:AddSubText({
        Text = self.EventInfo.DisplayName,
        Icon = Information.Images.Icons_26px.Quests
    })
    npc:SetCFrame(self:GetRandomSpawnPoint())
    npc:Initialize()
    self.NPC = npc
end

function LostShipmentEvent.DespawnEventNPC(self: Class)
    local npc = self.NPC
    if npc then
        npc:Destroy()
        self.NPC = nil
    end

    for player, playerClass in PlayerClasses do
        Nodes.LOST_SHIPMENT_CLEANUP:FireClient(player)
        playerClass.Maid.LostShipmentCrate = nil

        playerClass:SessionSet({ "LostShipmentCrateSpawned" }, nil)
        playerClass:SessionSet({ "LostShipmentActive" }, false)

        if playerClass:HasQuest(self.EventName, "LostShipment") then
            playerClass:Set({ "QuestData", self.EventName, "Quests", "LostShipment" }, nil)
        end
    end
end

return LostShipmentEvent
