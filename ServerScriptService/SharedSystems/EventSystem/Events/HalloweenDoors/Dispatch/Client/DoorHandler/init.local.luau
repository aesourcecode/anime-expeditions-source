local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local EventInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors)
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(ReplicatedStorage.Shared.Utils)
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

local CharacterHide = require(script.CharacterHide)
local DoorAnimations = require(script.DoorAnimations)
local DoorLookup = require(script.DoorLookup)
local DoorStand = require(script.DoorStand)
local Types = require(script.Types)

type ActiveDoorSequence = Types.ActiveDoorSequence

local LocalPlayer = Players.LocalPlayer
local TrickFailsafeDuration = 12
local DefaultPromptDistance = 12
local EventDataKey = EventInfo.DataKey or "HalloweenDoors"
local TrickDoorOpeningSound = SoundService.SFX.Mechanics.HalloweenDoors.TrickDoorOpening
local TreatRewardSound = SoundService.SFX.Mechanics.HalloweenDoors.TreatReward
local OpeningDoorHoldEarlySeconds = 1 / 30

local ActiveDoorSequences: { [number]: ActiveDoorSequence } = {}
local PromptRefreshDelays: { [Model]: thread } = {}
local RefreshDoorPrompt: (doorModel: Model) -> ()
local PlayerDataReplica: ReplicaClient.Replica? = nil
local PendingCooldownDoors: { [string]: boolean } = {}
local KnockingSoundDelay = 0

local function ClearStandHold(sequence: ActiveDoorSequence)
    DoorStand.ClearStandHold(sequence.StandHold)
    sequence.StandHold = nil
end

local function GetHalloweenEventData(): {}?
    local playerData: any = if PlayerDataReplica then PlayerDataReplica.Data else peek(Dependencies.PlayerData)
    if typeof(playerData) ~= "table" then
        return nil
    end

    local eventData = playerData.EventData
    if typeof(eventData) ~= "table" then
        return nil
    end

    local halloweenData = eventData[EventDataKey]
    if typeof(halloweenData) ~= "table" then
        return nil
    end

    return halloweenData
end

local function GetDoorCooldownRemaining(doorName: string): number
    local halloweenData = GetHalloweenEventData() or {}
    local treatOpenedAt = 0
    local trickOpenedAt = 0

    local treatCooldown = halloweenData.TreatCooldown
    if typeof(treatCooldown) == "table" then
        treatOpenedAt = treatCooldown[doorName] or 0
    end

    local trickCooldown = halloweenData.TrickCooldown
    if typeof(trickCooldown) == "table" then
        trickOpenedAt = trickCooldown[doorName] or 0
    end

    local now = os.time()
    local treatDuration = EventInfo.TreatCooldownDuration or 60
    local trickDuration = EventInfo.TrickCooldownDuration or 60 * 10
    local treatRemaining = math.max(0, treatOpenedAt + treatDuration - now)
    local trickRemaining = math.max(0, trickOpenedAt + trickDuration - now)
    return math.max(treatRemaining, trickRemaining)
end

local function ScheduleDoorPromptRefresh(doorModel: Model, delaySeconds: number)
    local existing = PromptRefreshDelays[doorModel]
    if existing then
        task.cancel(existing)
        PromptRefreshDelays[doorModel] = nil
    end

    if delaySeconds <= 0 then
        return
    end

    PromptRefreshDelays[doorModel] = task.delay(delaySeconds + 0.05, function()
        PromptRefreshDelays[doorModel] = nil
        if doorModel.Parent then
            RefreshDoorPrompt(doorModel)
        end
    end)
end

RefreshDoorPrompt = function(doorModel: Model)
    local doorName = DoorLookup.GetDoorName(doorModel)
    local cooldownRemaining = GetDoorCooldownRemaining(doorName)
    if cooldownRemaining > 0 then
        PendingCooldownDoors[doorName] = nil
    end

    local shouldDisable = cooldownRemaining > 0 or PendingCooldownDoors[doorName] == true

    local promptPart = DoorLookup.FindDoorPromptPart(doorModel)
    if promptPart then
        promptPart:SetAttribute("MaxActivationDistance", if shouldDisable then 0 else DefaultPromptDistance)
    end

    local prompt = DoorLookup.FindDoorPrompt(doorModel)
    if prompt then
        prompt.Enabled = not shouldDisable
    end

    ScheduleDoorPromptRefresh(doorModel, cooldownRemaining)
end

local function RefreshAllDoorPrompts()
    local folder = Workspace:FindFirstChild("HalloweenDoors")
    if not folder then
        return
    end

    for _, child in folder:GetChildren() do
        if child:IsA("Model") then
            RefreshDoorPrompt(child)
        end
    end
end

local function BindDoorPromptWatchers(doorModel: Model)
    DoorAnimations.PreloadDoorAnimations(doorModel)
    RefreshDoorPrompt(doorModel)

    local promptPart = DoorLookup.FindDoorPromptPart(doorModel)
    if promptPart then
        promptPart.ChildAdded:Connect(function(child)
            if child:IsA("ProximityPrompt") then
                RefreshDoorPrompt(doorModel)
            end
        end)
    end
end

local function RestoreMusicDuck(sequence: ActiveDoorSequence)
    if not sequence.HasDuckedMusic then
        return
    end
    sequence.HasDuckedMusic = false
    Nodes.SET_MUSIC_DUCK:FireSelf(1, EventInfo.MusicDuckFade or 0.05)
end

local function StopKnockingSound(sequence: ActiveDoorSequence)
    local knockingSound = sequence.KnockingSound
    if knockingSound then
        knockingSound:Stop()
        knockingSound:Destroy()
        sequence.KnockingSound = nil
    end
end

local function StopKnockingAnimation(sequence: ActiveDoorSequence)
    local knockingTrack = sequence.KnockingTrack
    if knockingTrack then
        knockingTrack:Stop(0)
        sequence.KnockingTrack = nil
    end
end

local function CleanupDoorSequence(sequence: ActiveDoorSequence, shouldRestore: boolean)
    if sequence.HasCleanedUp then
        return
    end
    sequence.HasCleanedUp = true

    if sequence.InvisibleTouchConnection and sequence.InvisibleTouchConnection.Connected then
        sequence.InvisibleTouchConnection:Disconnect()
    end
    sequence.InvisibleTouchConnection = nil

    RestoreMusicDuck(sequence)
    StopKnockingAnimation(sequence)
    StopKnockingSound(sequence)

    DoorAnimations.StopOpeningDoorTrack(sequence)
    ClearStandHold(sequence)

    if shouldRestore then
        CharacterHide.RestoreCharacter(sequence.HiddenEntries)
        if sequence.IsLocalPlayer and sequence.Root and sequence.Root.Parent then
            sequence.Root.Anchored = sequence.WasAnchored
        end
    end
    sequence.RestoreMovement()

    if ActiveDoorSequences[sequence.Player.UserId] == sequence then
        ActiveDoorSequences[sequence.Player.UserId] = nil
    end

    RefreshDoorPrompt(sequence.DoorModel)
end

local function StartTrickSuck(sequence: ActiveDoorSequence)
    if sequence.HasCleanedUp or sequence.HasStartedTrickSuck then
        return
    end
    sequence.HasStartedTrickSuck = true

    local character = sequence.Character
    local doorModel = sequence.DoorModel
    local animations = sequence.Animations
    local isLocalPlayer = sequence.IsLocalPlayer
    local root = sequence.Root

    StopKnockingAnimation(sequence)

    ClearStandHold(sequence)
    if isLocalPlayer and root and root.Parent and not root.Anchored then
        local previousRestore = sequence.RestoreMovement
        sequence.RestoreMovement = Utils:DisableMovement()
        previousRestore()
        sequence.WasAnchored = root.Anchored
        root.Anchored = true
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end

    local musicDuckVolume = EventInfo.MusicDuckVolume or 0.2
    local musicDuckFade = EventInfo.MusicDuckFade or 0.05
    local remainingOpen = math.max(0, EventInfo:GetOpeningDoorDuration() - (os.clock() - sequence.OpenStartedAt))
    local trickMusicDuration = remainingOpen + EventInfo:GetTrickCloseDelay() + EventInfo:GetDoorCloseDuration()

    if isLocalPlayer and root then
        sequence.HasDuckedMusic = true
        Nodes.SET_MUSIC_DUCK:FireSelf(musicDuckVolume, musicDuckFade)
        task.delay(trickMusicDuration, function()
            RestoreMusicDuck(sequence)
        end)

        local trickMusicName = EventInfo.TrickMusic or "HalloweenDoorTrick"
        local trickMusic = SoundService:FindFirstChild(trickMusicName, true)
        if trickMusic and trickMusic:IsA("Sound") then
            task.delay(KnockingSoundDelay, function()
                print(`HalloweenDoors playing sound: {trickMusicName}`)
                Utils:PlaySound(SoundService, trickMusic)
            end)
        else
        end
    end

    task.delay(0.4, function()
        DoorAnimations.PlayModelAnimation(character, animations:FindFirstChild("SuckedIn") :: Animation?)
    end)
    local hideDelay = EventInfo:GetSuckedInHideDelay()
    task.delay(hideDelay, function()
        if sequence.HasCleanedUp or not character.Parent then
            return
        end
        sequence.InvisibleTouchConnection =
            CharacterHide.StartInvisibleTouchHide(character, doorModel, sequence.HiddenEntries)
        task.delay(KnockingSoundDelay, function()
            if sequence.HasCleanedUp or not character.Parent then
                return
            end
            CharacterHide.HideEntireCharacter(character, sequence.HiddenEntries)
        end)
    end)
end

local function BeginDoorOpen(player: Player, doorModel: Model, outcome: string?)
    local character = player.Character
    if not character then
        return
    end

    local animations = DoorLookup.GetDoorAnimations(doorModel)
    if not animations then
        warn(`HalloweenDoors door is missing Animations`)
        return
    end

    local existing = ActiveDoorSequences[player.UserId]
    if existing then
        CleanupDoorSequence(existing, true)
    end

    local isLocalPlayer = player == LocalPlayer
    local isTrick = outcome == "Trick"
    local restoreMovement = if isLocalPlayer and isTrick then Utils:DisableMovement() else function() end
    local root: BasePart? = nil
    local wasAnchored = false
    local standHold: { Instance }? = nil
    if isLocalPlayer then
        if isTrick then
            root, wasAnchored = DoorStand.PlaceCharacterAtDoor(character, doorModel)
        else
            local holdInstances: { Instance }
            root, holdInstances = DoorStand.HoldCharacterAtDoor(character, doorModel)
            standHold = holdInstances
        end
    else
        local humanoidRoot = character:FindFirstChild("HumanoidRootPart")
        if humanoidRoot and humanoidRoot:IsA("BasePart") then
            root = humanoidRoot
        end
    end

    local sequence: ActiveDoorSequence = {
        Player = player,
        DoorModel = doorModel,
        Character = character,
        Animations = animations,
        IsLocalPlayer = isLocalPlayer,
        Root = root,
        WasAnchored = wasAnchored,
        StandHold = standHold,
        HasCleanedUp = false,
        HiddenEntries = {},
        InvisibleTouchConnection = nil,
        HasDuckedMusic = false,
        KnockingTrack = nil,
        KnockingSound = nil,
        OpeningDoorTrack = nil,
        OpeningDoorHoldThread = nil,
        IsClosingDoor = false,
        OpeningDoorHeld = false,
        OpenStartedAt = os.clock(),
        HasStartedTrickSuck = false,
        RestoreMovement = restoreMovement
    }
    ActiveDoorSequences[player.UserId] = sequence
    if isLocalPlayer then
        PendingCooldownDoors[DoorLookup.GetDoorName(doorModel)] = true
        RefreshDoorPrompt(doorModel)
    end

    sequence.KnockingTrack =
        DoorAnimations.PlayModelAnimation(character, animations:FindFirstChild("Knocking") :: Animation?)
    local openingTrack =
        DoorAnimations.PlayDoorAnimation(doorModel, animations:FindFirstChild("OpeningDoor") :: Animation?)
    if openingTrack then
        DoorAnimations.HoldOpeningDoorAtEnd(sequence, openingTrack, OpeningDoorHoldEarlySeconds)
    end
    if isLocalPlayer and root then
        local musicDuckVolume = EventInfo.MusicDuckVolume or 0.2
        local musicDuckFade = EventInfo.MusicDuckFade or 0.05
        sequence.HasDuckedMusic = true
        Nodes.SET_MUSIC_DUCK:FireSelf(musicDuckVolume, musicDuckFade)

        task.delay(KnockingSoundDelay, function()
            if
                ActiveDoorSequences[player.UserId] ~= sequence
                or sequence.HasCleanedUp
                or not sequence.KnockingTrack
            then
                return
            end
            print(`HalloweenDoors playing sound: TrickDoorOpening`)
            sequence.KnockingSound = Utils:PlaySound(root, TrickDoorOpeningSound)
        end)
    end

    if isTrick then
        local knockingDuration =
            DoorAnimations.GetTrackDuration(sequence.KnockingTrack, EventInfo:GetKnockingDuration())
        task.delay(knockingDuration, function()
            if ActiveDoorSequences[player.UserId] ~= sequence or sequence.HasCleanedUp then
                return
            end
            StartTrickSuck(sequence)
        end)
    end

    local openFailsafe = EventInfo:GetKnockOpenDuration()
        + EventInfo:GetTrickCloseDelay()
        + EventInfo:GetDoorCloseDuration()
        + 2
    task.delay(openFailsafe, function()
        if ActiveDoorSequences[player.UserId] == sequence and not sequence.HasCleanedUp then
            CleanupDoorSequence(sequence, true)
        end
    end)
end

local function FinishDoorClose(
    sequence: ActiveDoorSequence,
    doorModel: Model,
    closeDelay: number,
    closeDuration: number,
    restoreAfterClose: boolean
)
    local openingDuration = EventInfo:GetOpeningDoorDuration()
    local elapsed = os.clock() - sequence.OpenStartedAt
    local remainingOpen = math.max(0, openingDuration - elapsed)
    local waitBeforeClose = math.max(closeDelay, remainingOpen)
    task.wait(waitBeforeClose)

    if sequence.HasCleanedUp then
        return
    end

    DoorAnimations.StopOpeningDoorTrack(sequence)
    DoorAnimations.PlayDoorAnimation(doorModel, sequence.Animations:FindFirstChild("ClosingDoor") :: Animation?)
    task.wait(closeDuration)

    if sequence.InvisibleTouchConnection and sequence.InvisibleTouchConnection.Connected then
        sequence.InvisibleTouchConnection:Disconnect()
    end
    sequence.InvisibleTouchConnection = nil

    if restoreAfterClose then
        CleanupDoorSequence(sequence, true)
        return
    end

    task.delay(TrickFailsafeDuration, function()
        CleanupDoorSequence(sequence, true)
    end)
end

local function RevealDoorOutcome(player: Player, outcome: string, doorModel: Model)
    local sequence = ActiveDoorSequences[player.UserId]
    if not sequence or sequence.HasCleanedUp or sequence.DoorModel ~= doorModel then
        warn(`HalloweenDoors reveal missing open sequence for {player.Name}, door: {doorModel.Name}, rebuilding`)
        BeginDoorOpen(player, doorModel, outcome)
        sequence = ActiveDoorSequences[player.UserId]
        if not sequence then
            return
        end
    end

    local isLocalPlayer = sequence.IsLocalPlayer
    local root = sequence.Root
    local closeDelay = EventInfo:GetTrickCloseDelay()
    local closeDuration = EventInfo:GetDoorCloseDuration()

    if outcome == "Treat" then
        StopKnockingAnimation(sequence)
        StopKnockingSound(sequence)
        ClearStandHold(sequence)

        DoorAnimations.PlayTreatVfx(doorModel)
        if isLocalPlayer and root then
            print(`HalloweenDoors playing sound: TreatReward`)
            Utils:PlaySound(root, TreatRewardSound)
        end
        FinishDoorClose(sequence, doorModel, closeDelay, closeDuration, true)
        return
    end

    if outcome ~= "Trick" then
        warn(`HalloweenDoors unknown outcome: {outcome}`)
        CleanupDoorSequence(sequence, true)
        return
    end

    StartTrickSuck(sequence)
    FinishDoorClose(sequence, doorModel, closeDelay, closeDuration, RunService:IsStudio())
end

Nodes.HALLOWEEN_DOORS_OPEN:Connect(function(player: Player, doorName: string, outcome: string?)
    if typeof(player) ~= "Instance" or not player:IsA("Player") then
        return
    end

    local doorModel = DoorLookup.FindDoor(doorName)
    if not doorModel then
        warn(`HalloweenDoors open could not find door: {doorName}`)
        return
    end

    BeginDoorOpen(player, doorModel, outcome)
end)

Nodes.HALLOWEEN_DOORS_OUTCOME:Connect(function(player: Player, outcome: string, doorName: string)
    if typeof(player) ~= "Instance" or not player:IsA("Player") then
        return
    end

    local doorModel = DoorLookup.FindDoor(doorName)
    if not doorModel then
        warn(`HalloweenDoors outcome could not find door: {doorName}`)
        return
    end

    RevealDoorOutcome(player, outcome, doorModel)
end)

local HasSetupDoorFolder = false

local function SetupDoorFolder(folder: Instance)
    if HasSetupDoorFolder then
        return
    end
    HasSetupDoorFolder = true

    for _, child in folder:GetChildren() do
        if child:IsA("Model") then
            BindDoorPromptWatchers(child)
        end
    end

    folder.ChildAdded:Connect(function(child)
        if child:IsA("Model") then
            BindDoorPromptWatchers(child)
        end
    end)
end

local existingFolder = Workspace:FindFirstChild("HalloweenDoors")
if existingFolder then
    SetupDoorFolder(existingFolder)
end

Workspace.ChildAdded:Connect(function(child)
    if child.Name == "HalloweenDoors" then
        SetupDoorFolder(child)
    end
end)

local function OnHalloweenEventDataChanged()
    RefreshAllDoorPrompts()
end

ReplicaClient.OnNew("PlayerData", function(replica: ReplicaClient.Replica)
    PlayerDataReplica = replica
    OnHalloweenEventDataChanged()

    replica:OnChange(function(_action: string, path: { string })
        if path[1] ~= "EventData" or path[2] ~= EventDataKey then
            return
        end
        OnHalloweenEventDataChanged()
    end)
end)

Nodes.CLIENT_PLAYER_REPLICA_LOADED:Connect(function()
    OnHalloweenEventDataChanged()
end)
