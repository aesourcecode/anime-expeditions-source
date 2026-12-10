-- Directory
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Skill
local Skill = {}

function Skill:Start(unit: Model, extraData)
    local timeManager = extraData.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local rt = UnitRootPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local startpos = rt.CFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = extraData.UnitStats or {}
    local Range = UnitStats.Range or 20

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    local function Deadend(count, FX, ToEmit)
        local info = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

        if count == 3 then
        else
            local targetPos = startpos.Position + Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))
            TweenService:Create(rt, info, {
                CFrame = CFrame.lookAt(targetPos, targetPos + (targetPos - startpos.Position))
            }):Play()
            local DashSecond = Meshes["SecondDash"]:Clone()
            DashSecond:PivotTo(rt.CFrame)
            DashSecond.Parent = EffectsFolder
            VFXMaid:AddVFX(DashSecond)
            timeManager:Emit(DashSecond)
            timeManager:GetMeshEmitter():AbsoluteEmit(DashSecond)
        end

        task.wait(0.35)
        FX:PivotTo(rt.CFrame + Vector3.new(0, 2, 0))
        timeManager:Emit(ToEmit)
        timeManager:GetMeshEmitter():AbsoluteEmit(ToEmit)
    end

    task.wait(0.3)
    local Dash = Meshes["DeadEndDash"]:Clone()
    Dash:PivotTo(rt.CFrame)
    Dash.Parent = EffectsFolder
    VFXMaid:AddVFX(Dash)
    timeManager:Emit(Dash)
    timeManager:GetMeshEmitter():AbsoluteEmit(Dash)

    local info = TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local tween = TweenService:Create(rt, info, { CFrame = UnitRootPartCFrame + SavedDirection * Range })
    tween:Play()

    task.wait(0.35)
    timeManager:AdjustSpeed(animationTrack, 0.75)

    local DeadendMainSlsahse = Meshes["HinataDeadAndRainbowAll"]:Clone()
    DeadendMainSlsahse.Parent = EffectsFolder
    VFXMaid:AddVFX(DeadendMainSlsahse)

    Deadend(3, DeadendMainSlsahse, DeadendMainSlsahse.HinataDeadEndrainbowHitOne)

    task.wait(0.25)
    Deadend(2, DeadendMainSlsahse, DeadendMainSlsahse.HinataDeadEndrainbowHitTo)

    task.wait(0.3)
    Deadend(1, DeadendMainSlsahse, DeadendMainSlsahse.HinataCross)

    task.wait(1.1)
    timeManager:AdjustSpeed(animationTrack, 1.35)

    local DashSecond = Meshes["SecondDash"]:Clone()
    DashSecond:PivotTo(rt.CFrame)
    DashSecond.Parent = EffectsFolder
    VFXMaid:AddVFX(DashSecond)
    timeManager:Emit(DashSecond)
    timeManager:GetMeshEmitter():AbsoluteEmit(DashSecond)

    local DashActi = Meshes["DashActive"]:Clone()
    DashActi:PivotTo(rt.CFrame)
    DashActi.Parent = EffectsFolder
    VFXMaid:AddVFX(DashActi)
    timeManager:ToggleParticles(DashActi, true)
    timeManager:GetMeshEmitter():AbsoluteEmit(DashActi)

    local SwordGlow = Meshes["SwordGlow"]:Clone()
    if unit:FindFirstChild("Blade") then
        SwordGlow.Parent = unit:FindFirstChild("Blade")
    end
    VFXMaid:AddVFX(SwordGlow)
    timeManager:Emit(SwordGlow)

    rt.CFrame = CFrame.lookAt(rt.CFrame.Position, UnitRootPartCFrame.Position)
    local info = TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local tween = TweenService:Create(rt, info, { CFrame = UnitRootPartCFrame })
    tween:Play()

    local info = TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local tween = TweenService:Create(DashActi.PrimaryPart, info, { CFrame = UnitRootPartCFrame })
    tween:Play()

    task.wait(1)
    local INFX = Meshes["IN"]:Clone()
    DashSecond:PivotTo(CFrame.lookAt(rt.Position, rt.Position + SavedDirection.Unit))
    INFX.Parent = EffectsFolder
    VFXMaid:AddVFX(INFX)
    timeManager:Emit(INFX)
    timeManager:GetMeshEmitter():AbsoluteEmit(INFX)
    timeManager:ToggleParticles(DashActi, false)

    task.wait(0.5)
    local Finalimpact = Meshes["DeadEndExplosion"]:Clone()
    Finalimpact:PivotTo(rt.CFrame)
    Finalimpact.Parent = EffectsFolder
    VFXMaid:AddDelayed(Finalimpact, 2)
    timeManager:Emit(Finalimpact)
    timeManager:GetMeshEmitter():AbsoluteEmit(Finalimpact)

    task.wait(1.5)
    rt.CFrame = startpos
    -- extra code for emitting meshes tba
    task.wait(0.5)
end

return Skill
