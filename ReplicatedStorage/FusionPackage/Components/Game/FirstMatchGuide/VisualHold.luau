-- Removable client adapter. The server still owns all movement and game time. Pin
-- rendered enemies after the existing interpolation step, including models loaded during
-- the pause. Release the pins and original animation speeds together.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)

local VisualHold = {}
VisualHold.__index = VisualHold

function VisualHold.new(gameId: string)
    local self = setmetatable({ GameId = gameId, Models = {}, Tracks = {} }, VisualHold)
    self.Connection = Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(model, replica)
        self:Capture(model, replica)
    end)
    for id, replica in Nodes.GET_ACTIVE_ENEMIES:InvokeSelf() or {} do
        self:Capture(Nodes.GET_ENEMY_MODEL:InvokeSelf(id), replica)
    end
    RunService:BindToRenderStep("FirstMatchGuideVisualHold", Enum.RenderPriority.Last.Value, function()
        for model, held in self.Models do
            if not model.Parent or not model.PrimaryPart then
                self.Models[model] = nil
                continue
            end
            self:SyncPosition(model, held)
            model.PrimaryPart.CFrame = held.CFrame
            if held.Replica.Data then
                held.Replica.CFrame = held.CFrame
            end
            self:FreezeAnimations(model)
        end
    end)
    return self
end

function VisualHold.SyncPosition(self, model, held)
    local data = held.Replica.Data
    local forced = data and data.ForcedCFrame
    if not forced or held.ForcedCFrame == forced then
        return
    end
    -- Match EnemyUtils' model-height offset, keeping the visual and the guide's
    -- server-selected threat position aligned even after a test teleport.
    local offset = model:GetAttribute("Offset") or Vector3.new(0, 3 * model:GetScale(), 0)
    held.ForcedCFrame = forced
    held.CFrame = forced + offset
end

function VisualHold.FreezeAnimations(self, model)
    local animator = model:FindFirstChildWhichIsA("Animator", true)
    if not animator then
        return
    end
    for _, track in animator:GetPlayingAnimationTracks() do
        if self.Tracks[track] == nil then
            self.Tracks[track] = track.Speed
        end
        track:AdjustSpeed(0)
    end
end

function VisualHold.Capture(self, model, replica)
    if self.Destroyed or not model or not model.PrimaryPart or not replica or not replica.Data then
        return
    end
    if tostring(replica.Data.GameID) ~= self.GameId or self.Models[model] then
        return
    end
    self.Models[model] = { CFrame = model.PrimaryPart.CFrame, Replica = replica }
    self:SyncPosition(model, self.Models[model])
    model.PrimaryPart.CFrame = self.Models[model].CFrame
    self:FreezeAnimations(model)
end

function VisualHold.Destroy(self)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Connection:Disconnect()
    RunService:UnbindFromRenderStep("FirstMatchGuideVisualHold")
    for track, speed in self.Tracks do
        pcall(function()
            if track.IsPlaying and track.Speed == 0 then
                track:AdjustSpeed(speed)
            end
        end)
    end
    table.clear(self.Models)
    table.clear(self.Tracks)
end

return VisualHold
