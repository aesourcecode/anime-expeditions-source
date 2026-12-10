-- // Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- // Folders
local Assets = ReplicatedStorage:WaitForChild("Assets")
local CutscenesAssets = Assets:WaitForChild("Cutscenes")
local SummonAssets = CutscenesAssets:WaitForChild("Summon")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- // Modules
local CutsceneClass = require(Shared:WaitForChild("CutsceneClass"))
local Effects = require(Shared:WaitForChild("Utils"):WaitForChild("Effects"))
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

-- // Assets
local Meshes = SummonAssets.Meshes
local Animations = SummonAssets.Animations

local SummonCutscene = {}
SummonCutscene.__index = SummonCutscene

function SummonCutscene.New(params: CutsceneClass.CutsceneParams): CutsceneClass.Class
    local self = setmetatable(CutsceneClass.New(params), SummonCutscene)
    setmetatable(SummonCutscene, CutsceneClass)
    return self
end

function SummonCutscene.PreloadStuff(self: CutsceneClass.Class)
    local rig = Meshes.Cutscene.CHEST:Clone()
    rig.Parent = game.Workspace.CurrentCamera
    rig:PivotTo(CFrame.new(0, -1000, 0))
    for i, v in Animations:GetChildren() do
        local anim: AnimationTrack = self.TimeManager:PlayAnimation(rig, v, Enum.AnimationPriority.Action4, false)
        self.TimeManager:AdjustSpeed(anim, 1000)
    end
    task.wait(0.1)
    rig:Destroy()
end

function SummonCutscene.Animation(self: CutsceneClass.Class): ()
    -- Preload anims
    self:PreloadStuff()

    -- Transition IN
    local transitionTime = self.TimeManager:GetScaledTime(0.3)
    local cleanup = Utils:Transition(transitionTime)
    self.Maid.TransitionCleanup = cleanup

    self.TimeManager:wait(0.6)
    self.Maid.TransitionCleanup = nil

    -- Camera Shaker
    local camShaker = Effects:GetCameraShaker(true)
    camShaker:Start()
    self.Maid:Add(function()
        camShaker:Stop()
    end)

    -- Hide Gui
    Nodes.HIDE_GUI:FireSelf({ "ScreenTransition", "Prompt" }, { "ScreenDim" })
    self.Maid:GiveTask(function()
        Nodes.SHOW_GUI:FireSelf()
    end)

    -- Hide billboards
    local cleanup = Utils:DisableBillboards()
    self.Maid:Add(cleanup)

    -- Hide Effects
    local toReset = Utils:DisableEffects()
    self.Maid:Add(function()
        Utils:EnableEffects(toReset)
    end)

    -- Disable Movement
    self.Maid:Add(Utils:DisableMovement())

    -- DoF
    local DoF = Instance.new("DepthOfFieldEffect", self.Camera)
    DoF.FarIntensity = 1
    DoF.NearIntensity = 0
    DoF.InFocusRadius = 4
    self.Maid:Add(DoF)

    -- Variables
    local cameraOffset = CFrame.new(0, 0.2, 0)

    local function ChestRattle(Rarity, Chest, Camera)
        local thread = task.spawn(function()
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

        self.Maid.Rattle = function()
            pcall(task.cancel, thread)
            thread = nil
        end
    end

    local function ChestOpen(Rarity, Chest, Camera)
        local OpenAnim = self.TimeManager:PlayAnimation(Chest, Animations.ChestGeeking, Enum.AnimationPriority.Action2)
        camShaker:ShakeOnce(7, 11, 0.6, 2.2)

        self.TimeManager:wait(0.7)
        self.TimeManager:Emit(Chest.PrimaryPart:FindFirstChild("Swirling"):FindFirstChild(Rarity))

        self.TimeManager:wait(0.6)
        self.TimeManager:Emit(Camera.Start)

        local OpenAnim = self.TimeManager:PlayAnimation(Chest, Animations.ChestOpen, Enum.AnimationPriority.Action4)
        local tweenInfo = self.TimeManager.TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        local tween = self.TimeManager.TweenService:Create(self.Camera, tweenInfo, { FieldOfView = 80 })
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
    self.Camera.FieldOfView = 75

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

    -- Rarity distribution
    local maxRarities = 3
    local rarityList = {}

    local rarityOrder = Information.OrderedRarities
    local rollResult = self.ExtraData.RollResult
    local highestRarity = "Rare"
    local highestOrder = 1

    for _, result in rollResult do
        local unitName = result.Asset
        local rarity = Information:GetAssetRarity(unitName)

        local order = table.find(rarityOrder, rarity)
        if order and order > highestOrder then
            highestRarity = rarity
            highestOrder = order
        end
    end

    for i = maxRarities - 1, 0, -1 do
        local index = highestOrder - i
        if index < 1 then
            index = 1
        end
        rarityList[#rarityList + 1] = rarityOrder[index]
    end

    -- Display Rattle
    for i, rarity in rarityList do
        if i == 1 then
            self:YieldUntilNextStep(0.5, 0.2)
        else
            self:YieldUntilNextStep(1.5, 0.2)
        end

        ChestRattle(rarity, chest, Camera.Cam)
    end

    -- Open Animation
    ChestOpen(rarityList[#rarityList], chest, Camera.Cam)
    local thread = self.TimeManager:Delay(1, function()
        local speed = 0.4
        camShaker:StopSustained()
        self.TimeManager:AdjustSpeed(camanim, speed)

        local nested = task.spawn(function()
            while true do
                self.TimeManager:wait(2)
                speed = -speed
                self.TimeManager:AdjustSpeed(camanim, speed)
            end
        end)
        self.Maid:Add(nested)
    end)
    self.Maid:Add(thread)
    self:YieldUntilNextStep(0.4, 0)

    -- Clean up
    self.Ended:Fire()
    self:Destroy()

    -- Show obtained units
    local promptId = "SummonAnimation"
    local cleanup = Utils:DisplaySummonResult(rollResult, true, promptId)
end

return SummonCutscene
