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
    local properties = TableUtils.Reconcile(properties, { Asset = "Benimaru" }) -- nmeeds to be changed to the actualunit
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

    LightingManager.Save(script.Name)
    effect:Add(function()
        LightingManager.Load(script.Name, nil, nil, { Exclusive = true })
    end)

    local FX = SceneSpace:WaitForChild("FX")
    local camRig = Rigs:WaitForChild("Cam")
    local PrimaryLighting = SceneSpace:FindFirstChild("Lighting")

    -- local rock = Rigs.Rock local camPartVFXNeutral = camRig:WaitForChild("CamPart")

    local unitModel = CutsceneUtil.GetAssetModel(effect, {
        Asset = properties.Asset,
        Data = properties.Data,
        Source = script:WaitForChild("Template"),
        ToClone = { "Animation", "Sphere" },
        -- TransparencyWhitelist = { Sphere = true },
        Parent = Rigs
    })
    local broom = unitModel:FindFirstChild("Broom 1", true)
    if broom then
        broom:Destroy()
    end

    local originalHand = unitModel:QueryDescendants("Part.RightHand")[1]
    local newHand = originalHand:Clone()
    newHand.Parent = unitModel:FindFirstChild("Right Arm")
    newHand.RightMotor.Part0 = newHand.Parent

    local sphere = unitModel:FindFirstChild("Sphere", true)
    local sphereWeld = sphere and sphere:FindFirstChildOfClass("Weld")
    if sphereWeld then
        sphereWeld.Part1 = newHand
    end

    local Beni = unitModel
    local idleTracks = CutsceneUtil.AwaitCutsceneAnimationTracksFromDict(effect, {
        [camRig] = { IdleFolder["Cam Loop"] },
        [Beni] = { IdleFolder["Benimaru Loop"] }
    }, { Priority = Enum.AnimationPriority.Idle, Looped = true })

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

    local Map = SceneSpace.Map

    task.wait(2)

    if PrimaryLighting then
        LightingManager.Apply(PrimaryLighting)
    end
    CutsceneUtil.TrackCamera(effect, camRig.CamPart)

    cleanupTransition()

    local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    local _Bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    local DOF = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    local _SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
    local blur = Lighting:FindFirstChildOfClass("BlurEffect")

    local Map = SceneSpace.Map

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
        set({ FieldOfView = 26.478 })
        for _, k in
            {
                { 2, 26.044 },
                { 2, 24.896 },
                { 2, 23.306 },
                { 5, 18.922 },
                { 4, 15.995 },
                { 3, 14.320 },
                { 4, 12.738 },
                { 5, 11.636 },
                { 8, 10.645 },
                { 9, 10.054 },
                { 12, 9.737 },
                { 244, 9.578 },
                { 1, 9.800 },
                { 1, 10.438 },
                { 1, 11.497 },
                { 1, 13.008 },
                { 1, 14.974 },
                { 2, 19.311 },
                { 1, 20.229 },
                { 1, 8.252 },
                { 3, 8.627 },
                { 2, 9.279 },
                { 3, 10.919 },
                { 3, 13.477 },
                { 4, 17.834 },
                { 1, 18.720 },
                { 1, 19.301 },
                { 9, 22.738 },
                { 6, 24.837 },
                { 8, 27.133 },
                { 8, 28.685 },
                { 8, 29.499 },
                { 10, 29.785 },
                { 10, 29.218 },
                { 1, 28.808 },
                { 1, 27.780 },
                { 1, 25.964 },
                { 1, 23.415 },
                { 1, 16.933 },
                { 1, 11.891 },
                { 1, 10.302 },
                { 1, 10.614 },
                { 1, 11.443 },
                { 2, 13.862 },
                { 1, 14.518 },
                { 12, 15.685 },
                { 11, 16.444 },
                { 12, 16.935 },
                { 14, 17.167 },
                { 57, 17.360 },
                { 28, 16.973 },
                { 10, 16.347 },
                { 14, 14.280 },
                { 4, 13.882 },
                { 4, 13.732 },
                { 5, 13.862 },
                { 12, 14.639 },
                { 5, 14.787 }
            }
        do
            key(k[1], { FieldOfView = k[2] })
        end
    end))
    effect:Add(task.spawn(function()
        Lighting.Brightness = 5
        Lighting.ClockTime = 0.594444
        Lighting.ExposureCompensation = 0
        Lighting.GeographicLatitude = 69.560883
        if Atmosphere then
            Atmosphere.Color = Color3.new(0.095686, 0.4, 0.331339)
            Atmosphere.Decay = Color3.new(0, 0, 0)
            Atmosphere.Density = 0.36
            Atmosphere.Glare = 0
            Atmosphere.Haze = 1.5
            Atmosphere.Offset = 0
        end
        effect:Add(task.spawn(function() -- Track 7 -> DepthOfField
            if not DOF then
                return
            end
            local set, key = makeTrack(DOF)
            set({ Enabled = true, FarIntensity = 1, FocusDistance = 15, InFocusRadius = 0, NearIntensity = 0 })
            key(305, { FarIntensity = 0.8 })
            key(30, { FarIntensity = 1, InFocusRadius = 155 })
            key(195, { InFocusRadius = 155 }) -- hold
            key(8, { InFocusRadius = 22 })
            key(78, { InFocusRadius = 22 }) -- hold
            key(116, { FarIntensity = 0.7 })
            print("done")
        end))

        effect:Add(task.spawn(function() -- Track 8 -> Blur (or Bloom)
            local main = blur
            if not main then
                return
            end
            local set, key = makeTrack(main)
            set({ Enabled = true, Size = 24 })
            for _, k in
                { -- {frames, Size}
                    { 45, 0 },
                    { 17, 24 },
                    { 22, 0 },
                    { 11, 24 },
                    { 22, 0 },
                    { 16, 24 },
                    { 21, 0 },
                    { 28, 24 },
                    { 21, 0 },
                    { 19, 24 },
                    { 9, 0 },
                    { 9, 24 },
                    { 67, 0 },
                    { 13, 24 },
                    { 127, 0 },
                    { 54, 15 },
                    { 80, 0 }
                }
            do
                key(k[1], { Size = k[2] })
            end
        end))
    end))

    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local vignette = SceneSpace.Vignette:Clone()
    vignette.Parent = playerGui
    effect:Add(vignette)

    local screencover = vignette.ScreenCover
    effect:Add(task.spawn(function()
        if not screencover then
            return
        end
        local set, key = makeTrack(screencover)
        set({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0 })
        key(5, { BackgroundTransparency = 0 })
        key(19, { BackgroundTransparency = 1 })
        key(275, { BackgroundTransparency = 1 })
        for _, k in
            {
                { 9, 9, 16, 40 },
                { 9, 14, 9, 56 },
                { 6, 7, 4, 399 }
            }
        do
            key(k[1], { BackgroundTransparency = 0 })
            key(k[2], { BackgroundTransparency = 0 })
            key(k[3], { BackgroundTransparency = 1 })
            key(k[4], { BackgroundTransparency = 1 })
        end
        key(81, { BackgroundTransparency = 0 })
    end))

    effect:Add(task.spawn(function()
        local waitFrame = FrameClock()

        local bgtween =
            TweenService:Create(FX.Bg2, TweenInfo.new(5.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                Transparency = 1
            })
        bgtween:Play()
        effect:Add(bgtween)
        emit(FX.STARTEffect)
        emit(FX.beamcore)

        waitFrame(32)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_5)
        waitFrame(54)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_4)
        waitFrame(100)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_3)
        waitFrame(156)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_2)
        waitFrame(202)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_1)
        waitFrame(259)
        emitVFXForge(FX.beamcore.Firholer.SegmentAttachment_6)
        waitFrame(324)
        emit(FX.NichirinStart)
        waitFrame(378)
        emit(FX.holding)
        waitFrame(475)
        emit(camRig.FRont)
        waitFrame(524)
        for _, particle in pairs(FX.ProptEnabled:GetDescendants()) do
            if particle:IsA("ParticleEmitter") or particle:IsA("Beam") then
                particle.Enabled = true
            end
        end
        emit(FX.ProptEnabled["firework clean"])

        waitFrame(755)
        CutsceneUtil.PlayAwaitingAnimationTracks(idleTracks)

        Nodes.RESET_MUSIC:FireSelf()

        effect:Add(Nodes.PROMPT_OBTAINMENT_OVERLAY:InvokeSelf(properties, function()
            coroutine.resume(thread)
        end))
    end))

    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneSFX, true))
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneMusicSFX, true))

    Nodes.SET_MUSIC:FireSelf("Music", nil)
    effect:Add(function()
        Nodes.RESET_MUSIC:FireSelf()
    end)

    effect:Add(function()
        coroutine.resume(thread)
    end)
    coroutine.yield(thread)
end
