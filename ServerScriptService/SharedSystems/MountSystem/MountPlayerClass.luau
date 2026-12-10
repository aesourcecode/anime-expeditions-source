local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Utils = require(Shared:WaitForChild("Utils"))

local CosmeticMountBridge = require(script.Parent.CosmeticMountBridge)
local UnitCosmeticMounts = require(Shared.UnitCosmeticMounts)

local replicaToken = ReplicaServer.Token("MountData")

type Self = {
    Player: Player,
    PlayerClass: PlayerClasses.Class,
    Replica: ReplicaServer.Replica,

    MountMaid: Maid.Class,
    Maid: Maid.Class
}

local MountClass = {}
MountClass.__index = MountClass
export type Class = typeof(setmetatable({} :: Self, MountClass))

function MountClass.new(player: Player, participantOf: { [Player]: Player }?)
    local self: Class = setmetatable({
        Player = player,
        PlayerClass = PlayerClasses[player],
        ParticipantOf = participantOf,

        Replica = ReplicaServer.New({
            Token = replicaToken,
            Tags = {
                Player = player
            },
            Data = {
                RidingMountId = nil
            }
        }),

        MountMaid = Maid.new(),
        Maid = Maid.new()
    }, MountClass)

    self.Replica:Replicate()
    self.RideRevision = 0

    self.Maid:GiveTask(player.CharacterAdded:Connect(function(character)
        if self:GetRidingMountId() then
            self:StopRiding()
        end
    end))

    self.Maid:GiveTask(player.CharacterAppearanceLoaded:Connect(function()
        CosmeticMountBridge.Refresh(player)
    end))

    return self
end

function MountClass.GetCosmeticSelection(self: Class)
    local cosmeticData = self.PlayerClass:Get({ "CosmeticData" }) or {}
    local unitId = cosmeticData.Model
    local unitData = unitId and self.PlayerClass:GetUnitData(unitId)
    local definition = unitData and UnitCosmeticMounts.Get(unitData.Asset)
    return unitId, unitData, definition
end

function MountClass.HasCosmeticMount(self: Class): boolean
    local _, _, definition = self:GetCosmeticSelection()
    return definition ~= nil
end

function MountClass.ValidateCosmeticMount(self: Class, unitName: string, unitData: {}?)
    local definition = UnitCosmeticMounts.Get(unitName)
    if not definition then
        return
    end

    local info = Information:GetAsset(definition.Asset)
    local retained = ServerStorage.Assets.Mounts:FindFirstChild(definition.Asset)
    assert(info and retained, "The cosmetic mount is not ready.")
    local model = AssetLoader:GetAssetModel(definition.Asset, { Shiny = unitData and unitData.Shiny })
    assert(model and model:IsA("Model") and model.PrimaryPart, "The cosmetic mount needs a root.")
    assert(model:FindFirstChildWhichIsA("Animator", true), "The cosmetic mount needs an Animator.")
    assert(typeof(info.Offset) == "CFrame" and typeof(info.RideHeight) == "number", "The riding fit is missing.")
    assert(info.RideHeight == info.RideHeight and math.abs(info.RideHeight) < math.huge, "Invalid riding height.")

    local animations = model:FindFirstChild("Animations")
    for _, name in { "Idle", "Walk", "Run", "PlayerIdle", "PlayerWalk", "PlayerRun" } do
        local animation = animations and animations:FindFirstChild(name)
        assert(
            animation
                and animation:IsA("Animation")
                and animation.AnimationId ~= ""
                and animation.AnimationId ~= "rbxassetid://0",
            "Missing cosmetic mount animation: " .. name
        )
    end

    assert(definition.Movement == "Player" or definition.Movement == "Custom", "Invalid cosmetic movement mode.")
    if definition.Movement == "Custom" then
        assert(
            typeof(definition.WalkSpeed) == "number" and definition.WalkSpeed > 0 and definition.WalkSpeed < math.huge,
            "Invalid walking speed."
        )
        assert(
            typeof(definition.SprintSpeed) == "number"
                and definition.SprintSpeed > 0
                and definition.SprintSpeed < math.huge,
            "Invalid sprint speed."
        )
    end
end

function MountClass.RefreshCosmetic(self: Class)
    local unitId, unitData, definition = self:GetCosmeticSelection()
    local character = self.Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local desiredId = definition and ("Cosmetic_" .. unitId) or nil
    local currentId = self:GetRidingMountId()

    if
        self.CosmeticUnitId == unitId
        and desiredId
        and currentId == desiredId
        and self.MountData
        and self.MountData.Asset == definition.Asset
        and self.MountData.Shiny == unitData.Shiny
        and self.RideCharacter == character
        and character
        and character:FindFirstChild("Mount_" .. desiredId)
        and humanoid
        and humanoid.Health > 0
    then
        return
    end

    -- Invalidate any asset lookup still finishing for the previous selection.
    self.RideRevision += 1
    if self.CosmeticUnitId or (definition and currentId) then
        self:StopRiding()
    end
    self.Player:SetAttribute("CosmeticMountUnitId", if definition then unitId else nil)
    if not definition or not humanoid or humanoid.Health <= 0 then
        return
    end

    local revision = self.RideRevision
    local success, failure = pcall(self.ValidateCosmeticMount, self, unitData.Asset, unitData)
    if not success then
        warn("Cosmetic mount could not be restored: " .. tostring(failure))
        return
    end
    if self.RideRevision ~= revision or self.Player.Character ~= character then
        return
    end
    self:StartRide(desiredId, {
        Asset = definition.Asset,
        Shiny = unitData.Shiny
    }, {
        CosmeticUnitId = unitId,
        CosmeticUnit = unitData.Asset
    })
end

function MountClass.GetRidingMountId(self: Class)
    return self.Replica.Data.RidingMountId
end

function MountClass.StartRiding(self: Class, slotIndex: number)
    if self:HasCosmeticMount() then
        return false
    end
    if self:GetRidingMountId() then
        return false
    end

    if Nodes.IS_PLAYER_EMOTING:InvokeSelf(self.Player) then
        return false
    end

    if self.ParticipantOf and self.ParticipantOf[self.Player] then
        return false
    end

    local mountId = self.PlayerClass:GetMountIdFromIndex(slotIndex)
    if not mountId then
        return false
    end

    local mountData = self.PlayerClass:GetMountData(mountId)
    if not mountData then
        return false
    end
    return self:StartRide(mountId, mountData, {})
end

-- Both entry points resolve their data on the server; clients cannot supply a ride
-- descriptor.
function MountClass.StartRide(self: Class, mountId: string, mountData: {}, params: {})
    if self:GetRidingMountId() then
        return false
    end
    self.RideRevision += 1
    local revision = self.RideRevision

    local character = self.Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChild("Humanoid")
    if not character or not root or not humanoid or humanoid.Health <= 0 then
        return false
    end

    local mountModel = AssetLoader:GetAssetModel(mountData.Asset, mountData)
    local mountInfo = Information:GetAsset(mountData.Asset)
    if not mountModel or not mountInfo or not mountModel.PrimaryPart then
        return false
    end
    if revision ~= self.RideRevision or character ~= self.Player.Character or humanoid.Health <= 0 then
        return false
    end
    if params.CosmeticUnitId then
        local selectedId, selectedUnit, definition = self:GetCosmeticSelection()
        if
            selectedId ~= params.CosmeticUnitId
            or not definition
            or definition.Asset ~= mountData.Asset
            or selectedUnit.Shiny ~= mountData.Shiny
        then
            return false
        end
    end

    self.MountData = mountData
    self.RideCharacter = character
    self.CosmeticUnitId = params.CosmeticUnitId
    self.RideStartTime = workspace:GetServerTimeNow()
    params.StartTime = self.RideStartTime

    mountModel = mountModel:Clone()
    mountModel.Name = "Mount_" .. mountId
    mountModel:AddTag("Mount")
    mountModel:SetAttribute("RideStartTime", params.StartTime)
    if params.CosmeticUnitId then
        mountModel:SetAttribute("CosmeticMount", true)
    end

    for _, part in mountModel:GetDescendants() do
        if part:IsA("BasePart") then
            part.Anchored = false
            if params.CosmeticUnitId then
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
            end
            -- part.CanCollide = false
            part.Massless = true
        end
    end
    -- Utils:SetCollisionGroup(mountModel, "NonCollideable")

    local mountWeldCharacterPartName = mountInfo.WeldCharacterPartName
    local weldTo = mountWeldCharacterPartName and character[mountWeldCharacterPartName] or root

    mountModel:PivotTo(weldTo.CFrame * (mountInfo.Offset or CFrame.new()) * mountModel.PrimaryPart.PivotOffset)

    local weldMountPart = mountInfo.PlayerWeldPart and mountModel[mountInfo.PlayerWeldPart] or mountModel.PrimaryPart

    local weld = Instance.new("Weld")
    weld.Name = "MountWeld"
    weld.Part0 = weldTo
    weld.Part1 = weldMountPart
    weld.C0 = weldTo.CFrame:Inverse() * weldMountPart.CFrame
    weld.C1 = CFrame.new()
    weld.Parent = weldMountPart

    mountModel.Parent = character
    mountModel.PrimaryPart:SetNetworkOwner(self.Player)

    self.SeatOccupants = {}
    for _, seatPartName in mountInfo.PassengerSeatParts or {} do
        local seatPart = mountModel:FindFirstChild(seatPartName, true)
        if not seatPart then
            continue
        end

        seatPart:AddTag("Interactable")
        seatPart:SetAttribute("ActionText", "Hop On")
        seatPart:SetAttribute("ObjectText", mountInfo.DisplayName or mountId)
        seatPart:SetAttribute("MaxActivationDistance", 8)
        seatPart:SetAttribute("SeatName", seatPartName)
        seatPart:AddTag("MountSeat")

        self.MountMaid:GiveTask(function()
            seatPart:RemoveTag("Interactable")
            seatPart:RemoveTag("MountSeat")
        end)
    end

    self.MountMaid:Add(mountModel)
    self.MountMaid:GiveTask(humanoid.Died:Connect(function()
        self:StopRiding()
    end))
    self.Replica:Set({ "RidingMountId" }, mountId)

    -- Retain cosmetic ride details for clients that join after it started.
    self.Replica:Set(
        { "CosmeticRide" },
        if params.CosmeticUnitId
            then {
                Id = mountId,
                Data = mountData,
                Parameters = params
            }
            else nil
    )
    Nodes.MOUNT_RIDE_START:FireAllClients(self.Player, mountId, mountData, params)

    return true
end

local function makeCharacterMassless(character: Model): () -> ()
    local originals = {}
    for _, part in character:GetDescendants() do
        if part:IsA("BasePart") then
            originals[part] = { Massless = part.Massless, CanCollide = part.CanCollide }
            part.Massless = true
            part.CanCollide = false
        end
    end

    return function()
        for part, original in originals do
            if part and part.Parent then
                part.Massless = original.Massless
                part.CanCollide = original.CanCollide
            end
        end
    end
end

function MountClass.AddParticipant(self: Class, participant: Player, mountModel: Model, seatName: string): boolean
    if not self:GetRidingMountId() then
        return false
    end
    if not self.SeatOccupants or self.SeatOccupants[seatName] then
        return false
    end
    if self:IsParticipant(participant) then
        return false
    end

    local seatPart = mountModel:FindFirstChild(seatName, true)
    if not seatPart then
        return false
    end

    local character = participant.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChild("Humanoid")
    if not root or not humanoid then
        return false
    end

    if (root.Position - seatPart.Position).Magnitude > 16 then
        return false
    end -- basic anti-exploit range check

    Utils:OptimizeHumanoid(humanoid)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, true)
    humanoid.PlatformStand = true

    root:PivotTo(seatPart.CFrame)

    local restoreMassless = makeCharacterMassless(character)

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = seatPart
    weld.Part1 = root
    weld.Parent = root
    root:SetNetworkOwner(self.Player) -- see network ownership note below

    local participantMaid = Maid.new()
    participantMaid:GiveTask(weld)
    participantMaid:GiveTask(restoreMassless)
    participantMaid:GiveTask(humanoid.Died:Connect(function()
        self:RemoveParticipant(participant)
    end))
    participantMaid:GiveTask(participant.CharacterAdded:Connect(function()
        self:RemoveParticipant(participant)
    end))
    participantMaid:GiveTask(function()
        if weld and weld.Parent then
            weld:Destroy()
        end -- safety ig? bug this could help
        if humanoid and humanoid.Parent then
            humanoid.PlatformStand = false
        end
        Utils:ResetHumanoid(humanoid, Information.PlayerDefaultSpeed, Information.PlayerDefaultJumpPower)
        if root and root.Parent then
            root:SetNetworkOwner(participant)
        end
    end)

    self.SeatOccupants[seatName] = { Player = participant, Maid = participantMaid }
    self.MountMaid:GiveTask(participantMaid) -- driver dismounting cleans every passenger automatically

    Nodes.MOUNT_PARTICIPANT_ADDED:FireAllClients(
        self.Player,
        participant,
        seatName,
        self:GetRidingMountId(),
        self.MountData,
        {
            StartTime = self.RideStartTime
        }
    )
    return true
end

function MountClass.RemoveParticipant(self: Class, participant: Player): boolean
    if not self.SeatOccupants then
        return false
    end
    for seatName, occupant in self.SeatOccupants do
        if occupant.Player == participant then
            occupant.Maid:Destroy()
            self.SeatOccupants[seatName] = nil

            if self.ParticipantOf then
                self.ParticipantOf[participant] = nil
            end

            Nodes.MOUNT_PARTICIPANT_REMOVED:FireAllClients(self.Player, participant, seatName, self:GetRidingMountId())
            return true
        end
    end

    return false
end

function MountClass.IsParticipant(self: Class, participant: Player): boolean
    if not self.SeatOccupants then
        return false
    end
    for _, occupant in self.SeatOccupants do
        if occupant.Player == participant then
            return true
        end
    end
    return false
end

function MountClass.StopRiding(self: Class)
    self.RideRevision += 1
    local mountId = self:GetRidingMountId()
    if not mountId then
        return false
    end

    if self.SeatOccupants then
        for _, occupant in self.SeatOccupants do
            self:RemoveParticipant(occupant.Player)
        end
    end

    self.MountMaid:DoCleaning()
    self.SeatOccupants = {}
    self.CosmeticUnitId = nil
    self.RideCharacter = nil
    self.Replica:Set({ "CosmeticRide" }, nil)
    self.Replica:Set({ "RidingMountId" }, nil)

    Nodes.MOUNT_RIDE_STOP:FireAllClients(self.Player, mountId, self.RideStartTime)

    return true
end

function MountClass.Destroy(self: Class)
    self:StopRiding()
    self.MountMaid:Destroy()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return MountClass
