local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GeneralUtils = require(Shared:WaitForChild("Utils"))
local MaidModule = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local currentCamera = game.Workspace.CurrentCamera
local localPlayer = game.Players.LocalPlayer
local spectateMaid = MaidModule.new()
local cameraTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local CameraPriority = Enum.RenderPriority.Camera.Value

Nodes.UNIT_SPECTATE_MODES:Set({
    [1] = "Default",
    [2] = "Third Person",
    [3] = "Side View",
    [4] = "Front View",
    [5] = "First Person",
    [6] = "Top-down View"
})

local function bindToRenderStep(name: string, priority: Enum.RenderPriority, callback: () -> ())
    RunService:BindToRenderStep(name, priority, function()
        if localPlayer:GetAttribute("Freecam") then
            return
        end
        callback()
    end)
end

local spectatorModePresets = {
    [1] = function(unitModel: Model) -- default
        local rootCFrame = unitModel.PrimaryPart.CFrame
        local origin = rootCFrame * CFrame.new(0, 2, -5)
        currentCamera.CFrame = CFrame.lookAt(origin.Position, rootCFrame.Position)
        currentCamera.CameraSubject = unitModel
        currentCamera.CameraType = Enum.CameraType.Custom
    end,

    [2] = function(unitModel: Model) -- Dynamic third person
        local visualModel: Model = unitModel.VisualModel
        local unitTorso: Part = visualModel:FindFirstChild("Head") or unitModel.PrimaryPart
        local unitRootPart: Part = visualModel:FindFirstChild("HumanoidRootPart") or unitModel.PrimaryPart

        local tween
        local offset = CFrame.new(0, 1, 4)
        currentCamera.CameraType = Enum.CameraType.Scriptable

        bindToRenderStep("UnitSpectate", CameraPriority, function()
            local goalCFrame = CFrame.new((unitRootPart.CFrame * offset).Position, unitTorso.CFrame.Position)

            if tween then
                tween:Cancel()
            end
            tween = TweenService:Create(currentCamera, cameraTweenInfo, { CFrame = goalCFrame })
            tween:Play()
        end)

        spectateMaid.CurrentPreset = function()
            RunService:UnbindFromRenderStep("UnitSpectate")
            if tween then
                tween:Cancel()
            end
        end
    end,

    [3] = function(unitModel: Model) -- Side View
        local visualModel: Model = unitModel.VisualModel
        local unitTorso: Part = visualModel:FindFirstChild("Head") or unitModel.PrimaryPart
        local unitRootPart: Part = visualModel:FindFirstChild("HumanoidRootPart") or unitModel.PrimaryPart

        local tween
        local offset = CFrame.new(4, 1, 0) * CFrame.Angles(0, math.rad(90), 0)
        currentCamera.CameraType = Enum.CameraType.Scriptable

        bindToRenderStep("UnitSpectate", CameraPriority, function()
            local goalCFrame = CFrame.new((unitRootPart.CFrame * offset).Position, unitTorso.CFrame.Position)

            if tween then
                tween:Cancel()
            end
            tween = TweenService:Create(currentCamera, cameraTweenInfo, { CFrame = goalCFrame })
            tween:Play()
        end)

        spectateMaid.CurrentPreset = function()
            RunService:UnbindFromRenderStep("UnitSpectate")
            if tween then
                tween:Cancel()
            end
        end
    end,

    [4] = function(unitModel: Model) -- Dynamic Front Camera
        local visualModel: Model = unitModel.VisualModel
        local unitTorso: Part = visualModel:FindFirstChild("Head") or unitModel.PrimaryPart
        local unitRootPart: Part = visualModel:FindFirstChild("HumanoidRootPart") or unitModel.PrimaryPart

        local tween
        local offset = CFrame.new(0, 1, -4)
        currentCamera.CameraType = Enum.CameraType.Scriptable

        bindToRenderStep("UnitSpectate", CameraPriority, function()
            local goalCFrame = CFrame.new((unitRootPart.CFrame * offset).Position, unitTorso.CFrame.Position)

            if tween then
                tween:Cancel()
            end
            tween = TweenService:Create(currentCamera, cameraTweenInfo, { CFrame = goalCFrame })
            tween:Play()
        end)

        spectateMaid.CurrentPreset = function()
            RunService:UnbindFromRenderStep("UnitSpectate")
            if tween then
                tween:Cancel()
            end
        end
    end,

    [5] = function(unitModel: Model) -- first person
        local visualModel: Model = unitModel.VisualModel
        local unitHead: Part = visualModel:FindFirstChild("Head") or unitModel.PrimaryPart
        local cleanUpList = GeneralUtils:MakeHeadTransparent(visualModel)
        currentCamera.CameraType = Enum.CameraType.Scriptable

        local tween

        bindToRenderStep("UnitSpectate", CameraPriority, function()
            if tween then
                tween:Cancel()
            end
            tween = TweenService:Create(currentCamera, cameraTweenInfo, { CFrame = unitHead.CFrame })
            tween:Play()
        end)

        spectateMaid.CurrentPreset = function()
            RunService:UnbindFromRenderStep("UnitSpectate")
            if tween then
                tween:Cancel()
            end
            for i, v in cleanUpList do
                v.Transparency = 0
            end
        end
    end,

    [6] = function(unitModel: Model)
        local visualModel: Model = unitModel.VisualModel
        local unitRoot = unitModel.PrimaryPart
        local unitTorso = visualModel:FindFirstChild("HumanoidRootPart") or unitRoot

        currentCamera.CameraType = Enum.CameraType.Scriptable

        local tween
        bindToRenderStep("UnitSpectate", CameraPriority, function()
            local look = unitTorso.CFrame.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)

            if flatLook.Magnitude < 0.001 then
                return
            end
            flatLook = flatLook.Unit

            local yawCFrame = CFrame.lookAt(unitRoot.Position, unitRoot.Position + flatLook)

            local goalCFrame = yawCFrame * CFrame.new(0, 30, 0) * CFrame.Angles(math.rad(-90), 0, 0)
            if tween then
                tween:Cancel()
            end
            tween = TweenService:Create(currentCamera, cameraTweenInfo, {
                CFrame = goalCFrame
            })
            tween:Play()
        end)

        spectateMaid.CurrentPreset = function()
            RunService:UnbindFromRenderStep("UnitSpectate")
            if tween then
                tween:Cancel()
                tween = nil
            end
        end
    end
}

local function createButton(parent, postion)
    local newButton = Instance.new("TextButton", parent)
    newButton.Size = UDim2.fromScale(0.05, 0.05)
    newButton.AnchorPoint = Vector2.new(0.5, 0.5)
    newButton.Position = postion
    return newButton
end

local function changeMode(unitModel, increment): ()
    spectateMaid.CurrentPreset = nil

    local currentModeIndex = Nodes.UNIT_SPECTATE_INDEX:Get() or 0
    currentModeIndex += increment

    if currentModeIndex <= 0 then
        currentModeIndex = #spectatorModePresets
    elseif currentModeIndex > #spectatorModePresets then
        currentModeIndex = 1
    end

    Nodes.UNIT_SPECTATE_INDEX:Set(currentModeIndex)
    spectatorModePresets[currentModeIndex](unitModel)
end

Nodes.SPECTATE_UNIT:Connect(function(unitModel: Model)
    if Nodes.EXPEDITION_CAMERA_ENABLED:Get() then
        return
    end

    spectateMaid:DoCleaning()
    changeMode(unitModel, 1)

    -- Disable other ui
    Nodes.HIDE_GUI:FireSelf({ "UnitSpectate" })
    spectateMaid:GiveTask(function()
        Nodes.SHOW_GUI:FireSelf()
    end)

    -- Shiftlock
    local oldState = Nodes.GET_SHIFTLOCK_STATE:InvokeSelf()
    Nodes.TOGGLE_SHIFTLOCK:FireSelf(false)
    Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(false, { "ToggleShiftLock" })

    spectateMaid:Add(function()
        Nodes.TOGGLE_SHIFTLOCK:FireSelf(oldState)
        Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(true, { "ToggleShiftLock" })
    end)

    -- Set attribute
    localPlayer:SetAttribute("Spectating", true)
    spectateMaid:Add(function()
        localPlayer:SetAttribute("Spectating", nil)
    end)

    -- Disable Movement for mobile players (moving character also moves camera)
    if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
        spectateMaid:GiveTask(GeneralUtils:DisableMovement())
    end

    -- Disable Character Reset
    spectateMaid:GiveTask(Nodes.DISABLE_RESET_CHARACTER:InvokeSelf())

    -- Lock camera
    local oldCameraCFrame = currentCamera.CFrame
    local oldSubject = currentCamera.CameraSubject

    spectateMaid:GiveTask(function()
        currentCamera.CFrame = oldCameraCFrame
        -- need all this because old subject can bug out, so we use it ONLY as fallback
        currentCamera.CameraSubject = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
            or oldSubject
        currentCamera.CameraType = Enum.CameraType.Custom
    end)

    -- On unit destroyed
    spectateMaid:GiveTask(unitModel.Destroying:Once(function()
        Nodes.UNIT_SPECTATE_EXIT:FireSelf()
    end))

    spectateMaid:GiveTask(Nodes.UNIT_SPECTATE_NEXT_MODE:Connect(function()
        changeMode(unitModel, 1)
    end))

    spectateMaid:GiveTask(Nodes.UNIT_SPECTATE_PREVIOUS_MODE:Connect(function()
        changeMode(unitModel, -1)
    end))
end)

Nodes.UNIT_SPECTATE_EXIT:Connect(function()
    spectateMaid:DoCleaning()
    Nodes.UNIT_SPECTATE_INDEX:Set(nil)
end)
