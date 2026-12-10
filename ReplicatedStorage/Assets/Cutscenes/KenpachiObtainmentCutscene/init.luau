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

local SceneSpace = script.SceneSpace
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
    local properties = TableUtils.Reconcile(properties, { Asset = "Kenpachi" })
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
    effect:Add(function()
        LightingManager.Load(script.Name, nil, nil, { Exclusive = true })
    end)

    local FX = SceneSpace:WaitForChild("FX")
    local camRig = Rigs:WaitForChild("Cam")
    local FinalEnemy = Rigs:WaitForChild("5")
    local PrimaryLighting = SceneSpace:FindFirstChild("Lighting")
    local Kenpachi = CutsceneUtil.GetAssetModel(effect, {
        Asset = properties.Asset,
        Data = properties.Data,
        Source = script:WaitForChild("kenpachi"),
        ToClone = { "Highlight", "BlackHighlight", "Animation" },
        Parent = Rigs
    })

    local camPartMauw = camRig:WaitForChild("CamPartForMauwFX")
    local camPartVFXNeutral = camRig:WaitForChild("CamPart")

    local thread = coroutine.running()
    local tracks = CutsceneUtil.AwaitCutsceneAnimationTracks(Rigs)
    CutsceneUtil.AwaitCutsceneSounds(SceneSpace.SFX)
    effect:Add(function()
        for _, track in tracks do
            track:Stop()
        end
    end)

    local colorCorrection = Lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect? -- Color Correction, *should* cancel if cutscene stops not 010% sure if i did it correclt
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

    local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    local Bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    local DOF = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    local SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")

    local function ltween(target: any, info: TweenInfo, props: { [string]: any })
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
            effect:Add(t)
            t:Play()
        end
    end

    local ToTurnTransparentRoof = SceneSpace.SpiritCity.RoofToTransparent
    task.wait(0.1)

    if PrimaryLighting then
        LightingManager.Apply(PrimaryLighting)
    end
    CutsceneUtil.TrackCamera(effect, camRig.CamPart)

    cleanupTransition()

    effect:Add(task.spawn(function() -- Camera fov (exported from Moon)
        local function tween(info: TweenInfo, props: { [string]: any })
            local t = TweenService:Create(camera, info, props)
            effect:Add(t)
            t:Play()
        end
        local function linear(f: number)
            return TweenInfo.new(frames(f), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
        end
        local function quadOut(f: number)
            return TweenInfo.new(frames(f), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
        local function quadIn(f: number)
            return TweenInfo.new(frames(f), Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end

        camera.FieldOfView = 85

        tween(linear(1), { FieldOfView = 74.66666412353516 })
        task.wait(frames(1))
        tween(linear(4), { FieldOfView = 56.296295166015625 })
        task.wait(frames(4))
        tween(linear(13), { FieldOfView = 25 })
        task.wait(frames(13))
        tween(quadOut(22), { FieldOfView = 45 })
        task.wait(frames(22))
        tween(linear(21), { FieldOfView = 65 })
        task.wait(frames(21))
        tween(linear(54), { FieldOfView = 65.47367858886719 })
        task.wait(frames(54))
        tween(linear(6), { FieldOfView = 65.52631378173828 })
        task.wait(frames(6))
        tween(linear(43), { FieldOfView = 71 })
        task.wait(frames(43))
        tween(linear(33), { FieldOfView = 70.87152099609375 })
        task.wait(frames(33))
        tween(linear(19), { FieldOfView = 86 })
        task.wait(frames(19))
        tween(linear(22), { FieldOfView = 65 })
        task.wait(frames(22))
        tween(linear(49), { FieldOfView = 65 })
        task.wait(frames(49))
        tween(quadIn(12), { FieldOfView = 45 })
        task.wait(frames(12))
        tween(linear(49), { FieldOfView = 50 })
        task.wait(frames(49))
        tween(linear(143), { FieldOfView = 70 })
        task.wait(frames(143))
        tween(linear(33), { FieldOfView = 62 })
        task.wait(frames(33))
    end))

    effect:Add(task.spawn(function() -- all lighting changes
        effect:Add(task.spawn(function()
            local main = colorCorrection
            if not main then
                return
            end

            local function tween(info: TweenInfo, props: { [string]: any })
                local anim = {}
                for k, v in props do
                    if type(v) == "boolean" then
                        main[k] = v
                    else
                        anim[k] = v
                    end
                end
                if not next(anim) then
                    return
                end
                local t = TweenService:Create(main, info, anim)
                table.insert(activeColorTweens, t)
                t:Play()
            end

            tween(TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            tween(TweenInfo.new(frames(21), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0,
                Contrast = 0.07000000029802322,
                Enabled = true,
                Saturation = 0.12999999523162842,
                TintColor = Color3.new(1, 0.94117647409439087, 0.85490196943283081)
            })
            task.wait(frames(21))
            tween(TweenInfo.new(frames(18), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(18))
            tween(TweenInfo.new(frames(6), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(6))
            tween(TweenInfo.new(frames(69), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896
            })
            task.wait(frames(69))
            tween(TweenInfo.new(frames(77), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(77))
            tween(TweenInfo.new(frames(27), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.03999999910593033,
                Contrast = 0.5,
                Enabled = true,
                Saturation = -0.20000000298023224,
                TintColor = Color3.new(0.82352942228317261, 0.87058824300765991, 0.96078431606292725)
            })
            task.wait(frames(27))
            tween(TweenInfo.new(frames(23), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(23))
            tween(TweenInfo.new(frames(10), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.19999999999999998,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1, 0.67058825492858887, 0.67058825492858887)
            })
            task.wait(frames(10))
            tween(TweenInfo.new(frames(15), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(15))
            tween(TweenInfo.new(frames(2), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                TintColor = Color3.new(1, 0.38039213418960571, 0.38039213418960571)
            })
            task.wait(frames(2))
            tween(TweenInfo.new(frames(3), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(3))
            tween(TweenInfo.new(frames(1), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896
            })
            task.wait(frames(1))
            tween(TweenInfo.new(frames(3), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = -0.029999999329447746,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1372549533843994, 1.1372549533843994, 1.1372549533843994)
            })
            task.wait(frames(3))
            tween(TweenInfo.new(frames(1), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.027499999850988388,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1029412746429443, 1.0205882787704468, 1.0205882787704468)
            })
            task.wait(frames(1))
            tween(TweenInfo.new(frames(14), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.027499999850988388,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1029412746429443, 1.0205882787704468, 1.0205882787704468)
            })
            task.wait(frames(14))
            tween(TweenInfo.new(frames(4), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0.6 })
            task.wait(frames(4))
            tween(TweenInfo.new(frames(2), Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Contrast = -0.3,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(0.82994157075881958, 1, 0.56078433990478516)
            })
            task.wait(frames(2))
            tween(TweenInfo.new(frames(15), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.027499999850988388,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = -0.30000001192092896,
                TintColor = Color3.new(1.1029412746429443, 1.0205882787704468, 1.0205882787704468)
            })
            task.wait(frames(15))
            tween(TweenInfo.new(frames(5), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.027499999850988388,
                Contrast = -0.05000000074505806,
                Enabled = true,
                Saturation = 0.15000000596046448,
                TintColor = Color3.new(1.1029412746429443, 1.0205882787704468, 1.0205882787704468)
            })
            task.wait(frames(5))
            tween(TweenInfo.new(frames(11), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0.05999999865889549,
                Contrast = -0.07000000029802322,
                Enabled = true,
                Saturation = 0.28999999165534973,
                TintColor = Color3.new(1.1029412746429443, 1.0205882787704468, 1.0205882787704468)
            })
            task.wait(frames(11))
            tween(TweenInfo.new(frames(31), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Brightness = 0,
                Contrast = 0.3400000035762787,
                Enabled = true,
                Saturation = 0.23999999463558197,
                TintColor = Color3.new(0.87058824300765991, 0.91764706373214722, 0.97254902124404907)
            })
            task.wait(frames(31))
        end))

        effect:Add(task.spawn(function()
            ltween(Lighting, TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.58039218187332153, 0.47843140363693237, 0.47843140363693237),
                Brightness = 7,
                ClockTime = 11,
                ColorShift_Bottom = Color3.new(0, 0, 0),
                ColorShift_Top = Color3.new(0.61568629741668701, 0.729411780834198, 0.92549020051956177),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 1,
                ExposureCompensation = 1,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 35,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.4901961088180542, 0.20000001788139343, 0.20000001788139343),
                ShadowSoftness = 0.10000000149011612
            })
            ltween(Lighting, TweenInfo.new(frames(23), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.36078432202339172, 0.29411765933036804, 0.23529411852359772),
                Brightness = 1.649999976158142,
                ClockTime = 12.5,
                ColorShift_Bottom = Color3.new(0.58823531866073608, 0.58823531866073608, 0.68627452850341797),
                ColorShift_Top = Color3.new(1, 0.82352942228317261, 0.60784316062927246),
                EnvironmentDiffuseScale = 0.8600000143051147,
                EnvironmentSpecularScale = 0.5699999928474426,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 41,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.64705884456634521, 0.52941179275512695, 0.4117647111415863),
                ShadowSoftness = 0.30000001192092896
            })
            task.wait(frames(23))
            ltween(Lighting, TweenInfo.new(frames(34), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.45042020082473755, 0.36934775114059448, 0.33453384041786194),
                Brightness = 3.8336734771728516,
                ClockTime = 11.887499809265137,
                ColorShift_Bottom = Color3.new(0.34813925623893738, 0.34813925623893738, 0.40616247057914734),
                ColorShift_Top = Color3.new(0.84313726425170898, 0.78511404991149902, 0.73749500513076782),
                EnvironmentDiffuseScale = 0.9171428680419922,
                EnvironmentSpecularScale = 0.7455102205276489,
                ExposureCompensation = 0.4969387650489807,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 38.551021575927734,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.58303320407867432, 0.3949580192565918, 0.32533013820648193),
                ShadowSoftness = 0.21836735308170319
            })
            task.wait(frames(34))
            ltween(Lighting, TweenInfo.new(frames(27), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 16
            })
            task.wait(frames(27))
            ltween(Lighting, TweenInfo.new(frames(7), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.43921568989753723, 0.39215686917304993, 0.32941177487373352),
                Brightness = 1.7000000476837158,
                ColorShift_Bottom = Color3.new(0.80392158031463623, 0.72549021244049072, 0.62745100259780884),
                ColorShift_Top = Color3.new(0.96078431606292725, 0.90196079015731812, 0.80392158031463623),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 0.8999999761581421,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 37.49681091308594,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.68627452850341797, 0.61960786581039429, 0.52941179275512695),
                ShadowSoftness = 0.44999998807907104
            })
            task.wait(frames(7))
            ltween(Lighting, TweenInfo.new(frames(28), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 11
            })
            task.wait(frames(28))
            ltween(Lighting, TweenInfo.new(frames(12), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.58039218187332153, 0.47843140363693237, 0.47843140363693237),
                Brightness = 6,
                ColorShift_Bottom = Color3.new(0, 0, 0),
                ColorShift_Top = Color3.new(0.61568629741668701, 0.729411780834198, 0.92549020051956177),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 1,
                ExposureCompensation = 1,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 155,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.4901961088180542, 0.20000001788139343, 0.20000001788139343),
                ShadowSoftness = 0.10000000149011612
            })
            task.wait(frames(12))
            ltween(Lighting, TweenInfo.new(frames(12), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 16
            })
            task.wait(frames(12))
            ltween(Lighting, TweenInfo.new(frames(7), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.43921568989753723, 0.39215686917304993, 0.32941177487373352),
                Brightness = 1.7000000476837158,
                ColorShift_Bottom = Color3.new(0.80392158031463623, 0.72549021244049072, 0.62745100259780884),
                ColorShift_Top = Color3.new(0.96078431606292725, 0.90196079015731812, 0.80392158031463623),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 0.8999999761581421,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 155,
                OutdoorAmbient = Color3.new(0.68627452850341797, 0.61960786581039429, 0.52941179275512695),
                ShadowSoftness = 0.44999998807907104
            })
            task.wait(frames(7))
            ltween(Lighting, TweenInfo.new(frames(17), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 16
            })
            task.wait(frames(17))
            ltween(Lighting, TweenInfo.new(frames(7), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.43921568989753723, 0.39215686917304993, 0.32941177487373352),
                Brightness = 1.7000000476837158,
                ColorShift_Bottom = Color3.new(0.80392158031463623, 0.72549021244049072, 0.62745100259780884),
                ColorShift_Top = Color3.new(0.96078431606292725, 0.90196079015731812, 0.80392158031463623),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 0.8999999761581421,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.68627452850341797, 0.61960786581039429, 0.52941179275512695),
                ShadowSoftness = 0.44999998807907104
            })
            task.wait(frames(7))
            ltween(Lighting, TweenInfo.new(frames(13), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                GeographicLatitude = 155
            })
            task.wait(frames(13))
            ltween(Lighting, TweenInfo.new(frames(5), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 16,
                GeographicLatitude = 37.49681091308594
            })
            task.wait(frames(5))
            ltween(Lighting, TweenInfo.new(frames(4), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.43921568989753723, 0.39215686917304993, 0.32941177487373352),
                Brightness = 1.7000000476837158,
                ColorShift_Bottom = Color3.new(0.80392158031463623, 0.72549021244049072, 0.62745100259780884),
                ColorShift_Top = Color3.new(0.96078431606292725, 0.90196079015731812, 0.80392158031463623),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 0.8999999761581421,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.68627452850341797, 0.61960786581039429, 0.52941179275512695),
                ShadowSoftness = 0.44999998807907104
            })
            task.wait(frames(4))
            ltween(Lighting, TweenInfo.new(frames(22), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.18823529779911041, 0.21568627655506134, 0.27450981736183167),
                Brightness = 0.699999988079071,
                ClockTime = 14,
                ColorShift_Bottom = Color3.new(0.23529411852359772, 0.27450981736183167, 0.35294118523597717),
                ColorShift_Top = Color3.new(0.39215686917304993, 0.43921568989753723, 0.52941179275512695),
                EnvironmentDiffuseScale = 0.800000011920929,
                EnvironmentSpecularScale = 0.8999999761581421,
                ExposureCompensation = -0.10000000149011612,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 12,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.31372550129890442, 0.35294118523597717, 0.43137255311012268),
                ShadowSoftness = 0.8999999761581421
            })
            task.wait(frames(22))
            ltween(Lighting, TweenInfo.new(frames(18), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.58039218187332153, 0.47843140363693237, 0.47843140363693237),
                Brightness = 7,
                ClockTime = 11,
                ColorShift_Bottom = Color3.new(0, 0, 0),
                ColorShift_Top = Color3.new(0.61568629741668701, 0.729411780834198, 0.92549020051956177),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 1,
                ExposureCompensation = 1,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 155,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.4901961088180542, 0.20000001788139343, 0.20000001788139343),
                ShadowSoftness = 0.10000000149011612
            })
            task.wait(frames(18))
            ltween(Lighting, TweenInfo.new(frames(26), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.58039218187332153, 0.47843140363693237, 0.47843140363693237),
                Brightness = 7,
                ClockTime = 11,
                ColorShift_Bottom = Color3.new(0, 0, 0),
                ColorShift_Top = Color3.new(0.61568629741668701, 0.729411780834198, 0.92549020051956177),
                EnvironmentDiffuseScale = 1,
                EnvironmentSpecularScale = 1,
                ExposureCompensation = 1,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 90,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.4901961088180542, 0.20000001788139343, 0.20000001788139343),
                ShadowSoftness = 0.10000000149011612
            })
            task.wait(frames(26))
            ltween(Lighting, TweenInfo.new(frames(12), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.27450981736183167, 0.30588236451148987, 0.31372550129890442),
                Brightness = 1.399999976158142,
                ClockTime = 17.5,
                ColorShift_Bottom = Color3.new(0.15686275064945221, 0.22745098173618317, 0.3333333432674408),
                ColorShift_Top = Color3.new(0.78431373834609985, 0.7450980544090271, 0.66666668653488159),
                EnvironmentDiffuseScale = 0.6499999761581421,
                EnvironmentSpecularScale = 0.8500000238418579,
                ExposureCompensation = 0.15000000596046448,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 90,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.47058823704719543, 0.50980395078659058, 0.50980395078659058),
                ShadowSoftness = 0.5
            })
            task.wait(frames(12))
            ltween(Lighting, TweenInfo.new(frames(28), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.27450981736183167, 0.31372550129890442, 0.28153905272483826),
                Brightness = 1.149999976158142,
                ColorShift_Bottom = Color3.new(0.15686275064945221, 0.22745098173618317, 0.3333333432674408),
                ColorShift_Top = Color3.new(0.78431373834609985, 0.7450980544090271, 0.66666668653488159),
                EnvironmentDiffuseScale = 0.8299999833106995,
                EnvironmentSpecularScale = 0.9700000286102295,
                ExposureCompensation = 0,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 155,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.47058823704719543, 0.50980395078659058, 0.50980395078659058),
                ShadowSoftness = 0.8199999928474426
            })
            task.wait(frames(28))
            ltween(Lighting, TweenInfo.new(frames(7), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                ClockTime = 8
            })
            task.wait(frames(7))
            ltween(Lighting, TweenInfo.new(frames(49), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Ambient = Color3.new(0.17254902422428131, 0.23529411852359772, 0.32941177487373352),
                Brightness = 2,
                ColorShift_Bottom = Color3.new(0.31372550129890442, 0.39215686917304993, 0.54901963472366333),
                ColorShift_Top = Color3.new(0.66666668653488159, 0.78431373834609985, 0.94117647409439087),
                EnvironmentDiffuseScale = 0.550000011920929,
                EnvironmentSpecularScale = 0.75,
                ExposureCompensation = 0.10000000149011612,
                FogColor = Color3.new(0.75294125080108643, 0.75294125080108643, 0.75294125080108643),
                FogEnd = 100000,
                FogStart = 530,
                GeographicLatitude = 90,
                GlobalShadows = true,
                OutdoorAmbient = Color3.new(0.47058823704719543, 0.56862747669219971, 0.70588237047195435),
                ShadowSoftness = 0.3199999928474426
            })
            task.wait(frames(49))
        end))

        effect:Add(task.spawn(function()
            ltween(Atmosphere, TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.64313727617263794, 0.87058830261230469, 0.78046619892120361),
                Decay = Color3.new(0.4901961088180542, 0.4901961088180542, 0.4901961088180542),
                Density = 0.20000000298023224,
                Glare = 4,
                Haze = 1,
                Offset = 0.3499999940395355
            })
            ltween(Atmosphere, TweenInfo.new(frames(21), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.92156863212585449, 0.72549021244049072, 0.50980395078659058),
                Decay = Color3.new(0.76470589637756348, 0.52941179275512695, 0.37254902720451355),
                Density = 0.2800000011920929,
                Glare = 1.600000023841858,
                Haze = 3.5,
                Offset = 0.550000011920929
            })
            task.wait(frames(21))
            ltween(Atmosphere, TweenInfo.new(frames(42), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.64313727617263794, 0.87058830261230469, 0.78046619892120361),
                Decay = Color3.new(0.4901961088180542, 0.4901961088180542, 0.4901961088180542),
                Density = 0.20000000298023224,
                Glare = 4,
                Haze = 1,
                Offset = 0.3499999940395355
            })
            task.wait(frames(42))
            ltween(Atmosphere, TweenInfo.new(frames(80), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.64313727617263794, 0.87058830261230469, 0.78046619892120361),
                Decay = Color3.new(0.4901961088180542, 0.4901961088180542, 0.4901961088180542),
                Density = 0.20000000298023224,
                Glare = 4,
                Haze = 1,
                Offset = 0.3499999940395355
            })
            task.wait(frames(80))
            ltween(Atmosphere, TweenInfo.new(frames(50), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.64313727617263794, 0.87058830261230469, 0.78046619892120361),
                Decay = Color3.new(0.4901961088180542, 0.4901961088180542, 0.4901961088180542),
                Density = 0.20000000298023224,
                Glare = 4,
                Haze = 1,
                Offset = 0.3499999940395355
            })
            task.wait(frames(50))
            ltween(Atmosphere, TweenInfo.new(frames(40), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.64313727617263794, 0.87058830261230469, 0.78046619892120361),
                Decay = Color3.new(0.4901961088180542, 0.4901961088180542, 0.4901961088180542),
                Density = 0.20000000298023224,
                Glare = 4,
                Haze = 1,
                Offset = 0.3499999940395355
            })
            task.wait(frames(40))
            ltween(Atmosphere, TweenInfo.new(frames(13), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Glare = 1
            })
            task.wait(frames(13))
            ltween(Atmosphere, TweenInfo.new(frames(5), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.82352942228317261, 0.66666668653488159, 0.47058823704719543),
                Decay = Color3.new(0.23529411852359772, 0.47058823704719543, 0.58823531866073608),
                Density = 0.41999998688697815,
                Haze = 3,
                Offset = 0.44999998807907104
            })
            task.wait(frames(5))
            ltween(Atmosphere, TweenInfo.new(frames(38), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Color = Color3.new(0.82352942228317261, 0.66666668653488159, 0.47058823704719543),
                Decay = Color3.new(0.23529411852359772, 0.47058823704719543, 0.58823531866073608),
                Density = 0.3199999928474426,
                Glare = 1,
                Haze = 3.450000047683716,
                Offset = 0.6200000047683716
            })
            task.wait(frames(38))
        end))

        effect:Add(task.spawn(function()
            ltween(Bloom, TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 3,
                Size = 24,
                Threshold = 1
            })
            ltween(Bloom, TweenInfo.new(frames(7), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 3,
                Size = 24,
                Threshold = 1
            })
            task.wait(frames(7))
            ltween(Bloom, TweenInfo.new(frames(14), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.8999999761581421,
                Size = 34,
                Threshold = 1.2000000476837158
            })
            task.wait(frames(14))
            ltween(Bloom, TweenInfo.new(frames(24), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 3,
                Size = 24,
                Threshold = 1
            })
            task.wait(frames(24))
            ltween(Bloom, TweenInfo.new(frames(148), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 3,
                Size = 24,
                Threshold = 1
            })
            task.wait(frames(148))
            ltween(Bloom, TweenInfo.new(frames(25), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.699999988079071,
                Size = 30,
                Threshold = 1.100000023841858
            })
            task.wait(frames(25))
            ltween(Bloom, TweenInfo.new(frames(40), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.699999988079071,
                Size = 30,
                Threshold = 1.100000023841858
            })
            task.wait(frames(40))
            ltween(Bloom, TweenInfo.new(frames(18), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.8999999761581421,
                Size = 32,
                Threshold = 0.8999999761581421
            })
            task.wait(frames(18))
            ltween(Bloom, TweenInfo.new(frames(55), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 5.550000190734863,
                Size = 32,
                Threshold = 3.5
            })
            task.wait(frames(55))
        end))

        effect:Add(task.spawn(function()
            ltween(DOF, TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 25,
                InFocusRadius = 25,
                NearIntensity = 1
            })
            ltween(DOF, TweenInfo.new(frames(12), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 25,
                InFocusRadius = 25,
                NearIntensity = 1
            })
            task.wait(frames(12))
            ltween(DOF, TweenInfo.new(frames(9), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 28,
                InFocusRadius = 16,
                NearIntensity = 0.07999999821186066
            })
            task.wait(frames(9))
            ltween(DOF, TweenInfo.new(frames(24), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 25,
                InFocusRadius = 25,
                NearIntensity = 1
            })
            task.wait(frames(24))
            ltween(DOF, TweenInfo.new(frames(148), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 25,
                InFocusRadius = 25,
                NearIntensity = 1
            })
            task.wait(frames(148))
            ltween(DOF, TweenInfo.new(frames(25), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.699999988079071,
                FocusDistance = 24,
                InFocusRadius = 13,
                NearIntensity = 0.11999999731779099
            })
            task.wait(frames(25))
            ltween(DOF, TweenInfo.new(frames(56), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.699999988079071,
                FocusDistance = 24,
                InFocusRadius = 13,
                NearIntensity = 0.11999999731779099
            })
            task.wait(frames(56))
            ltween(DOF, TweenInfo.new(frames(12), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.6000000238418579,
                FocusDistance = 20,
                InFocusRadius = 11,
                NearIntensity = 0
            })
            task.wait(frames(12))
            ltween(DOF, TweenInfo.new(frames(45), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 1,
                FocusDistance = 22,
                InFocusRadius = 35,
                NearIntensity = 0.7099999785423279
            })
            task.wait(frames(45))
            ltween(DOF, TweenInfo.new(frames(27), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                FarIntensity = 0.550000011920929,
                FocusDistance = 32,
                InFocusRadius = 22,
                NearIntensity = 0
            })
            task.wait(frames(27))
        end))

        effect:Add(task.spawn(function()
            ltween(SunRays, TweenInfo.new(frames(0), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.20000000298023224,
                Spread = 1
            })
            ltween(SunRays, TweenInfo.new(frames(8), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = false
            })
            task.wait(frames(8))
            ltween(SunRays, TweenInfo.new(frames(54), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.20000000298023224,
                Spread = 1
            })
            task.wait(frames(54))
            ltween(SunRays, TweenInfo.new(frames(32), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.20000000298023224,
                Spread = 1
            })
            task.wait(frames(32))
            ltween(SunRays, TweenInfo.new(frames(9), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.1599999964237213,
                Spread = 0.8500000238418579
            })
            task.wait(frames(9))
            ltween(SunRays, TweenInfo.new(frames(36), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                Enabled = true,
                Intensity = 0.5,
                Spread = 0.6299999952316284
            })
            task.wait(frames(36))
        end))
    end))
    effect:Add(task.spawn(function()
        local waitFrame = FrameClock()

        emitVFXForge(FX.Start.Trail_02)
        emit(camPartVFXNeutral.Front)
        waitFrame(9)
        emit(Kenpachi.Highlight)
        waitFrame(15)
        emit(FX.JumpingIn.Start)
        waitFrame(21)
        emit(camPartMauw.Shockwaves.Start)
        waitFrame(53)
        emit(camRig.InkSplats)
        waitFrame(58)
        emitVFXForge(FX.FirstSlasj.Slash_2)
        waitFrame(61)
        emit(FX.FirstSlasj)
        waitFrame(100)
        emit(FX.Dash)
        emit(camPartMauw.Shockwaves.Dash)
        emit(camPartMauw.DashStuff.Start)

        waitFrame(113)
        emit(FX.FootSteps.One)
        waitFrame(120)
        emit(FX.DashTwo)
        emit(camPartMauw.Shockwaves.Dash)
        emit(FX.FootSteps.Two)

        waitFrame(125)
        emitVFXForge(FX.SecondSlash.Slash_2)
        emit(FX.SecondSlash)
        emit(camRig.InkSplats)

        waitFrame(156)
        emitVFXForge(FX.ThirdSlash.Slash_2)
        waitFrame(160)
        emit(FX.ThirdSlash)
        waitFrame(169)
        emit(FX.DashThree)
        waitFrame(197)
        emit(FX.DashThree)
        emit(camRig.InkSplatsEnable)
        emit(camPartMauw.DashStuff.BBB)
        emitVFXForge(FX.BackGroundSceneryJump.Start.Trail_02)
        emit(Kenpachi.Highlight)
        emit(camPartMauw.Shockwaves.Dash)
        emit(FX.BackGroundSceneryJump)

        waitFrame(232)
        emit(FinalEnemy.BlackHighlight)
        emit(Kenpachi.BlackHighlight)

        effect:Add(task.spawn(function()
            local originals = {}
            for _, part in ToTurnTransparentRoof:GetDescendants() do
                if part:IsA("BasePart") then -- MeshPart is already a BasePart
                    originals[part] = part.Transparency
                    part.Transparency = 1
                end
            end

            task.wait(1.2)

            for part, t in originals do
                part.Transparency = t
            end
        end))

        waitFrame(234)
        emit(FX.BackgroundScneryLastSlash.Beams.backgroundStraight.BeamsMain.MainWhiteBackgrond)
        emit(FX.BackgroundScneryLastSlash.Beams.FX)
        waitFrame(240)
        emit(FX.BackgroundScneryLastSlash.ActualVF.MainMesh)
        waitFrame(270)
        emit(camPartMauw.Transition.Ink)
        waitFrame(284)
        emit(camRig.InkSplats)
        waitFrame(297)
        meshEmitter:Enable(camPartVFXNeutral.Roof)
        waitFrame(307)
        emit(FX.SuperBeautifulRoofJump.Wind)
        waitFrame(380)
        emit(FX.JumpingIn)
        waitFrame(405)
        emit(camPartMauw.CameraEffects.In)
        waitFrame(415)
        emit(camPartMauw.Shockwaves.Dash)
        waitFrame(454)
        emit(FX.Land)
        waitFrame(483)
        emit(FX.splatspalt)

        effect:Add(Nodes.PROMPT_OBTAINMENT_OVERLAY:InvokeSelf(properties, function()
            coroutine.resume(thread)
        end))

        local IdleFolder = SceneSpace.IdleAnims
        local KenpachiIdle =
            tm:PlayAnimation(Kenpachi, IdleFolder.AnimationIdleKenpachi, Enum.AnimationPriority.Idle, true)
        local CamIdle = tm:PlayAnimation(camRig, IdleFolder.AnimationIdleCam, Enum.AnimationPriority.Idle, true)

        effect:Add(KenpachiIdle, CamIdle)
    end))

    -- TODO: You should add a black screen fade to play while the cutscene is loading
    -- TODO: You should unfade the black screen and start playing the cutscene. With the
    -- provided tracks you can also setup your timings
    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    effect:Add(GeneralUtils:PlaySound(game.SoundService, SceneSpace.SFX.CutsceneSFX, true))
    -- TODO: Cutscene is finished, this should instantly cleanup the junk and the effect
    -- once this task ends

    effect:Add(function()
        coroutine.resume(thread)
    end)
    coroutine.yield(thread)
end
