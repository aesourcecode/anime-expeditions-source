local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local MusicInfo = Information.MusicInfo
local MusicFolder = SoundService.SFX.Music
local fadeMaid = Maid.new()

local BASE_VOLUME = 0.5
local FADE_TIME = 0.75
local EVENT_THEME = "HalloweenLobbyMusic" -- = "SummerLobbyMusic"

local State = {
    Volume = 1,
    Duck = 1,
    Music = nil :: Sound?,
    Pool = nil :: string?,
    LastPool = nil :: string?,
    ZonePool = nil :: string?,
    ZoneSong = nil :: string?,
    Maid = Maid.new()
}

-- Setup sounds
for _, sound in MusicFolder:QueryDescendants("Sound") do
    sound.Looped = false

    if not sound:GetAttribute("OriginalVolume") then
        sound:SetAttribute("OriginalVolume", sound.Volume)
        sound.Volume = 0
    end
end

local function applyVolume(sound: Sound)
    local base = sound:GetAttribute("OriginalVolume") or sound.Volume
    sound.Volume = BASE_VOLUME * base * State.Volume * State.Duck
end

local function fadeSound(sound: Sound, volume: number, duration: number)
    local goal = {
        Volume = (sound:GetAttribute("OriginalVolume") or sound.Volume)
            * BASE_VOLUME
            * State.Volume
            * State.Duck
            * volume
    }
    local tween = TweenService:Create(sound, TweenInfo.new(duration or FADE_TIME, Enum.EasingStyle.Linear), goal)
    tween:Play()
    -- print(sound, volume, duration)

    if volume > 0 then
        sound:SetAttribute("Playing", true)
        fadeMaid[sound] = nil
    else
        sound:SetAttribute("Playing", nil)
        fadeMaid[sound] = tween.Completed:Connect(function()
            sound:Pause()
        end)
    end
    return tween
end

local function getMusicPool(poolName: string): { string }
    if poolName == "Lobby" then
        -- If player has lobby music equipped, override to theirs
        local lobbyMusic = Nodes.GET_SETTING_VALUE:InvokeSelf("LobbyMusic") or {}
        if next(lobbyMusic) then
            return table.clone(lobbyMusic)
        end

        local isEventThemeEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("EventThemeEnabled")
        local isNightTime = Nodes.GET_SETTING_VALUE:InvokeSelf("NightTimeEnabled")
        if isEventThemeEnabled and EVENT_THEME then
            -- Event Theme setting
            poolName = EVENT_THEME
        elseif isNightTime then
            -- Day/night setting
            poolName = "LobbyNight"
        end
    elseif poolName == "ExpeditionLobby" then
        -- Day/night setting
        local isNightTime = Nodes.GET_SETTING_VALUE:InvokeSelf("NightTimeEnabled")
        if isNightTime then
            poolName = "ExpeditionLobbyNight"
        end
    end
    return table.clone(MusicInfo.Pools[poolName] or {})
end

local function pickSound(poolName: string, specificSongName: string?): Sound?
    if specificSongName then
        return SoundService:FindFirstChild(specificSongName, true)
    end

    local pool = getMusicPool(poolName)
    if not next(pool) then
        return
    end

    if State.Music and #pool > 1 and table.find(pool, State.Music.Name) then
        table.remove(pool, table.find(pool, State.Music.Name))
    end

    local songName = pool[math.random(1, #pool)]
    local sound = SoundService:FindFirstChild(songName, true)
    if sound then
        sound.Looped = false
    end
    return sound
end

local function waitForSound(sound: Sound)
    if not sound.IsLoaded then
        local playMusic = os.clock()
        repeat
            task.wait()
        until sound.Loaded == true or os.clock() - playMusic > 3
    end
end

local function matchTimePosition(sound: Sound, matchTo: Sound)
    sound:Pause()
    sound.TimePosition = matchTo.TimePosition
    sound:Resume()
end

local function playMusic(poolName: string?, specificSongName: string?, noRepeat: boolean?): Sound?
    local newSound = pickSound(poolName, specificSongName)
    local oldSound = State.Music

    -- print(poolName, specificSongName, noRepeat)
    if newSound ~= oldSound then
        if oldSound and oldSound.IsPlaying then
            fadeSound(oldSound, 0, FADE_TIME)
        end
        State.Maid:DoCleaning()
    end

    if not newSound then
        State.Music = nil
        return
    end

    State.Maid:GiveTask(task.spawn(function()
        State.Music = newSound
        State.Pool, State.LastPool = poolName, poolName or State.LastPool
        waitForSound(newSound)

        if State.Music ~= newSound then
            return
        end

        if newSound.IsPaused then
            newSound:Resume()
        elseif not newSound.IsPlaying then
            newSound:Play()
        end

        if oldSound ~= newSound then
            if oldSound and MusicInfo:IsVariant(newSound.Name, oldSound.Name) then
                matchTimePosition(newSound, oldSound)
            end
            fadeSound(newSound, 1, FADE_TIME)
        end

        State.Maid:GiveTask(newSound.Ended:Once(function()
            if State.Music ~= newSound then
                return
            end
            newSound:SetAttribute("Playing", nil)

            if noRepeat then
                playMusic(poolName)
            else
                playMusic(poolName, specificSongName)
            end
        end))
    end))

    return newSound
end

-- Plays the last valid music pool
local function resetMusic()
    if State.ZonePool then
        playMusic(State.ZonePool)
    elseif State.ZoneSong then
        playMusic(nil, State.ZoneSong)
    else
        playMusic(State.LastPool)
    end
end

Nodes.BIND_SETTING:InvokeSelf("MusicVolume", function(newVolume: number)
    State.Volume = newVolume

    if State.Music then
        applyVolume(State.Music)
    end
end)

Nodes.BIND_SETTING:InvokeSelf("LobbyMusic", function(newValue: { string })
    if State.Pool == "Lobby" then
        playMusic("Lobby", newValue[#newValue], true)
    end
end)

local function adjustMusic()
    if State.Pool == "Lobby" then
        playMusic("Lobby")
    elseif State.Pool == "ExpeditionLobby" then
        playMusic("ExpeditionLobby")
    end
end
Nodes.BIND_SETTING:InvokeSelf("NightTimeEnabled", adjustMusic)
Nodes.BIND_SETTING:InvokeSelf("EventThemeEnabled", adjustMusic)

Nodes.SET_MUSIC_POOL:Connect(function(poolName: string)
    State.ZonePool = poolName

    if poolName then
        playMusic(poolName)
    else
        State.ZoneSong = nil
    end
end)

Nodes.GET_MUSIC_POOL:Connect(function()
    return State.Pool
end)

Nodes.SET_MUSIC:Connect(function(stateType: string, musicName: string?)
    if stateType == "Zone" then
        State.ZoneSong = musicName
        State.ZonePool = nil
    end
    return playMusic(nil, musicName)
end)

Nodes.GET_MUSIC_NAME:Connect(function()
    return State.Music and State.Music.Name
end)

Nodes.RESET_MUSIC:Connect(resetMusic)

-- Temporary music duck (0-1 multiplier on top of MusicVolume). Pass nil/1 to restore.
Nodes.SET_MUSIC_DUCK:Connect(function(multiplier: number?, duration: number?)
    State.Duck = if typeof(multiplier) == "number" then math.clamp(multiplier, 0, 1) else 1
    if not State.Music then
        return
    end

    local fadeDuration = if typeof(duration) == "number" then duration else FADE_TIME
    if State.Music.IsPlaying then
        fadeSound(State.Music, 1, fadeDuration)
    else
        applyVolume(State.Music)
    end
end)

Nodes.PRELOAD_MUSIC:Connect(function(poolName: string)
    local names = MusicInfo.Pools[poolName]
    if not names then
        return
    end

    local toPreload = {}

    for _, musicName in names do
        local sound = SoundService:FindFirstChild(musicName, true)
        if sound then
            table.insert(toPreload, sound)
        end
    end

    if #toPreload > 0 then
        ContentProvider:PreloadAsync(toPreload)
    end
end)

playMusic("Lobby")
