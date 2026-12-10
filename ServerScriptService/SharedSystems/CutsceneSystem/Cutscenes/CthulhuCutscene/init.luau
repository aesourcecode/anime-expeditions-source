local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local timeManager = require(Shared.TimeManager)
local LightingManager = require(Shared:WaitForChild("SaveL"))
local VfxForge = require(Shared:WaitForChild("ForgeVFXForCutscenes"))
local Players = game:GetService("Players")
-- local ScreenFXUtil = require(script.ExtraModules.ScreenFXUtil)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local camera = workspace.CurrentCamera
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

    -- local rock = Rigs.Rock local camPartVFXNeutral = camRig:WaitForChild("CamPart")

    -- local unitModel = CutsceneUtil.GetAssetModel(effect, { Asset = properties.Asset,
    -- Data = properties.Data, Source = script:WaitForChild("Sin"), ToClone =
    -- {"Animation"}, Parent = Rigs, })

    local Chultu = Rigs.Chultu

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
    local DOF = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    local _SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
    local blur = Lighting:FindFirstChildOfClass("BlurEffect")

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
        local function key(durFrames: number, props: { [string]: any })
            tween(main, TweenInfo.new(frames(durFrames), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), props)
            f += durFrames
            syncTo(f)
        end
        return set, key
    end
    effect:Add(task.spawn(function()
        local set, key = makeTrack(camera)
        set({ FieldOfView = 19.546 })
        for _, k in
            {
                { 353, 19.546 },
                { 2, 33.237 },
                { 182, 33.237 },
                { 3, 20.562 },
                { 260, 20.031 },
                { 13, 20.374 },
                { 87, 19.531 },
                { 3, 19.604 },
                { 2, 19.870 },
                { 3, 20.413 },
                { 2, 21.213 },
                { 2, 21.667 },
                { 11, 21.405 },
                { 19, 20.147 },
                { 23, 20.374 },
                { 3, 21.681 },
                { 24, 21.681 },
                { 3, 21.981 },
                { 3, 22.730 },
                { 2, 23.693 },
                { 3, 24.563 },
                { 2, 24.948 },
                { 23, 24.743 },
                { 32, 23.299 },
                { 13, 23.063 },
                { 2, 25.473 },
                { 133, 25.337 },
                { 9, 25.209 },
                { 3, 24.850 },
                { 5, 23.904 },
                { 58, 24.102 },
                { 20, 24.584 },
                { 7, 24.869 },
                { 3, 26.006 },
                { 47, 26.431 },
                { 60, 26.522 },
                { 3, 26.441 },
                { 12, 24.877 },
                { 5, 24.419 },
                { 10, 24.209 },
                { 3, 25.458 },
                { 2, 26.840 },
                { 2, 10.731 },
                { 3, 14.328 },
                { 3, 22.074 },
                { 2, 23.184 },
                { 7, 25.748 },
                { 8, 27.013 },
                { 5, 27.282 },
                { 103, 28.042 },
                { 2, 27.792 },
                { 5, 26.603 },
                { 5, 25.954 },
                { 48, 26.344 },
                { 7, 26.995 },
                { 3, 27.401 },
                { 5, 28.403 },
                { 4, 28.839 },
                { 11, 29.118 },
                { 30, 28.731 },
                { 10, 27.764 },
                { 5, 27.003 },
                { 4, 25.889 },
                { 3, 25.452 },
                { 12, 24.477 },
                { 8, 24.263 },
                { 223, 24.195 }
            }
        do
            key(k[1], { FieldOfView = k[2] })
        end
    end))
    effect:Add(task.spawn(function()
        effect:Add(task.spawn(function()
            if not DOF then
                return
            end
            local set, key = makeTrack(DOF)
            set({ Enabled = true, FarIntensity = 0.67, FocusDistance = 0, InFocusRadius = 55, NearIntensity = 1 })
            key(406, { InFocusRadius = 81.093 })
            key(41, { InFocusRadius = 155 })
            key(705, { InFocusRadius = 81.093 })
            key(41, { InFocusRadius = 155 })
            key(363, { InFocusRadius = 155 })
        end))

        effect:Add(task.spawn(function()
            local set, key = makeTrack(Lighting)
            set({ Brightness = 0, ClockTime = 0, ExposureCompensation = -0.5 })
            key(421, { ExposureCompensation = -1 })
            key(62, { ExposureCompensation = -0.5 })
            key(651, { ExposureCompensation = -0.5 })
            key(16, { ExposureCompensation = -1 })
            key(62, { ExposureCompensation = -0.5 })
        end))

        effect:Add(task.spawn(function()
            if not colorCorrection then
                return
            end
            local set, key = makeTrack(colorCorrection)
            local WHITE = Color3.new(1, 1, 1)
            set({ Brightness = -0.05, Contrast = 0.1, Enabled = true, Saturation = -0.15, TintColor = WHITE })
            key(1357, { Brightness = -0.05 })
            key(96, { Contrast = 1, Saturation = -1, TintColor = Color3.new(0.403922, 1, 0.795772) })
            key(3, {
                Brightness = -5,
                Contrast = 0.722222,
                Saturation = -0.444444,
                TintColor = Color3.fromRGB(187, 255, 231)
            })
            key(8, { Brightness = -5 })
            key(3, { Brightness = 1, Contrast = 0, Saturation = 0, TintColor = WHITE })
            key(28, { Brightness = -0.002767, Contrast = 0.005534, Saturation = -0.008300 })
        end))

        effect:Add(task.spawn(function()
            local main = blur
            if not main then
                return
            end
            local set, key = makeTrack(main)
            set({ Enabled = true, Size = 0 })
            key(958, { Size = 0 })
            for _, k in
                {
                    { 8, 18, 0 },
                    { 11, 8, 60 },
                    { 11, 15, 50 },
                    { 11, 37, 113 },
                    { 11, 27, 138 },
                    { 11, 27, 183 },
                    { 11, 27, 0 }
                }
            do
                key(k[1], { Size = 24 })
                key(k[2], { Size = 0 })
                if k[3] > 0 then
                    key(k[3], { Size = 0 })
                end
            end
        end))
    end))

    effect:Add(task.spawn(function() -- vignettes, highlights, etc misc stuff
        local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

        local vignette = SceneSpace.Vignette
        vignette.Parent = playerGui
        effect:Add(vignette)
        local screencover = vignette.ScreenCover

        effect:Add(task.spawn(function()
            if not screencover then
                return
            end
            local set, key = makeTrack(screencover)
            local BLACK = Color3.new(0, 0, 0)
            local GREEN = Color3.new(0.541176, 1, 0.674095)
            set({ BackgroundColor3 = BLACK, BackgroundTransparency = 0, BorderColor3 = Color3.fromRGB(27, 42, 53) })
            key(73, { BackgroundTransparency = 1 })
            key(346, { BackgroundTransparency = 1 })
            for _, gap in { 712, 596 } do
                key(2, { BackgroundColor3 = GREEN, BackgroundTransparency = 0 })
                key(6, { BackgroundTransparency = 0.045455 })
                key(8, { BackgroundColor3 = BLACK, BackgroundTransparency = 1 })
                key(gap, { BackgroundTransparency = 1 })
            end
            key(40, { BackgroundTransparency = 0 })
        end))

        effect:Add(task.spawn(function()
            local vignette = vignette.Main
            if not vignette then
                return
            end
            local set, key = makeTrack(vignette)
            local BLACK = Color3.new(0, 0, 0)
            set({ ImageColor3 = BLACK, ImageTransparency = 0.6 })
            key(421, { ImageColor3 = Color3.new(0.509804, 1, 0.586269) })
            key(95, { ImageColor3 = BLACK })
            key(944, { ImageColor3 = BLACK })
            key(14, { ImageColor3 = Color3.new(0.619608, 1, 0.640800) })
            key(179, { ImageColor3 = BLACK })
        end))
        local BURST_AT = 1455
        local BURST_IN, BURST_HOLD, BURST_OUT = 2, 30, 10

        local function highlightTrack(highlight, dim, pulseHold, pulseFade, glow)
            effect:Add(task.spawn(function()
                if not highlight then
                    return
                end
                local set, key = makeTrack(highlight)
                set({ Enabled = true, FillColor = Color3.new(0, 0, 0), FillTransparency = 0 })
                key(86, { FillTransparency = dim })
                key(335, { FillTransparency = 0 })
                key(31, { FillTransparency = 0 })
                key(46, { FillTransparency = 1 })
                key(644, { FillTransparency = 1 })
                key(9, { FillTransparency = 0 })
                if pulseHold > 0 then
                    key(pulseHold, { FillTransparency = 0 })
                end
                key(pulseFade, { FillTransparency = 1 })

                local elapsed = 86 + 335 + 31 + 46 + 644 + 9 + pulseHold + pulseFade
                key(BURST_AT - elapsed, { FillTransparency = 1 })
                key(BURST_IN, { FillColor = glow, FillTransparency = -5 })
                key(BURST_HOLD, { FillTransparency = -5 })
                key(BURST_OUT, { FillTransparency = 1 })
            end))
        end
        highlightTrack(Chultu.CthulluLowBody.h1, 0.6, 0, 28, Color3.new(0.509804, 1, 0.938555))
        highlightTrack(Chultu["CthulluLowBody.001"].h2, 0.4, 12, 16, Color3.new(0.450980, 1, 0.582500))
        highlightTrack(Chultu.CthulluLowWingas.h3, 0.4, 12, 16, Color3.new(0.387296, 1, 0.380392))
    end))

    local CamFXPart = camRig.CamPart

    effect:Add(task.spawn(function()
        local waitFrame = FrameClock()

        emit(FX.startFX)

        waitFrame(8)
        emit(CamFXPart.screenTransis)
        waitFrame(348)
        emitVFXForge(CamFXPart.S7)
        waitFrame(395)
        emit(FX.AFTERL)
        waitFrame(421)
        FX.lightholder["1"]["front light"].Brightness = 0
        FX.lightholder["3"]["back light"].Brightness = 0
        emit(FX.lighting)
        waitFrame(433)
        emit(FX.MESHFX.mesh1)
        waitFrame(521)
        FX.lightholder["1"]["front light"].Brightness = 0.6

        waitFrame(901)
        emitVFXForge(FX.Crack)
        emitVFXForge(CamFXPart.S4)
        emit(FX.AFTERLSUBEMIT)
        waitFrame(957)
        emitVFXForge(CamFXPart.S5)
        waitFrame(993)
        emitVFXForge(CamFXPart.S7)
        emit(FX.lighting2)

        waitFrame(1215)
        emit(FX.AFTERLSUBEMIT)
        waitFrame(1456)

        emit(FX.Roar.Core.LightningsTicked)

        waitFrame(1467)
        emitVFXForge(FX.Roar)
        emitVFXForge(FX.ScreenEffect1)
        emit(FX.Roar.Core.Lightnings)

        emit(FX.Roar.Core.meshes)

        emit(FX.Roar.Core.LightningsTicked)

        waitFrame(1759)
        emitVFXForge(CamFXPart.S8)

        waitFrame(1800)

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

    -- TODO: You should add a black screen fade to play while the cutscene is loading
    -- TODO: You should unfade the black screen and start playing the cutscene. With the
    -- provided tracks you can also setup your timings
    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneSFX, true))
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneMusicSFX, true))

    Nodes.SET_MUSIC:FireSelf("Music", nil)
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
