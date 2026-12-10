local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))
local localPlayer = game.Players.LocalPlayer
const Yoffset = 5

local function updateRotation(visualModel: Model, replica: ReplicaClient.Replica, maid: Maid.Class)
    local currentStats = replica.Data.CurrentStats
    maid:Destroy()

    if not currentStats or not next(currentStats) then
        return
    end
    if currentStats.HitboxType ~= "Radial" then
        return
    end

    local animDirectory = visualModel:FindFirstChild("Animations")
    local animation = animDirectory and animDirectory:FindFirstChild("Fly")
    local owner = replica.Data.Owner

    if animation then
        local track = Utils:PlayAnimation(visualModel, animation, Enum.AnimationPriority.Action2, true)
        maid:Add(function()
            track:Stop()
            track:Destroy()
        end)
    end

    maid:Add(RunService.RenderStepped:Connect(function()
        local currentStats = replica.Data.CurrentStats
        if not currentStats or not next(currentStats) then
            return
        end
        if owner ~= localPlayer and not Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitsEnabled") then
            return
        end

        local radius = currentStats.Range or 10
        local duration = currentStats.SPA or 5
        local originPos = replica.Data.CFrame.Position

        local now = game.Workspace:GetServerTimeNow()
        local startTime = replica.Data.PlacedAt
        local goalCFrame = UnitUtils:GetRadialCFrame(originPos, radius, duration, startTime, now)
        visualModel:PivotTo(goalCFrame * CFrame.new(0, Yoffset, 0))
    end))
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local visualModel = unitModel:FindFirstChild("VisualModel") or unitModel

    local maid = Maid.new()
    replica.Maid:Add(maid)

    updateRotation(visualModel, replica, maid)

    replica.Maid:Add(replica:OnChange(function(action, path, newValue)
        if not newValue or typeof(newValue) ~= "table" then
            return
        end
        if not newValue.CurrentStats or typeof(newValue.CurrentStats) ~= "table" then
            return
        end
        if not newValue.CurrentStats.Range then
            return
        end
        updateRotation(visualModel, replica, maid)
    end))
end
