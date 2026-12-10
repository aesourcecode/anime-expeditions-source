local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Presentation = require(script.Parent.Presentation)
local Processor = require(script.Parent.Processor)
local ScreenGui = require(Package.Components.Base.ScreenGui)
local Shared = require(Package.Shared)
local Children = Fusion.Children
local peek = Fusion.peek

-- Discovered by Gameplay.Client.MountGameHUD's existing gamemode mount route.
return function(scope: Fusion.Scope)
    local scope = Fusion.innerScope(scope, Fusion)
    local state = Processor(scope)
    local sound = nil
    local renderName = "MoonbladeReveal_" .. HttpService:GenerateGUID(false)
    local camera, previous, applied = nil, nil, nil
    local startedAt = nil
    local bound = false

    local function restoreCamera()
        if camera and camera.Parent and camera.CFrame == applied then
            camera.CFrame = previous
        end
        camera, previous, applied = nil, nil, nil
    end

    local function stopJolt()
        if bound then
            RunService:UnbindFromRenderStep(renderName)
            RunService:UnbindFromRenderStep(renderName .. "Reset")
            bound = false
        end
        restoreCamera()
    end

    local function stopSound()
        if sound then
            sound:Destroy()
            sound = nil
        end
    end

    local function onBlackout()
        stopSound()
        -- if Config.ScreamSoundId == "" then return end sound = Instance.new("Sound")
        -- sound.Name = "MoonbladeResurrectionScream" sound.SoundId = Config.ScreamSoundId
        -- sound.Volume = Config.ScreamVolume * (Actions.GetSettingValue("SoundVolume") or 1)
        -- sound.TimePosition = Config.ScreamTimePosition sound.Parent = SoundService
        -- sound:Play() local playing = sound table.insert(scope,
        -- task.delay(Config.ScreamMaxDuration, function() if sound == playing then
        -- stopSound() end end))
    end

    local function onReveal()
        stopJolt()
        if not RunService:IsRunning() or peek(Shared.IsCutsceneActive) or peek(Shared.IsFreeCamEnabled) then
            return
        end
        startedAt = workspace:GetServerTimeNow()
        bound = true
        RunService:BindToRenderStep(renderName .. "Reset", Enum.RenderPriority.Camera.Value - 1, restoreCamera)
        RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function()
            local elapsed = workspace:GetServerTimeNow() - startedAt
            if elapsed >= 0.3 then
                stopJolt()
                return
            end
            camera = workspace.CurrentCamera
            if not camera then
                return
            end
            local strength = (1 - elapsed / 0.3) ^ 2
            previous = camera.CFrame
            applied = previous
                * CFrame.Angles(
                    math.rad(math.sin(elapsed * 62) * 0.65 * strength),
                    0,
                    math.rad(math.cos(elapsed * 48) * 0.45 * strength)
                )
            camera.CFrame = applied
        end)
    end

    table.insert(scope, stopSound)
    table.insert(scope, stopJolt)
    scope:Observer(state):onChange(function()
        local current = peek(state)
        if not current or current.Phase == "AwaitingDefeat" or current.Phase == "Failed" then
            stopSound()
            stopJolt()
        end
    end)

    local gui = ScreenGui(scope, {
        Name = "MoonbladeResurrection",
        DisplayOrder = 9000,
        ScreenInsets = Enum.ScreenInsets.None,
        ClipToDeviceSafeArea = false,
        [Children] = Presentation(scope, {
            State = state,
            OnBlackout = onBlackout,
            OnReveal = onReveal
        })
    })
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    -- ScreenGui owns its PlayerGui parent; do not return it into TopGameHUD's Children.
    return nil
end
