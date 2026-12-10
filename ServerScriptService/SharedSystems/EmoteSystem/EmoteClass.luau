local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EmoteRuntime = require(ReplicatedStorage.Shared.EmoteRuntime)
local EmoteTypes = require(ReplicatedStorage.Shared.EmoteRuntime.Types)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local EmoteClassToken = ReplicaService.Token("EmoteClass")

local WAIT_TIMEOUT = 6.5
local JOIN_DISTANCE = 12

local EmoteClass = {}
EmoteClass.__index = EmoteClass

type Self = {
    Replica: ReplicaService.Replica,
    Id: string,
    ExtraData: EmoteTypes.ExtraData,
    EmoteName: string,
    EmoteData: EmoteTypes.Definition,
    Owner: Player,
    RequiredPlayers: number,
    ParticipantOrder: { number },
    ParticipantMaids: { [number]: Maid.Class },
    ParticipantPlayers: { [number]: Player },
    CreatedAt: number,
    LastActivity: number,
    WaitEndsAt: number,
    Maid: Maid.Class,
    State: string,
    Destroyed: boolean?,
    OnParticipantRemoved: ((Player) -> ())?
}

export type Class = typeof(setmetatable({} :: Self, EmoteClass))

local function characterParts(player: Player): (Model?, Humanoid?, BasePart?)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
        return nil, nil, nil
    end
    return character, humanoid, root
end

function EmoteClass.new(
    emoteName: string,
    owner: Player,
    requiredPlayers: number,
    extraData: EmoteTypes.ExtraData
): Class
    local emoteModule = AssetLoader:GetAsset(emoteName)
    local definition = EmoteRuntime.GetDefinition(emoteName, emoteModule)
    local information = definition.Information
    local now = workspace:GetServerTimeNow()
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = EmoteClassToken,
            Data = {
                State = "Waiting",
                Participants = {}
            }
        }),
        Id = tostring(now) .. "_" .. owner.UserId,
        ExtraData = table.clone(extraData or {}),
        EmoteName = emoteName,
        EmoteData = definition,
        Owner = owner,
        RequiredPlayers = requiredPlayers,
        ParticipantOrder = {},
        ParticipantMaids = {},
        ParticipantPlayers = {},
        CreatedAt = now,
        LastActivity = now,
        WaitEndsAt = now + (information.WaitDuration or WAIT_TIMEOUT),
        Maid = Maid.new(),
        State = "Waiting"
    }, EmoteClass)

    self.ExtraData.OwnerUserId = owner.UserId
    self.ExtraData.WaitEndsAt = self.WaitEndsAt
    if not self:AddParticipant(owner) then
        self:Stop("Owner unavailable")
    end
    return self
end

function EmoteClass.GetState(self: Class)
    return self.State
end

function EmoteClass.GetParticipants(self: Class)
    return table.clone(self.ParticipantOrder)
end

function EmoteClass.RefreshWaitActivity(self: Class)
    self.LastActivity = workspace:GetServerTimeNow()
end

function EmoteClass.BeginWaitWindow(self: Class)
    local pending
    pending = task.defer(function()
        while self:GetState() == "Waiting" do
            local now = workspace:GetServerTimeNow()
            local fixedWindow = self.EmoteData.Information.StartAfterWait == true
            local expired = if fixedWindow then now >= self.WaitEndsAt else now - self.LastActivity >= WAIT_TIMEOUT
            if expired then
                if fixedWindow and self:CanStart() then
                    self:Start()
                else
                    self:Stop("Timeout")
                end
                break
            end
            task.wait(0.05)
        end
    end)
    -- A timeout may finish its own session; never cancel the running coroutine.
    self.Maid:GiveTask(function()
        if pending ~= coroutine.running() then
            pcall(task.cancel, pending)
        end
    end)
end

function EmoteClass.BroadcastPrompts(self: Class)
    if self:GetState() ~= "Waiting" or #self.ParticipantOrder >= self.RequiredPlayers then
        return
    end
    for _, player in Players:GetPlayers() do
        if not self.Replica.Data.Participants[player.UserId] then
            Nodes.EMOTE_OFFER:FireClient(player, self.Owner.UserId, self.Id, self.EmoteName)
        end
    end
end

function EmoteClass.RevokePrompts(self: Class, player: Player?)
    if player then
        Nodes.EMOTE_REVOKE:FireClient(player, self.Id)
        return
    end
    for _, recipient in Players:GetPlayers() do
        if recipient ~= self.Owner then
            Nodes.EMOTE_REVOKE:FireClient(recipient, self.Id)
        end
    end
end

function EmoteClass.CanJoin(self: Class, player: Player): boolean
    if self:GetState() ~= "Waiting" then
        return false
    end
    if self.Replica.Data.Participants[player.UserId] or #self.ParticipantOrder >= self.RequiredPlayers then
        return false
    end
    if self.EmoteData.Information.StartAfterWait and workspace:GetServerTimeNow() >= self.WaitEndsAt then
        return false
    end
    local character, humanoid, root = characterParts(player)
    local _, _, ownerRoot = characterParts(self.Owner)
    if not character or not humanoid or not root or not ownerRoot then
        return false
    end
    if player ~= self.Owner then
        if (root.Position - ownerRoot.Position).Magnitude > JOIN_DISTANCE then
            return false
        end
    end
    if Nodes.IS_PLAYER_ON_MOUNT:InvokeSelf(player) then
        return false
    end
    if humanoid.Sit or humanoid.PlatformStand then
        return false
    end
    if self.EmoteData.Information.Grounded and humanoid.FloorMaterial == Enum.Material.Air then
        return false
    end
    return true
end

function EmoteClass.PlayWaiting(self: Class, player: Player)
    local waitIndex = self.EmoteData.Information.WaitIndex
    if waitIndex then
        Nodes.PLAY_EMOTE:FireAllClients(player.UserId, self.EmoteName, waitIndex, nil, nil, nil, self.ExtraData)
    end
end

function EmoteClass.AddParticipant(self: Class, player: Player): boolean
    if not self:CanJoin(player) then
        return false
    end
    local character, humanoid = characterParts(player)
    if not character or not humanoid then
        return false
    end
    table.insert(self.ParticipantOrder, player.UserId)
    self.ParticipantPlayers[player.UserId] = player
    self.Replica:Set({ "Participants", player.UserId }, true)
    self.Replica:Subscribe(player)

    local participantMaid = Maid.new()
    self.ParticipantMaids[player.UserId] = participantMaid
    self.Maid:GiveTask(participantMaid)
    local function leave()
        if player == self.Owner and not self.EmoteData.Information.IndividualExit then
            self:Stop("Owner unavailable")
        else
            self:RemoveParticipant(player)
        end
    end
    participantMaid:GiveTask(humanoid.Died:Connect(leave))
    participantMaid:GiveTask(player.CharacterRemoving:Connect(function(removing)
        if removing == character then
            leave()
        end
    end))

    self:RefreshWaitActivity()
    self:RevokePrompts(player)
    if self.EmoteData.Information.StartAfterWait then
        self:PlayWaiting(player)
        if #self.ParticipantOrder >= self.RequiredPlayers then
            self:RevokePrompts()
        end
    elseif self:CanStart() then
        self:Start()
    end
    return self:GetState() == "Waiting" or self:GetState() == "Playing"
end

function EmoteClass.RemoveParticipant(self: Class, player: Player)
    if self:GetState() == "Finished" or self:GetState() == "Cancelled" then
        return
    end
    if not self.Replica or not self.Replica.Data.Participants[player.UserId] then
        return
    end
    -- Existing duo emotes retain their shared cancellation behavior.
    local individualExit = self.EmoteData.Information.IndividualExit
    if not individualExit and (self:GetState() == "Playing" or player == self.Owner) then
        self:Stop("Participant left")
        return
    end
    self.Replica:Set({ "Participants", player.UserId }, nil)
    self.ParticipantPlayers[player.UserId] = nil
    self.Replica:Unsubscribe(player)
    local index = table.find(self.ParticipantOrder, player.UserId)
    if index then
        table.remove(self.ParticipantOrder, index)
    end
    local participantMaid = self.ParticipantMaids[player.UserId]
    if participantMaid then
        participantMaid:Destroy()
        self.ParticipantMaids[player.UserId] = nil
    end
    Nodes.EMOTE_FORCE_STOP:FireAllClients(player.UserId)
    if self.OnParticipantRemoved then
        self.OnParticipantRemoved(player)
    end
    if individualExit then
        if #self.ParticipantOrder == 0 then
            self:Stop()
            return
        end
        if player == self.Owner then
            -- Remove the old invitation before attaching it to the next participant.
            self:RevokePrompts()
            local nextOwner = self.ParticipantPlayers[self.ParticipantOrder[1]]
            assert(nextOwner, "Remaining participant has no player")
            self.Owner = nextOwner
            self.ExtraData = table.clone(self.ExtraData)
            self.ExtraData.OwnerUserId = nextOwner.UserId
            if self:GetState() == "Waiting" then
                -- Move the countdown without resetting its original deadline.
                for _, userId in self.ParticipantOrder do
                    local participant = self.ParticipantPlayers[userId]
                    if participant then
                        self:PlayWaiting(participant)
                    end
                end
            end
        end
        -- Playing actors keep their original roles, origin, and playback clock.
    end
    self:BroadcastPrompts()
end

function EmoteClass.CanStart(self: Class): boolean
    local minimum = self.EmoteData.Information.MinimumPlayers or self.RequiredPlayers
    return #self.ParticipantOrder >= minimum
end

function EmoteClass.Start(self: Class)
    if self:GetState() ~= "Waiting" then
        return
    end
    if self.EmoteData.Information.IndividualExit then
        -- Handle a departure even if its death/disconnect callback has not run yet.
        for _, userId in self:GetParticipants() do
            local player = self.ParticipantPlayers[userId]
            local _, humanoid = characterParts(player)
            if
                Players:GetPlayerByUserId(userId) ~= player
                or not humanoid
                or Nodes.IS_PLAYER_ON_MOUNT:InvokeSelf(player)
                or humanoid.Sit
                or humanoid.PlatformStand
            then
                self:RemoveParticipant(player)
            end
        end
    end
    if self:GetState() ~= "Waiting" or not self:CanStart() then
        return
    end
    local participants = self:GetParticipants()
    local _, _, ownerRoot = characterParts(self.Owner)
    if not ownerRoot then
        self:Stop("Owner unavailable")
        return
    end
    for _, userId in participants do
        local player = Players:GetPlayerByUserId(userId)
        local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if not player or not characterParts(player) or not humanoid then
            self:Stop("Participant unavailable")
            return
        end
        if Nodes.IS_PLAYER_ON_MOUNT:InvokeSelf(player) or humanoid.Sit or humanoid.PlatformStand then
            self:Stop("Participant is riding or seated")
            return
        end
    end

    self.State = "Playing"
    self.Replica:Set({ "State" }, self.State)
    local information = self.EmoteData.Information
    local seed = math.random(1, 100000)
    local startTime = workspace:GetServerTimeNow() + (if information.StartAfterWait then 0.25 else 0)
    local extraData = table.clone(self.ExtraData)
    extraData.StartTime = startTime
    extraData.OriginCFrame = ownerRoot.CFrame

    -- Capture the host once; every role uses the authored formation from this origin.
    if information.RoleOffsets then
        for role, userId in participants do
            local player = Players:GetPlayerByUserId(userId)
            local character, humanoid, root = characterParts(player)
            assert(character and humanoid and root, "Validated participant became unavailable")
            local anchored, autoRotate = root.Anchored, humanoid.AutoRotate
            root.Anchored = true
            humanoid.AutoRotate = false
            local destination = extraData.OriginCFrame * information.RoleOffsets[role]
            character:PivotTo(destination * root.CFrame:Inverse() * character:GetPivot())
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            local movementMaid = if information.IndividualExit then self.ParticipantMaids[userId] else self.Maid
            movementMaid:GiveTask(function()
                if root.Parent then
                    root.Anchored = anchored
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end
                if humanoid.Parent then
                    humanoid.AutoRotate = autoRotate
                end
            end)
        end
    end

    for role, userId in participants do
        Nodes.PLAY_EMOTE:FireAllClients(userId, self.EmoteName, role, participants, seed, startTime, extraData)
    end
    self:RevokePrompts()

    local duration = information.Duration
    if duration then
        local pending = task.delay(duration + math.max(0, startTime - workspace:GetServerTimeNow()), function()
            self:Stop()
        end)
        self.Maid:GiveTask(function()
            if pending ~= coroutine.running() then
                pcall(task.cancel, pending)
            end
        end)
    end
end

function EmoteClass.Stop(self: Class, reason: string?)
    if self:GetState() == "Finished" or self:GetState() == "Cancelled" then
        return
    end
    self.State = if reason then "Cancelled" else "Finished"
    self.Replica:Set({ "State" }, self.State)
    for _, userId in self.ParticipantOrder do
        Nodes.EMOTE_FORCE_STOP:FireAllClients(userId)
    end
    self:RevokePrompts()
    self:Destroy()
end

function EmoteClass.Destroy(self: Class)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Maid:Destroy()
    self.Replica:Destroy()
    -- Retain terminal state for delayed callbacks and callers finishing cleanup.
end

return EmoteClass
