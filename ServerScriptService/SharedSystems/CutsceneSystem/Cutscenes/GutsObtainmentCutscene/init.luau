local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local timeManager = require(Shared.TimeManager)
local LightingManager = require(Shared:WaitForChild("SaveL"))
local VfxForge = require(Shared:WaitForChild("ForgeVFXForCutscenes"))

-- local ScreenFXUtil = require(script.ExtraModules.ScreenFXUtil)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local camera = workspace.CurrentCamera
local IdleFolder = script.IdleAnimations
local SceneSpace = script.SceneSpace:Clone()
local Rigs = SceneSpace:WaitForChild("Rigs")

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
    local properties = TableUtils.Reconcile(properties, { Asset = "Guts" }) -- nmeeds to be changed to the actualunit
    local tm = timeManager.new()
    local meshEmitter = tm:GetParticles()
    effect:Add(tm)

    local function emit(part)
        meshEmitter:AbsoluteEmit(part)
    end

    SceneSpace.Parent = workspace
    effect:Add(function()
        SceneSpace.Parent = script
    end)

    Nodes.HIDE_GUI:FireSelf()
    effect:Add(function()
        Nodes.SHOW_GUI:FireSelf()
    end)

    local cleanupTransition = Nodes.PROMPT_SCREEN_TRANSITION:InvokeSelf({
        Style = "Black",
        Duration = 10
    })
    effect:Add(cleanupTransition)

    LightingManager.Save(script.Name) -- saves current

    local FX = SceneSpace:WaitForChild("FX")
    local camRig = Rigs:WaitForChild("Cam")
    local PrimaryLighting = SceneSpace:FindFirstChild("Lighting")

    local Guts = CutsceneUtil.GetAssetModel(effect, {
        Asset = properties.Asset,
        Data = properties.Data,
        Source = script:WaitForChild("Guts"),
        ToClone = { "Animation" },
        Parent = Rigs
    })

    -- local Guts = Rigs.Guts
    local idleTracks = CutsceneUtil.AwaitCutsceneAnimationTracksFromDict(effect, {
        [camRig] = { IdleFolder.CameraIdle },
        [Guts] = { IdleFolder.GutsIdle }
    }, { Priority = Enum.AnimationPriority.Idle, Looped = true })

    local HighlightFolder = script.Highlights
    local VictimHighlight = HighlightFolder.HighEnemy
    local SwordHighlight = HighlightFolder.SwrdH:Clone()
    local GutsHighlight = HighlightFolder.GutsH:Clone()
    local Trip = HighlightFolder.G:Clone()
    Trip.Parent = Guts

    local sword = Guts:FindFirstChild("Sword", true)
    if sword then
        SwordHighlight.Parent = sword
    else
    end
    GutsHighlight.Parent = Guts

    effect:Add(GutsHighlight, SwordHighlight, Trip)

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

    local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    local _Bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    local DOF = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    local _SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
    local blur = Lighting:FindFirstChildOfClass("BlurEffect")

    local Map = SceneSpace.Map

    task.wait(2)

    CutsceneUtil.TrackCamera(effect, camRig.CamPart)

    cleanupTransition()

    if PrimaryLighting then
        effect:Add(function()
            LightingManager.Load(script.Name)
        end)
        LightingManager.Apply(PrimaryLighting)
    end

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
        local function key(durFrames: number, props: { [string]: any })
            tween(main, TweenInfo.new(frames(durFrames), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), props)
            f += durFrames
            syncTo(f)
        end
        return set, key
    end

    effect:Add(task.spawn(function() -- Camera FOV
        local set, key = makeTrack(camera)
        set({ FieldOfView = 8.779 })
        for _, k in
            { -- {frames, FieldOfView}
                { 3, 8.968 },
                { 3, 9.515 },
                { 3, 10.428 },
                { 2, 11.261 },
                { 4, 13.528 },
                { 6, 18.121 },
                { 2, 19.488 },
                { 2, 20.321 },
                { 1, 20.437 },
                { 67, 20.368 },
                { 49, 20.082 },
                { 46, 19.499 },
                { 45, 18.571 },
                { 53, 17.020 },
                { 7, 16.437 },
                { 25, 13.548 },
                { 8, 13.019 },
                { 8, 12.866 },
                { 5, 13.191 },
                { 6, 14.103 },
                { 5, 15.222 },
                { 11, 18.127 },
                { 5, 18.945 },
                { 2, 19.030 },
                { 1, 15.138 },
                { 1, 15.348 },
                { 1, 15.948 },
                { 1, 16.923 },
                { 1, 18.280 },
                { 1, 20.028 },
                { 1, 22.147 },
                { 2, 26.935 },
                { 1, 28.876 },
                { 1, 29.726 },
                { 10, 30.595 },
                { 11, 31.276 },
                { 15, 31.797 },
                { 19, 31.994 },
                { 280, 32.001 }
            }
        do
            key(k[1], { FieldOfView = k[2] })
        end
    end))

    effect:Add(task.spawn(function()
        effect:Add(task.spawn(function() -- Track 15 -> ColorCorrection
            if not colorCorrection then
                return
            end
            local set, key = makeTrack(colorCorrection)
            local TINT = Color3.new(1.01961, 1.01961, 1.01961)
            local RED = Color3.fromRGB(255, 57, 57)
            local DARK = Color3.new(0.054902, 0.0394, 0.0394)
            set({ Brightness = -0.07, Contrast = 0.25, Enabled = true, Saturation = 0.1, TintColor = TINT })
            for _, hit in { 35, 26, 26, 21, 16, 16, 14 } do -- length of each red hit
                key(hit, { Contrast = 1, Saturation = -1, TintColor = RED })
                key(15, { Contrast = 0.25, Saturation = 0.1, TintColor = TINT })
            end
            key(16, { Contrast = 0.25 }) -- hold
            key(5, { Brightness = 1, TintColor = Color3.fromRGB(255, 80, 80) })
            key(4, { Brightness = 0.388571, TintColor = DARK })
            key(5, { Brightness = -0.07, TintColor = TINT })
            key(44, { Contrast = 0.45, Saturation = -0.6 })
            key(38, { Contrast = 0.25, Saturation = 0.1 })
            key(17, { Brightness = 0, Saturation = -0.15 })
            key(21, { Brightness = -0.06 })
            key(116, { Contrast = 0.05, Saturation = 0.05 })
        end))
        effect:Add(task.spawn(function() -- Track 17 -> Atmosphere
            if not Atmosphere then
                return
            end
            local set, key = makeTrack(Atmosphere)
            set({
                Color = Color3.fromRGB(116, 43, 59),
                Decay = Color3.fromRGB(4, 4, 4),
                Density = 0.4,
                Glare = 0,
                Haze = 5,
                Offset = 0.8
            })
            key(393, { Density = 0.4 })
            key(31, { Density = 0.39, Glare = 0.7, Haze = 1, Offset = 0.5 })
        end))

        effect:Add(task.spawn(function() -- Track 12 -> DepthOfField
            if not DOF then
                return
            end
            local set, key = makeTrack(DOF)
            set({ Enabled = true, FarIntensity = 1, FocusDistance = 110 })
            key(39, { FocusDistance = 200 })
            key(333, { FocusDistance = 35 })
            key(21, { FocusDistance = 35 }) -- hold
            key(48, { FocusDistance = 35 })
            key(50, { FocusDistance = 35 })
        end))

        effect:Add(task.spawn(function() -- Track 13 -> Blur
            local main = blur -- or Bloom
            if not main then
                return
            end
            local set, key = makeTrack(main)
            set({ Enabled = false, Size = 24 })
            for _, k in
                { -- {off-hold, flash-in, fade-out}
                    { 29, 7, 10 },
                    { 25, 7, 10 },
                    { 29, 2, 10 },
                    { 22, 3, 10 },
                    { 18, 3, 10 },
                    { 18, 3, 10 },
                    { 17, 2, 10 },
                    { 14, 2, 34 }
                }
            do
                key(k[1], { Enabled = false, Size = 24 })
                key(k[2], { Enabled = true, Size = 25 })
                key(k[3], { Enabled = false, Size = 0 })
            end
            key(33, { Enabled = false, Size = 24 })
            key(21, { Enabled = true, Size = 25 })
            key(63, { Size = 55 })
            key(22, { Size = 1 })
            key(51, { Size = 1 }) -- hold
            key(12, { Enabled = false, Size = 24 })
            key(28, { Enabled = true, Size = 11 })
            key(26, { Size = 0 })
            key(21, { Size = 11 })
            key(26, { Enabled = false, Size = 0 })
        end))
    end))

    local PlayerGui = game.Players.LocalPlayer:WaitForChild("PlayerGui")
    local vignetteGui = script:WaitForChild("Vignette"):Clone()
    vignetteGui.Enabled = true
    vignetteGui.Parent = PlayerGui
    effect:Add(vignetteGui)

    local vignetteG = vignetteGui:FindFirstChild("G", true)
    local vignetteG = vignetteGui:FindFirstChild("Main", true)

    effect:Add(task.spawn(function() -- for slas
        local waitFrame = FrameClock()

        local function slashes(timings: { number })
            for i, frame in timings do
                waitFrame(frame)
                emitVFXForge(FX["Slashe" .. i])
                emitVFXForge(FX["splat" .. i])
                emit(FX.Daker)
                local newhigh = VictimHighlight:Clone()
                newhigh.Parent = Rigs["TemplateR6" .. i]
                emit(newhigh)
                emit(GutsHighlight)
                emit(SwordHighlight)
            end
        end

        slashes({ 34, 76, 117, 153, 184, 215, 244 })
    end))
    effect:Add(task.spawn(function()
        local waitFrame = FrameClock()

        emitVFXForge(FX.rainin)

        waitFrame(277)
        emitVFXForge(FX.splatinghard)

        waitFrame(300)
        emit(FX.Mohooo)
        emit(Trip)
        waitFrame(358)
        emitVFXForge(FX.ScreenEffect6)
        emitVFXForge(FX.lastam)

        waitFrame(421)
        emitVFXForge(FX.ScreenEffect1)

        waitFrame(500)

        CutsceneUtil.PlayAwaitingAnimationTracks(idleTracks)

        effect:Add(Nodes.PROMPT_OBTAINMENT_OVERLAY:InvokeSelf(properties, function()
            coroutine.resume(thread)
        end))
    end))

    -- TODO: You should add a black screen fade to play while the cutscene is loading
    -- TODO: You should unfade the black screen and start playing the cutscene. With the
    -- provided tracks you can also setup your timings
    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneSFX, true))

    Nodes.SET_MUSIC:FireSelf("Music", "RedLakeMusic")
    effect:Add(function()
        Nodes.RESET_MUSIC:FireSelf()
    end)

    -- TODO: Cutscene is finished, this should instantly cleanup the junk and the effect
    -- once this task ends

    effect:Add(function()
        coroutine.resume(thread)
    end)
    coroutine.yield(thread)
end
