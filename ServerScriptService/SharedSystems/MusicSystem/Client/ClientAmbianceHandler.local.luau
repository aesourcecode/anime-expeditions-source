local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Nodes = require(ReplicatedStorage.Nodes)

local AmbienceFolder = SoundService.SFX.Ambience

local FADE_TIME = 2
local BASE_VOLUME = 1.5

local currentSound: Sound? = nil
local currentMap: string? = nil
local ambienceVolume = 1

local function getSound(mapName: string): Sound?
    local folder = AmbienceFolder:FindFirstChild(mapName)
    if not folder then
        return nil
    end

    local isNight = Nodes.GET_SETTING_VALUE:InvokeSelf("NightTimeEnabled")
    return (isNight and folder:FindFirstChild("Night")) or folder:FindFirstChild("Default")
end

local function playAmbience(mapName: string)
    local newSound = getSound(mapName)
    currentMap = mapName

    if currentSound == newSound then
        return
    end

    if currentSound then
        local fading = currentSound
        TweenService:Create(fading, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
        task.delay(FADE_TIME, function()
            fading:Stop()
            fading.Volume = 0
        end)
    end

    currentSound = newSound
    if not newSound then
        return
    end

    newSound.Volume = 0
    newSound.Looped = true
    newSound:Play()
    TweenService:Create(newSound, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Linear), {
        Volume = BASE_VOLUME * ambienceVolume
    }):Play()
end

Nodes.MAP_LOAD_SETTINGS:Connect(function(mapName: string)
    playAmbience(mapName)
end)

Nodes.BIND_SETTING:InvokeSelf("AmbientVolume", function(value: number)
    ambienceVolume = value or 1
    if currentSound and currentSound.IsPlaying then
        currentSound.Volume = BASE_VOLUME * ambienceVolume
    end
end)

Nodes.BIND_SETTING:InvokeSelf("NightTimeEnabled", function()
    if currentMap then
        playAmbience(currentMap)
    end
end)
