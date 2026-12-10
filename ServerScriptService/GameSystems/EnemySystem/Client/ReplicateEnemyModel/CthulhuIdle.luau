-- Cthulhu's stationary idle follows the same replicated clock as its attacks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Geometry = require(Shared:WaitForChild("AttackGeometry"))
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local CthulhuIdle = {}

function CthulhuIdle.new(model, enemyReplica)
    if model:GetAttribute("CthulhuPresentation") ~= true then
        return nil
    end
    local folder = model:FindFirstChild("Animations")
    local animation = folder and folder:FindFirstChild("Idle")
    if not animation or not animation:IsA("Animation") or animation.AnimationId == "" then
        return nil
    end

    local ok, track = pcall(function()
        return Utils:PlayAnimation(model, animation, Enum.AnimationPriority.Idle, true, true, true)
    end)
    if not ok or not track then
        return nil
    end

    local maid = Maid.new()
    -- Functions
    local function setActive(active)
        if model:GetAttribute("CthulhuIdleActive") ~= active then
            model:SetAttribute("CthulhuIdleActive", active)
        end
    end
    local function stop()
        setActive(false)
        if track.IsPlaying then
            track:Stop(0)
        end
    end

    local function update()
        local enemyData = enemyReplica.Data
        if
            not enemyData
            or not enemyReplica:IsActive()
            or (type(enemyData.Health) == "number" and enemyData.Health <= 0)
        then
            maid:Destroy()
            return
        end

        -- The game may arrive after the enemy, or be unsubscribed independently.
        local gameId = tonumber(enemyData.GameID)
        local gameReplica = gameId and ReplicaClient.FromId(gameId)
        local gameData = gameReplica and gameReplica.Data
        local now = gameData
            and gameData.Active == true
            and Geometry.ClockTime(gameData.TelegraphClock, workspace:GetServerTimeNow())
        if not model.Parent or not now then
            stop()
            return
        end

        if not track.IsPlaying then
            track:Play(0, 1, 0)
        end
        if track.Length > 0 then
            -- Keep playing underneath Action4 attacks so they can release into idle.
            -- Absolute match time gives pause, speed changes and late joins one phase.
            track:AdjustSpeed(0)
            track.TimePosition = now % track.Length
            setActive(true)
        else
            setActive(false)
        end
    end

    -- Connections
    maid:Add(function()
        stop()
        track:Destroy()
    end)
    maid:Add(model.Destroying:Connect(function()
        maid:Destroy()
    end))
    maid:Add(track.Destroying:Connect(function()
        maid:Destroy()
    end))
    maid:Add(track.Stopped:Connect(function()
        setActive(false)
    end))

    maid:Add(RunService.PreAnimation:Connect(update))
    update()
    return maid
end

return CthulhuIdle
