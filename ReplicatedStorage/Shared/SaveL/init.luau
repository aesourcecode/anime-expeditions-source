-- LightingFX (ModuleScript)
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LightingFX = {}

-- Set true while debugging to surface properties that fail to read or write.
LightingFX.Debug = false

local LIGHTING_PROPS = {
    Ambient = true,
    OutdoorAmbient = true,
    ColorShift_Top = true,
    ColorShift_Bottom = true,
    FogColor = true,
    Brightness = true,
    ClockTime = true,
    ExposureCompensation = true,
    EnvironmentDiffuseScale = true,
    EnvironmentSpecularScale = true,
    FogEnd = true,
    FogStart = true,
    GeographicLatitude = true,
    ShadowSoftness = true,
    GlobalShadows = true
}
local LightingPresets = require(script.Saver)
local Maid = require("@packages/Maid")
local POST_EFFECT_CLASSES = {
    "BloomEffect",
    "ColorCorrectionEffect",
    "ColorGradingEffect",
    "SunRaysEffect",
    "DepthOfFieldEffect",
    "BlurEffect"
}
local EFFECT_PROPS = {
    "Enabled",
    "Brightness",
    "Contrast",
    "Saturation",
    "TintColor",
    "TonemapperPreset",
    "Intensity",
    "Size",
    "Threshold",
    "Spread",
    "FarIntensity",
    "FocusDistance",
    "InFocusRadius",
    "NearIntensity"
}
local ATMOS_PROPS = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" }
local SKY_PROPS = {
    "CelestialBodiesShown",
    "MoonAngularSize",
    "MoonTextureId",
    "SkyboxBk",
    "SkyboxDn",
    "SkyboxFt",
    "SkyboxLf",
    "SkyboxRt",
    "SkyboxUp",
    "StarCount",
    "SunAngularSize",
    "SunTextureId"
}
local FLASH_NAME = "LightingFX_Flash"
local function debugWarn(message)
    if LightingFX.Debug then
        warn("[LightingFX] " .. message)
    end
end
local function safeGet(obj, prop)
    local target = obj
    local ok, v = pcall(function()
        return target[prop]
    end)
    if ok then
        return v
    end
    return nil
end
local function safeSet(obj, prop, v)
    local target = obj
    local ok, err = pcall(function()
        target[prop] = v
    end)
    if not ok then
        debugWarn(("could not set %s.%s -> %s"):format(obj.ClassName, prop, tostring(err)))
    end
    return ok
end
local function isTweenable(val)
    local t = typeof(val)
    return t == "number"
        or t == "Color3"
        or t == "Vector2"
        or t == "Vector3"
        or t == "UDim"
        or t == "UDim2"
        or t == "CFrame"
end
local function resolveFlash(opts)
    if opts == true or opts == nil then
        return {}
    end
    if type(opts) == "number" then
        local fadeIn = opts * 0.25
        return { FadeIn = fadeIn, Hold = 0, FadeOut = opts - fadeIn }
    end
    return opts
end
local function tween(obj, time, props)
    if not obj or not props or not next(props) then
        return {}
    end
    if not time or time <= 0 then
        for k, v in pairs(props) do
            safeSet(obj, k, v)
        end
        return {}
    end
    local toTween, toSet = {}, {}
    for k, v in pairs(props) do
        if isTweenable(v) then
            toTween[k] = v
        else
            toSet[k] = v
        end
    end
    for k, v in pairs(toSet) do
        safeSet(obj, k, v)
    end
    if next(toTween) then
        -- One bad property makes Create throw for the whole set, which would abort the
        -- rest of the apply; fall back to setting them directly.
        local ok, result = pcall(TweenService.Create, TweenService, obj, TweenInfo.new(time), toTween)
        if not ok then
            debugWarn(("tween failed on %s -> %s"):format(obj.ClassName, tostring(result)))
            for k, v in pairs(toTween) do
                safeSet(obj, k, v)
            end
            return {}
        end
        result:Play()
        return result
    end
    return {}
end
-- Find a Lighting child of the given class, ignoring our temporary flash effect.
local function findFX(className)
    for _, child in ipairs(Lighting:GetChildren()) do
        if child.Name ~= FLASH_NAME and child:IsA(className) then
            return child
        end
    end
end
local function getOrCreate(className, cleanupTasks)
    local inst = findFX(className)
    if not inst then
        inst = Instance.new(className)
        inst.Name = className
        inst.Parent = Lighting
        table.insert(cleanupTasks, inst)
    end
    return inst
end
local function readProps(inst, propList)
    local out = {}
    for _, prop in ipairs(propList) do
        local v = safeGet(inst, prop)
        if v ~= nil then
            out[prop] = v
        end
    end
    return out
end

local function cleanupTask(custom_task)
    local success, result = pcall(function()
        if typeof(custom_task) == "boolean" then
            warn(debug.traceback())
            return
        end

        if type(custom_task) == "function" then
            local success, result = pcall(custom_task)
            if not success then
                warn("Maid: Cleanup task failed!\n", debug.traceback())
                warn(result)
            end
        elseif typeof(custom_task) == "RBXScriptConnection" then
            custom_task:Disconnect()
        elseif typeof(custom_task) == "thread" then
            local success, result = pcall(task.cancel, custom_task)
            -- if not success then warn("unable to cancel thread\n",debug.traceback()) end
        elseif typeof(custom_task) == "table" and not custom_task.Destroy then
            if custom_task.Disconnect then
                custom_task:Disconnect()
            else
                for _, nestedTask in custom_task do
                    cleanupTask(nestedTask)
                end
            end
        elseif typeof(custom_task) == "Instance" then
            if custom_task:IsA("AnimationTrack") then
                custom_task:Stop()
            elseif custom_task:IsA("Tween") then
                custom_task:Cancel()
            else
                custom_task:Destroy()
            end
        elseif custom_task.Destroy then
            custom_task:Destroy()
        end
    end)
    if not success then
        warn(result)
    end
end

-- Briefly washes the screen out with a temporary ColorCorrectionEffect. onPeak runs at
-- the brightest moment, so any visible change there is hidden.
local function doFlash(opts, onPeak)
    opts = resolveFlash(opts)
    local intensity = opts.Intensity or 1
    local fadeIn = opts.FadeIn or 0.1
    local fadeOut = opts.FadeOut or 0.4
    local hold = opts.Hold or 0
    local color = opts.Color or Color3.new(1, 1, 1)

    -- Built before the thread starts so the caller can always cancel it.
    local fx = Instance.new("ColorCorrectionEffect")
    fx.Name = FLASH_NAME
    fx.Brightness = 0
    fx.Contrast = 0
    fx.Saturation = 0
    fx.TintColor = color
    fx.Parent = Lighting

    local cleanupTasks = { fx }
    table.insert(
        cleanupTasks,
        task.spawn(function()
            local up = TweenService:Create(fx, TweenInfo.new(fadeIn), { Brightness = intensity })
            table.insert(cleanupTasks, up)
            up:Play()
            up.Completed:Wait()
            if onPeak then
                local ok, err = pcall(onPeak)
                if not ok then
                    warn("[LightingFX] flash onPeak error: " .. tostring(err))
                end
            end
            if hold > 0 then
                task.wait(hold)
            end
            local down = TweenService:Create(fx, TweenInfo.new(fadeOut), { Brightness = 0 })
            table.insert(cleanupTasks, down)
            down:Play()
            down.Completed:Wait()
            fx:Destroy()
        end)
    )

    return function()
        cleanupTask(cleanupTasks)
    end
end
function LightingFX.FromConfig(config)
    local data = { Lighting = {}, Atmosphere = nil, Sky = nil, Effects = {} }
    for prop in pairs(LIGHTING_PROPS) do
        local v = config:GetAttribute(prop)
        if v ~= nil then
            data.Lighting[prop] = v
        end
    end
    for _, child in ipairs(config:GetChildren()) do
        if child:IsA("Atmosphere") then
            data.Atmosphere = readProps(child, ATMOS_PROPS)
        elseif child:IsA("Sky") then
            data.Sky = readProps(child, SKY_PROPS)
        else
            for _, className in ipairs(POST_EFFECT_CLASSES) do
                if child:IsA(className) then
                    data.Effects[className] = readProps(child, EFFECT_PROPS)
                    break
                end
            end
        end
    end
    if not next(data.Lighting) then
        warn(
            ("[LightingFX] '%s' has no lighting attributes, so Ambient / Brightness / ClockTime / fog will keep their current values. Run LightingFX.CaptureToConfig(config) in Studio to author them."):format(
                config:GetFullName()
            )
        )
    end
    return data
end
-- Studio helper: stamps the CURRENT Lighting onto a config folder — values as attributes,
-- Atmosphere / Sky / post-effects as cloned children.
function LightingFX.CaptureToConfig(config)
    for prop in pairs(LIGHTING_PROPS) do
        config:SetAttribute(prop, safeGet(Lighting, prop))
    end
    for _, child in ipairs(config:GetChildren()) do
        if child:IsA("Atmosphere") or child:IsA("Sky") or child:IsA("PostEffect") then
            child:Destroy()
        end
    end
    for _, child in ipairs(Lighting:GetChildren()) do
        if child.Name ~= FLASH_NAME and (child:IsA("Atmosphere") or child:IsA("Sky") or child:IsA("PostEffect")) then
            child:Clone().Parent = config
        end
    end
    return config
end
local function normalize(input)
    if typeof(input) == "Instance" then
        return LightingFX.FromConfig(input)
    end
    if input.Effects or input.Lighting then
        return input
    end
    local lighting, effects = {}, {}
    for k, v in pairs(input) do
        if LIGHTING_PROPS[k] then
            lighting[k] = v
        elseif table.find(POST_EFFECT_CLASSES, k) then
            effects[k] = v
        end
    end
    return {
        Lighting = lighting,
        Atmosphere = input.Atmosphere,
        Sky = input.Sky,
        Effects = effects
    }
end
function LightingFX.Snapshot()
    local snap = { Lighting = {}, Atmosphere = nil, Sky = nil, Effects = {} }
    for prop in pairs(LIGHTING_PROPS) do
        snap.Lighting[prop] = safeGet(Lighting, prop)
    end
    local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
    if atmos then
        snap.Atmosphere = readProps(atmos, ATMOS_PROPS)
    end
    local sky = Lighting:FindFirstChildOfClass("Sky")
    if sky then
        snap.Sky = readProps(sky, SKY_PROPS)
    end
    for _, className in ipairs(POST_EFFECT_CLASSES) do
        local fx = findFX(className)
        if fx then
            snap.Effects[className] = readProps(fx, EFFECT_PROPS)
        end
    end
    return snap
end
-- opts.Exclusive (optional, default false) disables any post-effect the setup does not
-- mention, so the setup replaces the current look instead of merging into it. Atmosphere
-- and Sky are untouched when the setup omits them.
function LightingFX.Apply(input, tweenIn, flash, opts)
    local cleanupTasks = {}
    local data = normalize(input)
    tweenIn = tweenIn or 0
    local exclusive = opts and opts.Exclusive or false
    local function applyNow()
        table.insert(cleanupTasks, tween(Lighting, tweenIn, data.Lighting))
        if data.Atmosphere then
            table.insert(cleanupTasks, tween(getOrCreate("Atmosphere", cleanupTasks), tweenIn, data.Atmosphere))
        end
        if data.Sky then
            table.insert(cleanupTasks, tween(getOrCreate("Sky", cleanupTasks), 0, data.Sky))
        end
        for _, className in ipairs(POST_EFFECT_CLASSES) do
            local props = data.Effects[className]
            if props then
                table.insert(cleanupTasks, tween(getOrCreate(className, cleanupTasks), tweenIn, props))
            elseif exclusive then
                local existing = findFX(className)
                if existing then
                    safeSet(existing, "Enabled", false)
                end
            end
        end
    end
    if flash then
        table.insert(cleanupTasks, doFlash(flash, applyNow))
    else
        applyNow()
    end
    return function()
        cleanupTask(cleanupTasks)
    end
end
function LightingFX.Restore(snapshot, tweenOut)
    local cleanupTasks = {}
    tweenOut = tweenOut or 0
    table.insert(cleanupTasks, tween(Lighting, tweenOut, snapshot.Lighting))
    if snapshot.Atmosphere then
        local a = Lighting:FindFirstChildOfClass("Atmosphere")
        if a then
            table.insert(cleanupTasks, tween(a, tweenOut, snapshot.Atmosphere))
        end
    end
    if snapshot.Sky then
        local s = Lighting:FindFirstChildOfClass("Sky")
        if s then
            table.insert(cleanupTasks, tween(s, 0, snapshot.Sky))
        end
    end
    for className, props in pairs(snapshot.Effects) do
        local fx = findFX(className)
        if fx then
            table.insert(cleanupTasks, tween(fx, tweenOut, props))
        end
    end
    return function()
        cleanupTask(cleanupTasks)
    end
end
function LightingFX.Scope(input, duration, tweenIn, tweenOut, flashIn, flashOut)
    local maid = Maid.new()
    local snap = LightingFX.Snapshot()
    maid:GiveTask(LightingFX.Apply(input, tweenIn, flashIn))
    local function exit()
        if flashOut then
            maid:GiveTask(doFlash(flashOut, function()
                maid:GiveTask(LightingFX.Restore(snap, tweenOut or 0))
            end))
        else
            maid:GiveTask(LightingFX.Restore(snap, tweenOut or 0))
        end
    end
    maid:GiveTask(task.delay(duration, exit))
    maid:GiveTask(function()
        LightingFX.Restore(snap)
    end)
    return maid
end
-- Standalone flash, no scene change.
function LightingFX.Flash(opts)
    return doFlash(opts)
end
function LightingFX.Save(name)
    local snap = LightingFX.Snapshot()
    LightingPresets.Save(name, snap)
    return snap
end
function LightingFX.Load(name, tweenIn, flash, opts)
    local data = LightingPresets.Get(name)
    if not data then
        warn("[LightingFX] no preset named '" .. tostring(name) .. "'")
        return false
    end
    LightingFX.Apply(data, tweenIn, flash, opts)
    return true
end
return LightingFX
