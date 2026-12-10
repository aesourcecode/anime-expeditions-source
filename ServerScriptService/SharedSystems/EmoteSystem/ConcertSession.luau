local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EmoteRuntime = require(ReplicatedStorage.Shared.EmoteRuntime)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local ConcertSession = {}
ConcertSession.__index = ConcertSession

local function characterParts(player)
    local character = player and player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
        return nil
    end
    if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
        return nil
    end
    return character, humanoid, root
end

function ConcertSession.new(emoteName, owner, requiredPlayers, extraData)
    local assets = AssetLoader:GetAsset(emoteName)
    local self = setmetatable({
        Id = HttpService:GenerateGUID(false),
        EmoteName = emoteName,
        EmoteData = EmoteRuntime.GetDefinition(emoteName, assets),
        Assets = assets,
        Owner = owner,
        RequiredPlayers = requiredPlayers,
        ExtraData = table.clone(extraData or {}),
        State = "Waiting",
        Maid = Maid.new(),
        Slots = {},
        ParticipantMaids = {},
        Ghosts = {}
    }, ConcertSession)
    if not self:AddParticipant(owner) then
        self:Stop("Owner unavailable")
    end
    return self
end

function ConcertSession:GetState()
    return self.State
end

function ConcertSession:GetParticipants()
    local result = {}
    for role = 1, self.RequiredPlayers do
        local player = self.Slots[role]
        if player then
            table.insert(result, player.UserId)
        end
    end
    return result
end

function ConcertSession:GetRole(player)
    for role = 1, self.RequiredPlayers do
        if self.Slots[role] == player then
            return role
        end
    end
    return nil
end

function ConcertSession:CanJoin(player)
    if self.State ~= "Waiting" and self.State ~= "Playing" then
        return false
    end
    if self:GetRole(player) or #self:GetParticipants() >= self.RequiredPlayers then
        return false
    end
    local character, humanoid, root = characterParts(player)
    local _, _, ownerRoot = characterParts(self.Owner)
    if not character or not ownerRoot or Players:GetPlayerByUserId(player.UserId) ~= player then
        return false
    end
    if (root.Position - ownerRoot.Position).Magnitude > 12 then
        return false
    end
    return not Nodes.IS_PLAYER_ON_MOUNT:InvokeSelf(player)
        and not humanoid.Sit
        and not humanoid.PlatformStand
        and humanoid.FloorMaterial ~= Enum.Material.Air
end

function ConcertSession:RevokePrompts(recipient)
    if recipient then
        Nodes.EMOTE_REVOKE:FireClient(recipient, self.Id)
    else
        for _, player in Players:GetPlayers() do
            Nodes.EMOTE_REVOKE:FireClient(player, self.Id)
        end
    end
end

function ConcertSession:BroadcastPrompts()
    if self.State ~= "Playing" then
        return
    end
    if #self:GetParticipants() >= self.RequiredPlayers then
        self:RevokePrompts()
        return
    end
    for _, player in Players:GetPlayers() do
        if not self:GetRole(player) then
            Nodes.EMOTE_OFFER:FireClient(player, self.Owner.UserId, self.Id, self.EmoteName)
        end
    end
end

function ConcertSession:CreateGhost(role)
    if role < 2 or role > self.RequiredPlayers or self.State ~= "Playing" or self.Slots[role] or self.Ghosts[role] then
        return
    end
    local ghost = self.Assets.Companions["Player" .. role]:Clone()
    ghost.Name = "ConcertCompanion" .. role
    ghost.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    ghost:ScaleTo(self.Scale)
    ghost:SetAttribute("ConcertRole", role)
    ghost:SetAttribute("ConcertGhost", true)
    ghost:SetAttribute("ConcertStartTime", self.ExtraData.StartTime)
    local offset = self.Assets.Formation["Player" .. role].Value
    offset = offset.Rotation + offset.Position * self.Scale
    local root = assert(ghost.PrimaryPart)
    root.Anchored = true
    ghost:PivotTo(self.ExtraData.OriginCFrame * offset * root.CFrame:Inverse() * ghost:GetPivot())
    self.Ghosts[role] = ghost
    ghost.Parent = self.Folder
end

function ConcertSession:PlayParticipant(player, role, recipient)
    local args = {
        player.UserId,
        self.EmoteName,
        role,
        self:GetParticipants(),
        1,
        self.ExtraData.StartTime,
        self.ExtraData
    }
    if recipient then
        Nodes.PLAY_EMOTE:FireClient(recipient, table.unpack(args))
    else
        Nodes.PLAY_EMOTE:FireAllClients(table.unpack(args))
    end
end

function ConcertSession:PlaceParticipant(player, role)
    local character, humanoid, root = characterParts(player)
    assert(character and humanoid and root, "Concert participant became unavailable")
    local anchored, autoRotate = root.Anchored, humanoid.AutoRotate
    root.Anchored = true
    humanoid.AutoRotate = false
    local offset = self.Assets.Formation["Player" .. role].Value
    offset = offset.Rotation + offset.Position * self.Scale
    local destination = self.ExtraData.OriginCFrame * offset
    character:PivotTo(destination * root.CFrame:Inverse() * character:GetPivot())
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    self.ParticipantMaids[player]:GiveTask(function()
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

function ConcertSession:AddParticipant(player)
    if not self:CanJoin(player) then
        return false
    end
    local character, humanoid = characterParts(player)
    local role = if self.State == "Waiting" then 1 else 2
    while self.Slots[role] do
        role += 1
    end
    self.Slots[role] = player
    local maid = Maid.new()
    self.ParticipantMaids[player] = maid
    maid:GiveTask(humanoid.Died:Connect(function()
        self:RemoveParticipant(player)
    end))
    maid:GiveTask(player.CharacterRemoving:Connect(function(removing)
        if removing == character then
            self:RemoveParticipant(player)
        end
    end))
    if self.State == "Playing" then
        self:PlaceParticipant(player, role)
        local ghost = self.Ghosts[role]
        self.Ghosts[role] = nil
        if ghost then
            ghost:Destroy()
        end
        self:PlayParticipant(player, role)
        self:RevokePrompts(player)
        self:BroadcastPrompts()
    end
    return true
end

function ConcertSession:BeginWaitWindow()
    if self.State ~= "Waiting" then
        return
    end
    local character, _, root = characterParts(self.Owner)
    if not character then
        self:Stop("Owner unavailable")
        return
    end
    self.State = "Playing"
    self.Scale = character:GetScale()
    self.ExtraData.StartTime = workspace:GetServerTimeNow()
    self.ExtraData.OriginCFrame = root.CFrame
    self.ExtraData.OwnerUserId = self.Owner.UserId
    self.ExtraData.ConcertSession = true
    local folder = Instance.new("Folder")
    folder.Name = self.Id
    folder.Parent = workspace:FindFirstChild("ConcertPerformances")
    self.Folder = folder
    self.Maid:GiveTask(folder)
    self:PlaceParticipant(self.Owner, 1)
    self:PlayParticipant(self.Owner, 1)
    for role = 2, self.RequiredPlayers do
        self:CreateGhost(role)
    end
end

function ConcertSession:RemoveParticipant(player)
    if self.State ~= "Waiting" and self.State ~= "Playing" then
        return
    end
    local role = self:GetRole(player)
    if not role then
        return
    end
    if player == self.Owner then
        self:Stop("Host left")
        return
    end
    self.Slots[role] = nil
    local maid = self.ParticipantMaids[player]
    self.ParticipantMaids[player] = nil
    if maid then
        maid:Destroy()
    end
    Nodes.EMOTE_FORCE_STOP:FireAllClients(player.UserId)
    if self.OnParticipantRemoved then
        self.OnParticipantRemoved(player)
    end
    if #self:GetParticipants() == 0 then
        self:Stop()
        return
    end
    self:CreateGhost(role)
    self:BroadcastPrompts()
end

function ConcertSession:Replay(recipient)
    if self.State ~= "Playing" then
        return
    end
    for role = 1, self.RequiredPlayers do
        local player = self.Slots[role]
        if player then
            self:PlayParticipant(player, role, recipient)
        end
    end
    if not self:GetRole(recipient) and #self:GetParticipants() < self.RequiredPlayers then
        Nodes.EMOTE_OFFER:FireClient(recipient, self.Owner.UserId, self.Id, self.EmoteName)
    end
end

function ConcertSession:Stop(reason)
    if self.State == "Finished" or self.State == "Cancelled" then
        return
    end
    self.State = if reason then "Cancelled" else "Finished"
    self:RevokePrompts()
    for role = 1, self.RequiredPlayers do
        local player = self.Slots[role]
        if player then
            self.Slots[role] = nil
            local maid = self.ParticipantMaids[player]
            self.ParticipantMaids[player] = nil
            if maid then
                maid:Destroy()
            end
            Nodes.EMOTE_FORCE_STOP:FireAllClients(player.UserId)
            if self.OnParticipantRemoved then
                self.OnParticipantRemoved(player)
            end
        end
    end
    table.clear(self.Ghosts)
    self.Maid:Destroy()
end

return ConcertSession
