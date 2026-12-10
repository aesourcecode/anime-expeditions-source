local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local timeManager = require(Shared.TimeManager)
local LightingManager = require(Shared:WaitForChild("SaveL"))
local VfxForge = require(Shared:WaitForChild("ForgeVFXForCutscenes"))
local Utils = require(Shared:WaitForChild("Utils"))
local Players = game:GetService("Players")
-- local ScreenFXUtil = require(script.ExtraModules.ScreenFXUtil)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local camera = workspace.CurrentCamera
local IdleFolder = script.IdleAnimations

local function frames(n: number): number
    return n / 60
end

local function FrameClock()
    local current = 0
    return function(target: number)
        local delta = target - current
        if delta > 0 then
            task.wait(delta / 60)
            current = target
        end
    end
end

VfxForge.init() -- the module itself arleady has a gaurd built in

local function emitVFXForge(part)
    VfxForge.emit(part)
end

return function(effect: Nodes.SchemaEffect, properties: {})
    local properties = TableUtils.Reconcile(properties, { Asset = "IchigoVasto" }) -- nmeeds to be changed to the actualunit

    local tm = timeManager.new()
    local meshEmitter = tm:GetParticles()
    effect:Add(tm)

    local function emit(part)
        meshEmitter:AbsoluteEmit(part)
    end

    local SceneSpace = script.SceneSpace:Clone()
    local Rigs = SceneSpace:WaitForChild("Rigs")
    effect:Add(SceneSpace)
    SceneSpace.Parent = workspace

    Nodes.HIDE_GUI:FireSelf()
    effect:Add(function()
        Nodes.SHOW_GUI:FireSelf()
    end)

    -- Do not make duration short, or else black screen will end before cutscene is ready.
    -- Later in the script, cleanupTransition is called when cutscene is ready, which will
    -- remove the black screen.
    local cleanupTransition = Nodes.PROMPT_SCREEN_TRANSITION:InvokeSelf({
        Style = "Black",
        Duration = 10
    })

    effect:Add(cleanupTransition)

    LightingManager.Save(script.Name) -- saves current

    local FX = SceneSpace:WaitForChild("FX")
    local camRig = Rigs:WaitForChild("Cam")
    local PrimaryLighting = SceneSpace:FindFirstChild("Lighting")

    local Vasto = CutsceneUtil.GetAssetModel(effect, {
        Asset = properties.Asset,
        Data = properties.Data,
        Source = script:WaitForChild("Vasto"),
        ToClone = { "Animation" },
        Parent = Rigs
    })

    local rootPart = Vasto:WaitForChild("HumanoidRootPart")
    rootPart.Anchored = true

    local originVastoCFrame = Vasto:GetPivot()
    local ulqSource = Rigs:WaitForChild("Ulq")
    ulqSource:PivotTo(script.Ulq:GetPivot())

    local Ulq = CutsceneUtil.GetAssetModel(effect, {
        Asset = "Ulquiorra",
        Source = ulqSource,
        ToClone = { "Animation" },
        Parent = Rigs
    })
    Ulq:WaitForChild("HumanoidRootPart").Anchored = true
    ulqSource:Destroy()

    local charge = Ulq.CutsceneModel["Left Arm"].Charge

    local BaseIchigo = script.IchiBase:Clone()
    BaseIchigo.Parent = Rigs
    effect:Add(BaseIchigo)

    local templateRig = script:WaitForChild("Player")

    local playerRig = Utils:CloneCharacterModel(Players.LocalPlayer, true)
    playerRig.Parent = Rigs
    playerRig:PivotTo(templateRig:GetPivot())
    effect:Add(playerRig)

    local animation = templateRig:FindFirstChild("Animation")
    if animation then
        animation:Clone().Parent = playerRig
    end

    local idleTracks = CutsceneUtil.AwaitCutsceneAnimationTracksFromDict(effect, {
        [Vasto] = { IdleFolder["IdleAnimIchi"] },
        [camRig] = { IdleFolder["IdleCam"] }
    }, { Priority = Enum.AnimationPriority.Action3, Looped = true })

    local thread = coroutine.running()
    local tracks = CutsceneUtil.AwaitCutsceneAnimationTracks(Rigs)
    CutsceneUtil.AwaitCutsceneSounds(SceneSpace.SFX)
    effect:Add(function()
        for _, track in tracks do
            track:Stop()
        end
    end)

    local colorCorrection = Lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect?
    local activeColorTweens: { Tween } = {}
    if colorCorrection then
        local originalCC = {
            Brightness = colorCorrection.Brightness,
            Contrast = colorCorrection.Contrast,
            Saturation = colorCorrection.Saturation,
            TintColor = colorCorrection.TintColor,
            Enabled = colorCorrection.Enabled
        }
        effect:Add(function()
            for _, t in activeColorTweens do
                t:Cancel()
            end
            colorCorrection.Brightness = originalCC.Brightness
            colorCorrection.Contrast = originalCC.Contrast
            colorCorrection.Saturation = originalCC.Saturation
            colorCorrection.TintColor = originalCC.TintColor
            colorCorrection.Enabled = originalCC.Enabled
        end)
    end

    local function tween(target: any, info: TweenInfo, props: { [string]: any })
        if not target then
            return
        end
        local anim = {}
        for k, v in props do
            if type(v) == "boolean" then
                target[k] = v
            else
                anim[k] = v
            end
        end
        if next(anim) then
            local t = TweenService:Create(target, info, anim)
            if target == colorCorrection then
                table.insert(activeColorTweens, t)
            else
                effect:Add(t)
            end
            t:Play()
        end
    end

    local _Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    local _Bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    local _DOF = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    local _SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
    local _blur = Lighting:FindFirstChildOfClass("BlurEffect")

    local Map = SceneSpace.Map

    task.wait(2)

    if PrimaryLighting then
        LightingManager.Apply(PrimaryLighting)
    end
    CutsceneUtil.TrackCamera(effect, camRig.CamPart)

    cleanupTransition()

    local timelineStart = os.clock()
    local function syncTo(frameTarget: number)
        local remaining = (timelineStart + frameTarget / 60) - os.clock()
        if remaining > 0 then
            task.wait(remaining)
        end
    end

    local function makeTrack(main: any)
        local f = 0
        local function set(props: { [string]: any })
            for k, v in props do
                main[k] = v
            end
        end
        local function key(
            durFrames: number,
            props: { [string]: any },
            style: Enum.EasingStyle?,
            dir: Enum.EasingDirection?
        )
            tween(
                main,
                TweenInfo.new(frames(durFrames), style or Enum.EasingStyle.Linear, dir or Enum.EasingDirection.InOut),
                props
            )
            f += durFrames
            syncTo(f)
        end
        return set, key
    end

    effect:Add(task.spawn(function() -- Camera FOV
        local set, key = makeTrack(camera)
        set({ FieldOfView = 33.327 })
        for _, k in
            {
                { 6, 33.238 },
                { 4, 32.919 },
                { 4, 32.232 },
                { 4, 31.080 },
                { 4, 29.437 },
                { 5, 26.772 },
                { 3, 24.938 },
                { 3, 22.007 },
                { 1, 21.643 },
                { 2, 23.120 },
                { 5, 23.257 },
                { 7, 23.781 },
                { 46, 27.960 },
                { 11, 28.592 },
                { 10, 28.802 },
                { 1, 23.031 },
                { 111, 22.485 },
                { 2, 21.980 },
                { 2, 21.126 },
                { 8, 16.776 },
                { 4, 15.061 },
                { 3, 14.146 },
                { 2, 13.725 },
                { 4, 13.370 },
                { 1, 21.741 },
                { 15, 21.525 },
                { 6, 21.158 },
                { 6, 20.537 },
                { 6, 19.638 },
                { 6, 18.473 },
                { 8, 16.597 },
                { 5, 15.148 },
                { 3, 14.921 },
                { 2, 15.046 },
                { 1, 15.404 },
                { 2, 16.666 },
                { 3, 19.184 },
                { 1, 19.825 },
                { 1, 20.131 },
                { 10, 20.886 },
                { 10, 21.384 },
                { 11, 21.678 },
                { 13, 21.789 },
                { 33, 21.741 },
                { 51, 21.157 },
                { 1, 21.741 },
                { 45, 19.249 },
                { 1, 21.741 },
                { 32, 19.981 },
                { 1, 21.741 },
                { 24, 20.277 },
                { 1, 21.741 },
                { 54, 21.741 },
                { 2, 21.579 },
                { 2, 21.152 },
                { 9, 18.261 },
                { 6, 16.880 },
                { 5, 16.314 },
                { 8, 16.163 },
                { 23, 16.216 },
                { 12, 16.716 }
            }
        do
            key(k[1], { FieldOfView = k[2] })
        end
    end))

    effect:Add(task.spawn(function() -- color correci
        if not colorCorrection then
            return
        end
        local set, key = makeTrack(colorCorrection)
        local WHITE = Color3.new(1, 1, 1)
        local GREEN = Color3.new(0.812256, 1, 0.8)
        set({ Brightness = 0, Contrast = 0, Enabled = true, Saturation = 0, TintColor = WHITE })
        key(119, { Brightness = 0.2, Contrast = 0.3 }, Enum.EasingStyle.Exponential, Enum.EasingDirection.In)
        key(130, { Brightness = 1, TintColor = GREEN })
        key(101, { Brightness = 0, Saturation = 0 })
        for _, k in
            {
                { 46, -1, 51 },
                { 45, -0.5, 34 }
            }
        do
            key(k[1], { Contrast = 0, Saturation = k[2] })
            key(k[3], { Contrast = 0.3, Saturation = 0 })
        end
        key(25, { Contrast = 0.5, TintColor = WHITE })
        key(127, { Contrast = 0 })
        key(3, { Brightness = 1, Contrast = -5, Saturation = -1 })
        key(3, { Brightness = -1, Contrast = 5 })
        key(3, { Brightness = 0.1, Contrast = 0, Saturation = 0 })
    end))

    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

    local vignette = SceneSpace.Vignette
    vignette.Parent = playerGui
    effect:Add(vignette)

    local CamFXPart = camRig.CamPart

    Vasto:PivotTo(originVastoCFrame + Vector3.new(0, -10, 0))

    FX.roar.Parent = Vasto.Torso

    effect:Add(task.spawn(function()
        local waitFrame = FrameClock()

        emitVFXForge(FX.yellow)
        waitFrame(283)
        emitVFXForge(charge)
        waitFrame(396)
        emitVFXForge(FX.rise)
        emitVFXForge(FX.blackbackground)
        waitFrame(587)

        Vasto:PivotTo(originVastoCFrame + Vector3.new(0, -0.5, 0))
        BaseIchigo:PivotTo(BaseIchigo:GetPivot() + Vector3.new(0, -10, 0))

        waitFrame(678)
        emitVFXForge(Vasto.Torso.roar)
        waitFrame(720)

        CutsceneUtil.PlayAwaitingAnimationTracks(idleTracks)

        Ulq:Destroy()
        BaseIchigo:Destroy()
        playerRig:Destroy()

        Nodes.RESET_MUSIC:FireSelf()

        effect:Add(Nodes.PROMPT_OBTAINMENT_OVERLAY:InvokeSelf(properties, function()
            coroutine.resume(thread)
        end))

        effect:Add(function()
            if PrimaryLighting then
                LightingManager.Load(script.Name)
            end
        end)
    end))

    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneSFX, true))

    Nodes.SET_MUSIC:FireSelf("Music", nil)
    effect:Add(function()
        Nodes.RESET_MUSIC:FireSelf()
    end)

    -- effect:Add(function() coroutine.resume(thread) end) coroutine.yield(thread)

    task.wait(16)

    local cleanupTransition = Nodes.PROMPT_SCREEN_TRANSITION:InvokeSelf({
        Style = "Black",
        Duration = 2
    })

    task.wait(1)
end
