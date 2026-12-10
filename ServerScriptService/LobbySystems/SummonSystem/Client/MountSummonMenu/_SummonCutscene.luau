-- // Services
local PlayersService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- // Folders
local Assets = ReplicatedStorage:WaitForChild("Assets")
local CutscenesAssets = Assets:WaitForChild("Cutscenes")
local SummonAssets = CutscenesAssets:WaitForChild("Summon")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- // Modules
local Effects = require(Shared:WaitForChild("Utils"):WaitForChild("Effects"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Signals = require("@packages/Signal")
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Utils = require(Shared:WaitForChild("Utils"))

-- // Assets
local Meshes = SummonAssets.Meshes
local Animations = SummonAssets.Animations

local Animation = {}
Animation.__index = Animation

-- // Types
export type Class = typeof(setmetatable(
    {} :: {
        Progress: number,
        EffectsFolder: Folder,
        Player: Player,
        Camera: Camera,

        PlaybackSpeed: number,
        RollResult: {},

        Maid: Maid.Class,
        TimeManager: TimeManager.Class,

        Ended: Signals.Signal<>,
        Destroyed: Signals.Signal<>,
        ProgressChanged: Signals.Signal<number>
    },
    Animation
))

export type CutsceneParams = {
    RollResult: {},
    PlaybackSpeed: number?,
    CanSkip: boolean?
}

function Animation.New(params: CutsceneParams): Class
    local self = setmetatable({
        CanSkip = params.CanSkip or false,
        Progress = 0,

        EffectsFolder = game.Workspace.CurrentCamera,
        Player = PlayersService.LocalPlayer,
        Camera = game.Workspace.CurrentCamera,

        PlaybackSpeed = params.PlaybackSpeed or 1,
        RollResult = params.RollResult,

        Maid = Maid.new(),
        TimeManager = TimeManager.new(1),

        -- Signals
        Ended = Signals.new(),
        Destroyed = Signals.new(),
        ProgressChanged = Signals.new()
    }, Animation)

    self.TimeManager:SetSpeed(self.PlaybackSpeed)
    return self
end

function Animation.YieldUntilNextStep(self: Class, maxTime: number?, minTime: number?): ()
    local progress = self.Progress
    local startTime = self.TimeManager.Time

    while task.wait() do
        if minTime and self.TimeManager.Time - startTime < minTime then
            progress = self.Progress
            continue
        end

        if maxTime and self.TimeManager.Time - startTime >= maxTime then
            break
        end

        if progress ~= self.Progress then
            break
        end
    end
end

function Animation.Start(self: Class)
    local mainThread = task.spawn(function()
        -- Preload anims
        self:PreloadStuff()

        -- Transition IN
        local transitionTime = self.TimeManager:GetScaledTime(0.3)
        Nodes.PROMPT_SCREEN_TRANSITION:InvokeSelf(transitionTime, script.Name .. "FadeIn")

        self.Maid.Transition = function()
            Nodes.PROMPT_CLOSE:InvokeSelf(script.Name .. "FadeIn")
        end

        self.TimeManager:wait(0.6)
        self.Maid.Transition = nil

        -- Camera Shaker
        local camShaker = Effects:GetCameraShaker()

        camShaker:Start()
        self.Maid:Add(function()
            camShaker:Stop()
        end)

        -- Hide Gui
        Nodes.HIDE_GUI:FireSelf({ "ScreenTransition" }, { "ScreenDim" })
        self.Maid:GiveTask(function()
            Nodes.SHOW_GUI:FireSelf()
        end)

        -- Hide Effects
        local toReset = Utils:DisableEffects()
        self.Maid:Add(function()
            Utils:EnableEffects(toReset)
        end)

        -- Disable Movement
        self.Maid:Add(Utils:DisableMovement())

        -- DoF
        local DoF = Instance.new("DepthOfFieldEffect", self.Camera)
        DoF.InFocusRadius = 6
        self.Maid:Add(DoF)

        -- Variables
        local cameraOffset = CFrame.new()

        local function ChestRattle(Rarity, Chest, Camera)
            self.Maid.Rattle = task.spawn(function()
                local folderr = Chest:FindFirstChild("Radiation")
                for i, v in pairs(folderr:GetChildren()) do
                    v:Destroy()
                end

                local RattleEmit = Meshes.Shake:FindFirstChild(Rarity):Clone()
                RattleEmit.Parent = self.EffectsFolder
                RattleEmit.CFrame = Chest:GetPivot() + Vector3.new(0, 1, 0)
                self.Maid:Add(RattleEmit)
                self.TimeManager:Emit(RattleEmit)

                local BGEnable = Meshes.ShakeRadiation:FindFirstChild(Rarity):Clone()
                BGEnable.Parent = Chest:FindFirstChild("Radiation")
                BGEnable.CFrame = Chest:GetPivot() + Vector3.new(0, 1, 0)

                self.TimeManager:Toggle(BGEnable, true)
                camShaker:ShakeOnce(9, 6, 0.3, 0.6)

                self.TimeManager:wait(0.1)
                local chestRattleanimnew = self.TimeManager:PlayAnimation(Chest, Animations.Rattle)
                self.Maid.CurrentTrack = chestRattleanimnew

                self.TimeManager:Emit(Camera.ShakeFlares:FindFirstChild(Rarity))
            end)
        end

        local function ChestOpen(Rarity, Chest, Camera)
            local OpenAnim =
                self.TimeManager:PlayAnimation(Chest, Animations.ChestGeeking, Enum.AnimationPriority.Action2)
            camShaker:ShakeOnce(7, 11, 0.6, 2.2)

            self.TimeManager:wait(0.7)
            self.TimeManager:Emit(Chest.PrimaryPart:FindFirstChild("Swirling"):FindFirstChild(Rarity))

            self.TimeManager:wait(0.6)
            self.TimeManager:Emit(Camera.Start)

            local OpenAnim = self.TimeManager:PlayAnimation(Chest, Animations.ChestOpen, Enum.AnimationPriority.Action4)
            local tweenInfo = self.TimeManager.TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            local tween = self.TimeManager.TweenService:Create(self.Camera, tweenInfo, { FieldOfView = 90 })
            tween:Play()
            cameraOffset = CFrame.new(0, 0.2, 0)

            local chestRattleanimnew =
                self.TimeManager:PlayAnimation(Chest, Animations.ChestOpened, Enum.AnimationPriority.Action3)
            local Rev = Meshes.AtChest:FindFirstChild(Rarity):Clone()
            Rev.Parent = Chest:FindFirstChild("Radiation")
            Rev.CFrame = Chest:GetPivot() + Vector3.new(0, 2, 0)
            Rev.CFrame = Rev.CFrame + (Rev.CFrame.RightVector * 1.8)
            self.TimeManager:Toggle(Rev, true)
        end

        local CutsceneParts = Meshes.Cutscene:Clone()
        CutsceneParts.Parent = self.EffectsFolder

        local offset = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, 0)
        local pivotCFrame = self.Camera.CFrame

        CutsceneParts:PivotTo(pivotCFrame * offset)
        self.Maid:Add(CutsceneParts)

        local Camera = CutsceneParts.LeCam
        local chest = CutsceneParts.CHEST

        local camanim = self.TimeManager:PlayAnimation(Camera, Animations.Cam, Enum.AnimationPriority.Action4)
        self.Maid:Add(camanim)

        local cheststart = self.TimeManager:PlayAnimation(chest, Animations.ChestStart, Enum.AnimationPriority.Action4)
        self.Maid:Add(cheststart)

        local chestidle = self.TimeManager:PlayAnimation(chest, Animations.ChestRattleIdle, Enum.AnimationPriority.Idle)
        chestidle.Looped = true
        self.Maid:Add(chestidle)

        -- Lock camera
        local oldCameraFOV = self.Camera.FieldOfView
        local oldCameraCFrame = self.Camera.CFrame

        self.Camera.CameraType = Enum.CameraType.Scriptable
        self.Camera.FieldOfView = 80

        self.Maid:Add(function()
            self.Camera.CameraType = Enum.CameraType.Custom
            self.Camera.FieldOfView = oldCameraFOV
            self.Camera.CFrame = oldCameraCFrame
        end)

        RunService:BindToRenderStep("CameraAnimation", Enum.RenderPriority.Camera.Value + 10, function()
            if self.Camera.CameraType == Enum.CameraType.Scriptable and Camera.Parent ~= nil then
                self.Camera.CFrame = Camera.Cam.CFrame * cameraOffset
            end
        end)

        self.Maid:Add(function()
            RunService:UnbindFromRenderStep("CameraAnimation")
        end)

        -- Appear
        self.TimeManager:wait(0.16)
        self.TimeManager:Emit(Camera.Cam.Start)
        self.TimeManager:Emit(CutsceneParts.FX.Chestplacedown)

        -- Look to the side 1
        self.TimeManager:wait(0.71)
        self.TimeManager:Emit(CutsceneParts.FX.Looky)

        -- Look to the side 2
        self.TimeManager:wait(1)
        self.TimeManager:Emit(CutsceneParts.FX.Looky)

        self.TimeManager:AdjustSpeed(cheststart, 1.5)
        self.TimeManager:AdjustSpeed(camanim, 1.5)

        -- Rattle Animation
        self:YieldUntilNextStep(1 / 1.5, 0.6 / 1.5)
        self.TimeManager:AdjustSpeed(camanim, 0)

        for i, rarity in self.RollResult do
            if i == 1 then
                self:YieldUntilNextStep(0.5, 0.2)
            else
                self:YieldUntilNextStep(1.5, 0.2)
            end

            ChestRattle(rarity, chest, Camera.Cam)
        end

        -- Open Animation
        ChestOpen(self.RollResult[#self.RollResult], chest, Camera.Cam)
        self:YieldUntilNextStep(2, 1)
        self.TimeManager:AdjustSpeed(camanim, 0.4)
        camShaker:StopSustained()

        -- Transition OUT
        local transitionTime = self.TimeManager:GetScaledTime(0.3)
        Nodes.PROMPT_SCREEN_TRANSITION:InvokeSelf(transitionTime, script.Name .. "FadeOut")
        self.Maid.Transition = function()
            Nodes.PROMPT_CLOSE:InvokeSelf(script.Name .. "FadeOut")
        end

        self.TimeManager:wait(0.6)
        self.Maid.Transition = nil
        self.Ended:Fire()
        self:Destroy()
    end)

    self.Maid:Add(mainThread)
end

function Animation.Pause(self: Class) end

function Animation.Next(self: Class)
    self.Progress += 1
    self.ProgressChanged:Fire(self.Progress)
end

function Animation.ChangeSpeed(self: Class, speed: number)
    self.TimeManager:SetSpeed(speed)
end

function Animation.ResetSpeed(self: Class)
    self.TimeManager:SetSpeed(self.PlaybackSpeed)
end

function Animation.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Animation
