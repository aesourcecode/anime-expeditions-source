local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)

local MountController = {}
MountController.__index = MountController

export type Class = typeof(setmetatable(
    {} :: {
        MountName: string,
        MountId: string,
        MountData: {},
        MountInfo: {},

        TimeManager: TimeManager.Class,

        Player: Player,
        IsLocalPlayer: boolean,

        EquipMaid: Maid.Class,
        Maid: Maid.Class
    },
    MountController
))

function MountController.new(mountName: string, mountId: string, mountData: {}, params: {})
    local self: Class = setmetatable({
        MountName = mountName,
        MountId = mountId,
        MountData = mountData,
        MountInfo = Information:GetAsset(mountName),
        Parameters = params,

        TimeManager = TimeManager.new(),

        Player = nil,
        IsLocalPlayer = false,

        EquipMaid = Maid.new(),
        Maid = Maid.new()
    }, MountController)

    self.Maid:GiveTask(self.EquipMaid)
    self.Maid:GiveTask(self.TimeManager)
    self.Maid:GiveTask(function()
        if self.IsLocalPlayer then
            task.defer(function()
                Nodes.SPRINT_REQUEST:FireSelf(true)
            end)
        end
    end)

    return self
end

function MountController.SetupCustomInput(self: Class) end

-- Called when player starts riding
function MountController.OnMountStart(self: Class, player: Player)
    self.Player = player
    self.IsLocalPlayer = (player == Players.LocalPlayer)

    if self.IsLocalPlayer then
        self:SetupCustomInput()
        self:ApplyLocalEffects()
    end
end

-- Called when player stops riding
function MountController.OnMountStop(self: Class)
    self.EquipMaid:DoCleaning()
end

-- Apply effects only to the local player
function MountController.ApplyLocalEffects(self: Class)
    local character = self.Player.Character
    local humanoid = character and character:FindFirstChild("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not humanoid or not root then
        return
    end

    humanoid.WalkSpeed = 25

    self.EquipMaid:GiveTask(function()
        humanoid.WalkSpeed = Information.PlayerDefaultSpeed
    end)
end

function MountController.SyncTrackToRideStart(self: Class, track: AnimationTrack?)
    if not track or not track.Looped or not self.Parameters.StartTime then
        return
    end
    local function trySync(): boolean
        local length = track.Length
        if not length or length <= 0 then
            return false
        end
        local elapsed = workspace:GetServerTimeNow() - self.Parameters.StartTime
        track.TimePosition = elapsed % length
        return true
    end

    if trySync() then
        return
    end

    local connection
    connection = RunService.Heartbeat:Connect(function()
        if not track or not track.Parent then
            connection:Disconnect()
            return
        end
        if trySync() then
            connection:Disconnect()
        end
    end)
    self.EquipMaid:GiveTask(connection)
end

function MountController.OnParticipantStart(
    self: Class,
    participant: Player,
    mountModel: Model,
    seatPart: BasePart,
    seatName: string
)
    self.Player = participant
    self.IsLocalPlayer = (participant == Players.LocalPlayer)
    self.IsParticipant = true
    if self.IsLocalPlayer then
        self:SetupParticipantEffects(mountModel, seatPart, seatName)
    end
end

function MountController.OnParticipantStop(self: Class)
    self.EquipMaid:DoCleaning()
end

function MountController.SetupParticipantEffects(
    self: Class,
    mountModel: Model,
    seatPart: BasePart,
    seatName: string
)
end

function MountController.Destroy(self: Class)
    if self.IsParticipant then
        self:OnParticipantStop()
    else
        self:OnMountStop()
    end
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return MountController
