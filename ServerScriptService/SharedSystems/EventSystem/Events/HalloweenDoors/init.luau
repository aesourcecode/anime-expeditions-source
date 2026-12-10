local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local EventClass = require(script.Parent.Parent.EventClass)

-- Trick banner countdown in NotificationSystem.ServerTrickOrTreat; the trick teleport
-- waits at least this long
local TrickNoticeDuration = 4

type DoorEntry = {
    Model: Model,
    BusyUntilMillis: number
}

local HalloweenDoors = {}
HalloweenDoors.__index = HalloweenDoors

export type Class =
    typeof(setmetatable(
        {} :: {
            WarnedMissingSpawns: boolean?,
            Doors: { [string]: DoorEntry }?
        },
        HalloweenDoors
    ))
    & EventClass.Class

function HalloweenDoors.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, HalloweenDoors) :: Class
    setmetatable(HalloweenDoors, EventClass)
    self.Doors = {}
    return self
end

function HalloweenDoors.CollectSpawnPoints(self: Class, folder: Instance?): { { Name: string, CFrame: CFrame } }
    local spawnPoints = {}
    if not folder then
        return spawnPoints
    end

    for _, spawnInstance in folder:GetChildren() do
        if not (spawnInstance:IsA("Model") or spawnInstance:IsA("BasePart")) then
            continue
        end
        table.insert(spawnPoints, {
            Name = spawnInstance.Name,
            CFrame = spawnInstance:GetPivot()
        })
    end
    return spawnPoints
end

-- AlwaysSpawns all spawn; RandomSpawn children each roll RandomSpawnChance.
function HalloweenDoors.GetSpawnPoints(self: Class): { { Name: string, CFrame: CFrame } }
    local spawnLocations = script:FindFirstChild("SpawnLocations")
    if not spawnLocations then
        return {}
    end

    local spawnPoints = self:CollectSpawnPoints(spawnLocations:FindFirstChild("AlwaysSpawns"))
    local randomChance = self.EventInfo.RandomSpawnChance or 0.5
    for _, spawnPoint in self:CollectSpawnPoints(spawnLocations:FindFirstChild("RandomSpawn")) do
        if math.random() < randomChance then
            table.insert(spawnPoints, spawnPoint)
        end
    end
    return spawnPoints
end

function HalloweenDoors.GetPromptPart(self: Class, doorModel: Model): BasePart?
    local promptPart = doorModel:FindFirstChild("PromptPart", true)
    if promptPart and promptPart:IsA("BasePart") then
        return promptPart
    end
    if doorModel.PrimaryPart then
        return doorModel.PrimaryPart
    end
    return doorModel:FindFirstChildWhichIsA("BasePart", true)
end

function HalloweenDoors.GetDoorTemplate(self: Class): Model?
    local doorTemplate = AssetLoader:GetAsset("HalloweenDoor", nil, "Misc")
    if doorTemplate and doorTemplate:IsA("Model") then
        return doorTemplate
    end

    -- GetAsset is a one-shot lookup; wait briefly if Misc is still streaming the door in.
    local miscFolder = ServerStorage.Assets:FindFirstChild("Misc")
    if not miscFolder then
        return nil
    end

    doorTemplate = miscFolder:WaitForChild("HalloweenDoor", 10)
    if doorTemplate and doorTemplate:IsA("Model") then
        return doorTemplate
    end

    return nil
end

function HalloweenDoors.IsDoorBusy(self: Class, doorName: string): boolean
    local door = self.Doors[doorName]
    if not door then
        return true
    end

    return door.BusyUntilMillis > DateTime.now().UnixTimestampMillis
end

function HalloweenDoors.MarkDoorBusy(self: Class, doorName: string, duration: number?)
    local door = self.Doors[doorName]
    if not door then
        return
    end

    local busyDuration = duration or self.EventInfo.DoorBusyDuration or 3
    local busyUntilMillis = DateTime.now().UnixTimestampMillis + (busyDuration * 1000)
    door.BusyUntilMillis = busyUntilMillis
    door.Model:SetAttribute("BusyUntilMillis", busyUntilMillis)
end

-- NpcOverhead adorns to a child named Head, so park an invisible one on top of the door
-- frame
function HalloweenDoors.AddDoorLabel(self: Class, doorModel: Model)
    local label = self.EventInfo.DoorLabel
    if not label then
        return
    end

    local topPosition: Vector3
    local doorFrame = doorModel:FindFirstChild("DoorFrame", true)
    if doorFrame and doorFrame:IsA("BasePart") then
        topPosition = (doorFrame.CFrame * CFrame.new(0, doorFrame.Size.Y / 2, 0)).Position
    else
        local boxCFrame, boxSize = doorModel:GetBoundingBox()
        topPosition = (boxCFrame * CFrame.new(0, boxSize.Y / 2, 0)).Position
    end

    local anchor = Instance.new("Part")
    anchor.Name = "Head"
    anchor.Size = Vector3.one
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    anchor.CFrame = CFrame.new(topPosition)
    anchor.Parent = doorModel

    doorModel:SetAttribute("ObjectText", label.Text)
    doorModel:SetAttribute("Gradient", label.Gradient)
    doorModel:SetAttribute("SubText", label.SubText)
    doorModel:SetAttribute("SubIcon", label.SubIcon)
    doorModel:SetAttribute("SubGradient", label.SubGradient)
    doorModel:AddTag("NPCOverhead")
end

function HalloweenDoors.SpawnDoor(self: Class, spawnPoint: { Name: string, CFrame: CFrame }, doorTemplate: Model)
    if self.Doors[spawnPoint.Name] then
        return
    end

    local doorModel = doorTemplate:Clone()
    doorModel.Name = spawnPoint.Name
    doorModel:SetAttribute("HalloweenDoor", true)
    doorModel:SetAttribute("DoorName", spawnPoint.Name)
    doorModel:PivotTo(spawnPoint.CFrame)
    self:AddDoorLabel(doorModel)

    local animationController = doorModel:FindFirstChildOfClass("AnimationController")
    if animationController and not animationController:FindFirstChildOfClass("Animator") then
        local animator = Instance.new("Animator")
        animator.Parent = animationController
    end

    doorModel.Parent = self:GetDoorFolder()

    local promptPart = self:GetPromptPart(doorModel)
    if promptPart then
        promptPart:SetAttribute("ActionText", "Open")
        promptPart:SetAttribute("ObjectText", "Ethereal Door")
        promptPart:SetAttribute("MaxActivationDistance", 12)
        promptPart:AddTag("Interactable")
    else
        warn(`HalloweenDoors door has no prompt part: {spawnPoint.Name}`)
    end

    self.Doors[spawnPoint.Name] = {
        Model = doorModel,
        BusyUntilMillis = 0
    }
end

function HalloweenDoors.GetDoorFolder(self: Class): Folder
    local existing = Workspace:FindFirstChild("HalloweenDoors")
    if existing and existing:IsA("Folder") then
        return existing
    end

    local folder = Instance.new("Folder")
    folder.Name = "HalloweenDoors"
    folder.Parent = Workspace
    return folder
end

function HalloweenDoors.SpawnDoors(self: Class)
    local spawnPoints = self:GetSpawnPoints()
    if #spawnPoints == 0 then
        if not self.WarnedMissingSpawns then
            self.WarnedMissingSpawns = true
            warn(`HalloweenDoors SpawnLocations has no models or parts`)
        end
        return
    end

    self.WarnedMissingSpawns = nil

    local doorTemplate = self:GetDoorTemplate()
    if not doorTemplate then
        warn(`HalloweenDoors missing Misc asset HalloweenDoor`)
        return
    end

    for _, spawnPoint in spawnPoints do
        self:SpawnDoor(spawnPoint, doorTemplate)
    end
end

function HalloweenDoors.DestroyDoors(self: Class)
    for doorName, door in self.Doors do
        door.Model:Destroy()
        self.Doors[doorName] = nil
    end

    local folder = Workspace:FindFirstChild("HalloweenDoors")
    if folder then
        folder:Destroy()
    end
end

function HalloweenDoors.FindDoorName(self: Class, instance: Instance): string?
    local current: Instance? = instance
    while current and current ~= Workspace do
        local doorName = current:GetAttribute("DoorName")
        if typeof(doorName) == "string" and self.Doors[doorName] then
            return doorName
        end
        if current:GetAttribute("HalloweenDoor") and self.Doors[current.Name] then
            return current.Name
        end
        current = current.Parent
    end
    return nil
end

function HalloweenDoors.GetDoorCooldownRemaining(self: Class, player: Player, doorName: string): number
    local now = os.time()
    local treatOpenedAt = self:GetPlayerEventData(player, { "TreatCooldown", doorName }) or 0
    local trickOpenedAt = self:GetPlayerEventData(player, { "TrickCooldown", doorName }) or 0
    local treatDuration = self.EventInfo.TreatCooldownDuration or 60
    local trickDuration = self.EventInfo.TrickCooldownDuration or 60 * 10
    local treatRemaining = math.max(0, treatOpenedAt + treatDuration - now)
    local trickRemaining = math.max(0, trickOpenedAt + trickDuration - now)
    return math.max(treatRemaining, trickRemaining)
end

function HalloweenDoors.MarkPlayerCooldown(self: Class, player: Player, doorName: string, outcome: "Treat" | "Trick")
    local fieldName = if outcome == "Trick" then "TrickCooldown" else "TreatCooldown"
    -- Older builds stored a single timestamp here; replace so we can key by door name.
    local existing = self:GetPlayerEventData(player, { fieldName })
    if typeof(existing) ~= "table" then
        self:SetPlayerEventData(player, { fieldName }, {})
    end
    self:SetPlayerEventData(player, { fieldName, doorName }, os.time())
end

function HalloweenDoors.GiveTreat(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local amount = self.EventInfo.DoorTreatAmount or 25
    local _, _, rewardEntries = playerClass:AddRewardEntries({
        { Asset = "CandyCorn", Amount = amount }
    }, false, true, false, self:GetRewardSource())

    local granted = 0
    for _, entry in rewardEntries or {} do
        if entry and entry.Asset == "CandyCorn" then
            granted += entry.Amount or 0
        end
    end
    if granted > 0 then
        Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Treat", granted)
    end
end

function HalloweenDoors.StartTrick(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local queueData = self.EventInfo:GetTrickQueueData(os.clock() + player.UserId)
    queueData.HostUserId = player.UserId

    local existingParty = PartyClass.GetParty(player)
    if existingParty then
        existingParty:RemovePlayer(player)
    end

    local partyClass = PartyClass.new({
        Leader = player,
        QueueData = queueData,
        IsPublic = false
    })

    local started = partyClass:StartGame()
    if not started then
        partyClass:Destroy()
        warn(`HalloweenDoors Trick failed to start for {player.Name}`)
        playerClass:SendWarning("unable to start Trick right now")
    end
end

function HalloweenDoors.OpenDoor(self: Class, player: Player, doorName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("HalloweenDoorsOpen", 1) then
        return
    end

    local door = self.Doors[doorName]
    if not door then
        return
    end

    if self:IsDoorBusy(doorName) then
        playerClass:SendWarning("this door is busy")
        return
    end

    local cooldownRemaining = self:GetDoorCooldownRemaining(player, doorName)
    if cooldownRemaining > 0 then
        playerClass:SendWarning(`Wait {Utils:ConvertSecondsToString(cooldownRemaining)} before opening this door again`)
        return
    end

    local isTrick = math.random() < (self.EventInfo.TrickChance or 0.5)
    local outcome = if isTrick then "Trick" else "Treat"

    local revealDelay = self.EventInfo:GetKnockOpenDuration()
    local closeDelay = self.EventInfo:GetTrickCloseDelay()
    local closeDuration = self.EventInfo:GetDoorCloseDuration()
    local afterRevealDuration = closeDelay + closeDuration
    local busyDuration = if isTrick
        then math.max(revealDelay + afterRevealDuration, revealDelay + TrickNoticeDuration)
        else revealDelay + afterRevealDuration
    self:MarkDoorBusy(doorName, math.max(busyDuration, self.EventInfo.DoorBusyDuration or 3))

    Nodes.MOUNT_REQUEST_UNSEAT:FireSelf(player)
    Nodes.MOUNT_REQUEST_DISMOUNT:FireSelf(player, true)

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        local standCFrame = self.EventInfo:GetDoorStandCFrame(door.Model)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = standCFrame
    end

    local openStartedAt = os.clock()
    local function ServerElapsed(): number
        return math.floor((os.clock() - openStartedAt) * 100 + 0.5) / 100
    end
    local function ServerStage(message: string)
        print(`HalloweenDoors server t+{ServerElapsed()}s: {message}`)
    end

    ServerStage(
        `OPEN for {player.Name}, DoorName: {doorName}, outcome: {outcome}, revealDelay: {revealDelay}, busyDuration: {busyDuration}`
    )
    Nodes.HALLOWEEN_DOORS_OPEN:FireAllClients(player, doorName, outcome)

    task.delay(revealDelay, function()
        if not player.Parent then
            return
        end

        self:MarkPlayerCooldown(player, doorName, outcome)
        ServerStage(`MarkPlayerCooldown for {player.Name}, DoorName: {doorName}, outcome: {outcome}`)

        ServerStage(`OUTCOME for {player.Name}, DoorName: {doorName}, outcome: {outcome}`)
        Nodes.HALLOWEEN_DOORS_OUTCOME:FireAllClients(player, outcome, doorName)

        if isTrick then
            ServerStage(`TRICK_OR_TREAT_RESULT Trick for {player.Name}`)
            Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Trick")
            local teleportDelay = math.max(afterRevealDuration, TrickNoticeDuration)
            ServerStage(`scheduling StartTrick in TeleportDelay: {teleportDelay}`)
            task.delay(teleportDelay, function()
                if player.Parent then
                    ServerStage(`StartTrick for {player.Name}`)
                    self:StartTrick(player)
                end
            end)
        else
            ServerStage(`GiveTreat for {player.Name}`)
            self:GiveTreat(player)
        end
    end)
end

function HalloweenDoors.OnStart(self: Class)
    EventClass.OnStart(self)

    self:SpawnDoors()

    self.ActiveMaid:GiveTask(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, instance: Instance)
        local doorName = self:FindDoorName(instance)
        if not doorName then
            return
        end
        self:OpenDoor(player, doorName)
    end))

    self.ActiveMaid:GiveTask(function()
        self:DestroyDoors()
    end)
end

function HalloweenDoors.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DestroyDoors()
end

return HalloweenDoors
