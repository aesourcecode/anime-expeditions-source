local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Terrain = game.Workspace:WaitForChild("Terrain")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")

local EffectClass = require(script.EffectClass)
local MaidClass = require("@packages/Maid")
local Maps = require(script.Maps)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local CurrentLighting = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Lighting"):WaitForChild("Default")
local CurrentMapEffect, CurrentGamemodeEffect
local currentMapFolder

local DefaultPropertyList = {
    Ambient = Color3.fromRGB(0, 0, 0),
    Brightness = 2,
    ColorShift_Bottom = Color3.fromRGB(0, 0, 0),
    ColorShift_Top = Color3.fromRGB(0, 0, 0),
    EnvironmentDiffuseScale = 1,
    EnvironmentSpecularScale = 1,
    OutdoorAmbient = Color3.fromRGB(128, 128, 128),
    ShadowSoftness = 0.2,

    ClockTime = 14,
    GeographicLatitude = 41.733,

    ExposureCompensation = 0,

    FogColor = Color3.fromRGB(192, 192, 192),
    FogEnd = 100000,
    FogStart = 0
}

-- // Change lighting
local function loadTerrainData(terrainRegion)
    if not terrainRegion then
        return
    end

    local waterProperties = terrainRegion:FindFirstChild("WaterProperties")
    local materialColors = terrainRegion:FindFirstChild("MaterialColors")
    if not waterProperties or not materialColors then
        return
    end

    for _, propertyObj in waterProperties:GetChildren() do
        workspace.Terrain[propertyObj.Name] = propertyObj.Value
    end
    for _, propertyObj in materialColors:GetChildren() do
        workspace.Terrain:SetMaterialColor(Enum.Material[propertyObj.Name], propertyObj.Value)
    end
end

local function setProperty(property: string, value: any): boolean
    local success, result = pcall(function()
        game.Lighting[property] = value
    end)

    if not success then
        warn(result)
    end

    return success
end

local function setProperties(properties: {})
    for property, value in properties do
        setProperty(property, value)
    end
end

-- Clouds only render under Terrain, so a preset's Clouds always go there
local function isTerrainObj(obj: Instance): boolean
    return obj:GetAttribute("IsTerrainObj") == true or obj:IsA("Clouds")
end

local function clearTerrain()
    for _, obj in Terrain:GetChildren() do
        if isTerrainObj(obj) then
            obj:Destroy()
        end
    end
end

local function clearLighting()
    Lighting:ClearAllChildren()
    setProperties(DefaultPropertyList)
end

local activeTweens = {}
local transitionVersion = 0
local effectProperties = {
    Atmosphere = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" },
    BloomEffect = { "Intensity", "Size", "Threshold" },
    BlurEffect = { "Size" },
    ColorCorrectionEffect = { "Brightness", "Contrast", "Saturation", "TintColor" },
    DepthOfFieldEffect = { "FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity" },
    SunRaysEffect = { "Intensity", "Spread" },
    Clouds = { "Cover", "Density", "Color" }
}
local neutralProperties = {
    Atmosphere = { Density = 0, Glare = 0, Haze = 0 },
    BloomEffect = { Intensity = 0 },
    BlurEffect = { Size = 0 },
    ColorCorrectionEffect = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) },
    DepthOfFieldEffect = { FarIntensity = 0, NearIntensity = 0 },
    SunRaysEffect = { Intensity = 0 },
    Clouds = { Cover = 0 }
}

const function isCloudsPreset(obj: Instance): boolean
    return obj:IsA("Configuration") and obj.Name == "Clouds"
end

const function buildClouds(preset: Instance): Clouds
    const clouds = Instance.new("Clouds")
    clouds.Name = preset.Name
    for _, property in effectProperties.Clouds do
        const value = preset:GetAttribute(property)
        if value ~= nil then
            (clouds :: any)[property] = value
        end
    end
    return clouds
end

local function cancelLightingTransition()
    transitionVersion += 1
    for _, tween in activeTweens do
        tween:Cancel()
    end
    table.clear(activeTweens)
end

local function tweenLightingConfig(config, duration)
    local version = transitionVersion
    local styleName = currentMapFolder:GetAttribute("LightingTransitionEasingStyle") or "Sine"
    local directionName = currentMapFolder:GetAttribute("LightingTransitionEasingDirection") or "InOut"
    local info = TweenInfo.new(
        duration,
        Enum.EasingStyle[styleName] or Enum.EasingStyle.Sine,
        Enum.EasingDirection[directionName] or Enum.EasingDirection.InOut
    )
    local function tween(object, goals)
        if not next(goals) then
            return
        end
        local animation = TweenService:Create(object, info, goals)
        table.insert(activeTweens, animation)
        animation:Play()
    end
    local goals = table.clone(DefaultPropertyList)
    for property, value in config:GetAttributes() do
        local ok, current = pcall(function()
            return Lighting[property]
        end)
        if ok then
            if typeof(value) == "number" or typeof(value) == "Color3" then
                goals[property] = value
            else
                setProperty(property, value)
            end
        end
    end
    tween(Lighting, goals)
    local used = {}
    for _, child in config:GetChildren() do
        local target = if isCloudsPreset(child) then buildClouds(child) else child
        if target:IsA("Folder") or target:IsA("Configuration") then
            continue
        end
        local parent = isTerrainObj(target) and Terrain or Lighting
        local properties = effectProperties[target.ClassName]
        local existing
        for _, child in parent:GetChildren() do
            if not used[child] and child.ClassName == target.ClassName and child.Name == target.Name then
                existing = child
                break
            end
        end
        if properties then
            if not existing then
                existing = target:Clone()
                for property, value in neutralProperties[target.ClassName] or {} do
                    existing[property] = value
                end
                existing.Parent = parent
            end
            used[existing] = true
            local effectGoals = {}
            for _, property in properties do
                effectGoals[property] = target[property]
            end
            if target:IsA("PostEffect") then
                existing.Enabled = target.Enabled
                if
                    Nodes.GET_SETTING_VALUE:InvokeSelf("LowDetailMode")
                    or (
                        target:IsA("DepthOfFieldEffect")
                        and Nodes.GET_SETTING_VALUE:InvokeSelf("DepthOfFieldEnabled") == false
                    )
                then
                    existing.Enabled = false
                end
                if not target.Enabled then
                    for property, value in neutralProperties[target.ClassName] or {} do
                        effectGoals[property] = value
                    end
                end
            end
            tween(existing, effectGoals)
        else
            -- Sky textures and other discrete settings cannot be interpolated.
            local clone = target:Clone()
            clone.Parent = parent
            used[clone] = true
        end
    end
    for _, parent in { Lighting, Terrain } do
        for _, child in parent:GetChildren() do
            if used[child] or (parent == Terrain and not isTerrainObj(child)) then
                continue
            end
            local neutral = neutralProperties[child.ClassName]
            if neutral then
                tween(child, neutral)
                task.delay(duration, function()
                    if transitionVersion == version and child.Parent then
                        child:Destroy()
                    end
                end)
            else
                child:Destroy()
            end
        end
    end
    task.delay(duration, function()
        if transitionVersion == version then
            table.clear(activeTweens)
        end
    end)
end

-- Menus can show their own preset while open. CurrentLighting keeps tracking the real
-- lighting underneath, so closing the menu restores whatever is current by then.
local lightingOverrides = {}

local function applyLighting(lightingConfig, canTween: boolean?)
    cancelLightingTransition()

    local hasNightTimeEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("NightTimeEnabled")
    local darkLighting = lightingConfig:FindFirstChild("NightConfig")

    if hasNightTimeEnabled and darkLighting then
        lightingConfig = darkLighting
    end

    local duration = canTween and currentMapFolder and currentMapFolder:GetAttribute("LightingTransitionTime") or 0
    if type(duration) == "number" and duration > 0 then
        tweenLightingConfig(lightingConfig, duration)
        return
    end

    clearLighting()
    clearTerrain()
    for _, child in lightingConfig:GetChildren() do
        local clone = if isCloudsPreset(child) then buildClouds(child) else child:Clone()
        clone.Parent = isTerrainObj(clone) and Terrain or Lighting
    end

    setProperties(lightingConfig:GetAttributes())
end

local function refreshLighting(canTween: boolean?)
    local override = lightingOverrides[#lightingOverrides]
    if override then
        applyLighting(override.Config)
        return
    end

    local lightingConfig = CurrentLighting
    if not lightingConfig then
        return
    end

    if lightingConfig.Name == "Lobby" or lightingConfig.Name == "Default" then
        local isEventThemeEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("EventThemeEnabled")
        local eventLighting = Assets.Lighting:FindFirstChild("Event")
        if isEventThemeEnabled and eventLighting then
            lightingConfig = eventLighting
        end
    end

    applyLighting(lightingConfig, canTween)
end

local function changeLighting(lightingConfig)
    if not lightingConfig then
        return
    end

    CurrentLighting = lightingConfig
    if lightingOverrides[1] then
        return
    end

    refreshLighting(true)
end

local function loadMapMusic(mapName)
    Nodes.SET_MUSIC_POOL:FireSelf(mapName)
end

local function loadMapEffects(mapName, mapFolder: Folder | Model?)
    if CurrentMapEffect and CurrentMapEffect.Parameters.MapName == mapName then
        local mapSettings = Maps[mapName]
        if
            not mapSettings
            or not mapSettings.ReloadOnMapChange
            or CurrentMapEffect.Parameters.MapFolder == mapFolder
        then
            return
        end
    end

    if CurrentMapEffect then
        CurrentMapEffect:Destroy()
        CurrentMapEffect = nil
    end

    if not mapName or not Maps[mapName] then
        return
    end

    local effects = Maps[mapName].Effects or {}
    CurrentMapEffect = EffectClass.new({
        MapName = mapName,
        MapFolder = mapFolder,
        IsCurrentMap = function()
            return currentMapFolder == mapFolder
        end,
        Effects = effects
    })
end

local function loadGamemodeEffects(parameters: {}?)
    local gamemode = parameters and parameters.Gamemode
    if CurrentGamemodeEffect and CurrentGamemodeEffect.Parameters.Gamemode == gamemode then
        return
    end

    if CurrentGamemodeEffect then
        CurrentGamemodeEffect:Destroy()
        CurrentGamemodeEffect = nil
    end

    if not gamemode then
        return
    end

    CurrentGamemodeEffect = EffectClass.new({
        Gamemode = gamemode,
        GameParameters = parameters,
        Effects = { [gamemode] = {} }
    })
end

Nodes.GET_MAP_EFFECT_CLASS:Connect(function()
    return CurrentMapEffect
end)
Nodes.GET_GAMEMODE_EFFECT_CLASS:Connect(function()
    return CurrentGamemodeEffect
end)

Nodes.GET_LIGHTING:Connect(function()
    return CurrentLighting
end)

Nodes.CHANGE_LIGHTING:Connect(function(lightingConfig: string | Configuration | Folder)
    if typeof(lightingConfig) == "string" then
        lightingConfig = Assets.Lighting:FindFirstChild(lightingConfig)
    end

    if lightingConfig then
        changeLighting(lightingConfig)
    end
end)

Nodes.PUSH_LIGHTING_OVERRIDE:Connect(function(lightingConfig: string | Configuration)
    if typeof(lightingConfig) == "string" then
        lightingConfig = Assets.Lighting:FindFirstChild(lightingConfig)
    end
    if not lightingConfig then
        return
    end

    local override = { Config = lightingConfig }
    table.insert(lightingOverrides, override)
    refreshLighting()

    return function()
        local index = table.find(lightingOverrides, override)
        if not index then
            return
        end

        local wasActive = index == #lightingOverrides
        table.remove(lightingOverrides, index)
        if wasActive then
            refreshLighting()
        end
    end
end)

Nodes.GET_LIGHTING_OVERRIDE:Connect(function()
    local override = lightingOverrides[#lightingOverrides]
    return override and override.Config
end)

Nodes.GET_LIGHTING_PRESET:Connect(function() end)
Nodes.MAP_LOAD_SETTINGS:Connect(function(mapName: string, mapFolder: Folder | Model?, ignoreMusic: boolean?)
    if not mapFolder then
        return
    end
    if currentMapFolder == mapFolder then
        return
    end
    currentMapFolder = mapFolder

    local terrainRegion = mapFolder and mapFolder:FindFirstChildOfClass("TerrainRegion")
    local lightingConfig = Nodes.GET_LIGHTING_PRESET:InvokeSelf()
        or (mapFolder and mapFolder:FindFirstChild("LightingConfig"))
        or Assets.Lighting.Default

    if CurrentLighting ~= lightingConfig then
        loadTerrainData(terrainRegion)
        changeLighting(lightingConfig)
    end

    if not ignoreMusic then
        loadMapMusic(mapName)
    end

    loadMapEffects(mapName, mapFolder)

    if mapFolder and lightingConfig == Assets.Lighting.Default then
        local conn
        conn = mapFolder.ChildAdded:Connect(function(child)
            if child.Name ~= "LightingConfig" then
                return
            end
            conn:Disconnect()
            if currentMapFolder == mapFolder and CurrentLighting ~= child then
                loadTerrainData(terrainRegion)
                changeLighting(child)
            end
        end)
    end
end)

Nodes.GAMEMODE_LOAD_SETTINGS:Connect(loadGamemodeEffects)

-- // Path visualizers
local PathVisualizer = require(script.PathVisualizer)
local pathVisualizerMeshes = VisualEffects:WaitForChild("PathVisualizer")
local pathVisualizer = PathVisualizer.new(
    pathVisualizerMeshes:FindFirstChild("Style3") or pathVisualizerMeshes:WaitForChild("Style1"),
    function()
        return UnitUtils:GetRaycastIgnoreList()
    end
)

Nodes.SHOW_PATH_VISUALIZER:Connect(function(paths)
    pathVisualizer:Show(paths)
end)
Nodes.HIDE_PATH_VISUALIZER:Connect(function(paths)
    pathVisualizer:Hide(paths)
end)
Nodes.CLEAR_PATH_VISUALIZER:Connect(function()
    pathVisualizer:Clear()
end)
Nodes.BIND_SETTING:InvokeSelf("PathVisualizerEnabled", function(doShow: boolean)
    pathVisualizer:SetEnabled(doShow)
end)

local RiftAlternatePathColor = Color3.fromRGB(255, 50, 50)
Nodes.GAMEMODE_LOAD_SETTINGS:Connect(function(parameters)
    local gamemode = parameters and parameters.Gamemode
    pathVisualizer:SetAlternatePathColor(if gamemode == "Rift" then RiftAlternatePathColor else nil)
end)

script.Destroying:Connect(function()
    pathVisualizer:Destroy()
end)

-- // Settings
local hasDepthOfFieldEnabled = true
Nodes.BIND_SETTING:InvokeSelf("DepthOfFieldEnabled", function(doShow: boolean)
    hasDepthOfFieldEnabled = doShow
    for _, child in Lighting:GetChildren() do
        if not child:IsA("DepthOfFieldEffect") then
            continue
        end
        child.Enabled = hasDepthOfFieldEnabled
    end
end)

Lighting.ChildAdded:Connect(function(child)
    if not child:IsA("DepthOfFieldEffect") then
        return
    end
    child.Enabled = hasDepthOfFieldEnabled
end)

local lowQualityMaid = MaidClass.new()
local ToggleableClasses = {
    BloomEffect = true,
    BlurEffect = true,
    DepthOfFieldEffect = true,
    Beam = true,
    ParticleEmitter = true,
    Trail = true
}

local function setLowQualityProperties(descendant: any, isLowQualityMode: boolean?)
    if CollectionService:HasTag(descendant, "IgnoreLowDetailMode") then
        return
    end
    if descendant:IsA("Decal") then
        if not descendant:GetAttribute("Transparency") then
            descendant:SetAttribute("Transparency", descendant.Transparency)
        end
        descendant.Transparency = (not isLowQualityMode) and descendant:GetAttribute("Transparency") or 1
    end

    if descendant:IsA("BasePart") then
        if not descendant:GetAttribute("CastShadow") then
            descendant:SetAttribute("CastShadow", descendant.CastShadow)
        end
        descendant.CastShadow = (not isLowQualityMode) and descendant:GetAttribute("CastShadow") or false
    end

    if descendant:IsA("PointLight") or descendant:IsA("SpotLight") then
        if not descendant:GetAttribute("Shadows") then
            descendant:SetAttribute("Shadows", descendant.Shadows)
        end
        descendant.Shadows = (not isLowQualityMode) and descendant:GetAttribute("Shadows") or false
    end

    if ToggleableClasses[descendant.ClassName] then
        if not descendant:GetAttribute("Enabled") then
            descendant:SetAttribute("Enabled", descendant.Enabled)
        end
        descendant.Enabled = (not isLowQualityMode) and descendant:GetAttribute("Enabled") or false
    end
end

Nodes.BIND_SETTING:InvokeSelf("LowDetailMode", function(isLowQualityMode: boolean)
    for _, category in { workspace:GetDescendants(), game.Lighting:GetChildren() } do
        for _, descendant in category do
            setLowQualityProperties(descendant, isLowQualityMode)
        end
    end

    -- local hqmLobby = CollectionService:GetTagged("HQMLobby") for _, object in hqmLobby
    -- do if not object:IsA("PointLight") or not object:IsA("Beam") or not
    -- object:IsA("ParticleEmitter") then continue end object.Enabled = isLowQualityMode
    -- end

    if not isLowQualityMode then
        lowQualityMaid:Destroy()
        return
    end

    lowQualityMaid.WorkspaceDescendantAdded = game.Workspace.DescendantAdded:Connect(function(descendant)
        setLowQualityProperties(descendant, isLowQualityMode)
    end)

    lowQualityMaid.LightingDescendantAdded = game.Workspace.DescendantAdded:Connect(function(descendant)
        setLowQualityProperties(descendant, isLowQualityMode)
    end)
end)

Nodes.BIND_SETTING:InvokeSelf("NightTimeEnabled", function(nightTimeEnabled: boolean)
    if not CurrentLighting then
        return
    end
    refreshLighting(true)
end)
Nodes.BIND_SETTING:InvokeSelf("EventThemeEnabled", function(eventThemeEnabled: boolean)
    if not CurrentLighting then
        return
    end
    refreshLighting(true)
end)
