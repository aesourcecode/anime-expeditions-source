local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Pool = require(script:WaitForChild("Pool"))
local CameraShakerModule = require(script:WaitForChild("CameraShaker"))

--[[
I removed most of stuff from this, because shit was taking 2 damn seconds to load on
client which caused issue with nodes... Also alot of stuff was just useless. Old module
here btw ServerStorage.OldUtilsModules.Effects
]]

local Effects = {}
Effects.POOL_ALLOCATION = 3 -- Default pooling allocation, can be changed!

-- Sounds
Effects.SoundEffect = Pool.new(
    function()
        local sound = Instance.new("Sound")
        sound.Parent = nil
        return sound
    end,
    2,
    function(sound)
        for _, child in sound:GetChildren() do
            child:Destroy()
        end
        sound.Parent = nil
    end
)

Effects.SoundEffectInPosition = Pool.new(
    function()
        local part = Instance.new("Part")
        part.Size = Vector3.new(1, 1, 1)
        part.CastShadow = false
        part.Transparency = 1
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Massless = true
        part.CFrame = CFrame.new(1e10, 1e10, 1e10)
        part.Parent = nil
        local sound = Instance.new("Sound")
        sound.Parent = part
        return part
    end,
    2,
    function(part)
        for _, child in part.Sound:GetChildren() do
            child:Destroy()
        end
        part.CFrame = CFrame.new(1e10, 1e10, 1e10)
        part.Parent = nil
    end
)

function Effects:PlaySoundEffect(SoundName: string, Parent)
    task.spawn(function()
        local soundReference = SoundService:FindFirstChild(SoundName, true)
        if not soundReference then
            return
        end

        local sound = self.SoundEffect:Get()
        sound.SoundId = soundReference.SoundId
        sound.Volume = soundReference.Volume
        sound.PlaybackSpeed = soundReference.PlaybackSpeed
        sound.PlaybackRegion = soundReference.PlaybackRegion
        sound.PlaybackRegionsEnabled = soundReference.PlaybackRegionsEnabled

        for _, child in soundReference:GetChildren() do
            child:Clone().Parent = sound
        end
        sound.Parent = Parent
            or (RunService:IsClient()) and Players.LocalPlayer.PlayerGui:FindFirstChildOfClass("ScreenGui")
            or nil
        if not sound.IsLoaded then
            sound.Loaded:Wait()
        end
        sound:Play()
        task.wait(1 + soundReference.TimeLength)
        self.SoundEffect:Release(sound)
    end)
end

function Effects:PlaySoundEffectInPosition(SoundName: string, Position: Vector3 | CFrame)
    task.spawn(function()
        if typeof(SoundName) == "table" then
            SoundName = SoundName[math.random(1, #SoundName)]
        end

        local soundReference: Sound = SoundService:FindFirstChild(SoundName, true)
        if not soundReference then
            return
        end

        local soundPart = self.SoundEffectInPosition:Get()
        local sound: Sound = soundPart.Sound
        sound.SoundId = soundReference.SoundId
        sound.Volume = soundReference.Volume
        sound.PlaybackSpeed = soundReference.PlaybackSpeed
        sound.PlaybackRegion = soundReference.PlaybackRegion
        sound.PlaybackRegionsEnabled = soundReference.PlaybackRegionsEnabled

        for _, child in soundReference:GetChildren() do
            child:Clone().Parent = soundPart.Sound
        end

        soundPart.CFrame = (typeof(Position) == "CFrame") and Position or CFrame.new(Position)
        soundPart.Parent = workspace.Filter

        if not soundPart.Sound.IsLoaded then
            soundPart.Sound.Loaded:Wait()
        end
        soundPart.Sound:Play()
        task.wait(soundPart.Sound.TimeLength)
        self.SoundEffect:Release(soundPart)
    end)
end

function Effects:GetCustomPool(SpawnFunction: any, Amount: number?, ReleaseFunction: any)
    return Pool.new(SpawnFunction, Amount or 3, ReleaseFunction)
end

-- Camera Shaker
local CameraShaker = nil
local CanCameraShake = true

function Effects:InitializeCameraShaker()
    if RunService:IsClient() then
        local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
        task.spawn(function()
            Nodes.BIND_SETTING:InvokeSelf("CameraShakeEnabled", function(doShow: boolean)
                CanCameraShake = doShow
            end)
        end)

        if not CameraShaker then
            local camera = game.Workspace.CurrentCamera

            CameraShaker = CameraShakerModule.new(Enum.RenderPriority.Camera.Value + 20, function(shakeCf)
                camera.CFrame = camera.CFrame * shakeCf
            end)
        end
    end
end

function Effects:GetCameraShaker(ignoreSetting: boolean?): typeof(CameraShaker)?
    if not CameraShaker then
        Effects:InitializeCameraShaker()
    end

    if (CanCameraShake or ignoreSetting) and CameraShaker then
        return CameraShaker
    end
end

return Effects
