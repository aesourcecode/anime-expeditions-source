local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

-- One soundtrack per client, shared by every enemy affected by Concert.
local concertListeners = {}
local concertSound
local concertGroup
local concertFade
local concertFadeConnection
local CONCERT_FADE_SECONDS = 0.35

local function cancelConcertFade()
    if concertFadeConnection then
        concertFadeConnection:Disconnect()
        concertFadeConnection = nil
    end
    if concertFade then
        concertFade:Cancel()
        concertFade:Destroy()
        concertFade = nil
    end
end

local function updateConcertMusic(owner, speed)
    if concertListeners[owner] == speed then
        return
    end
    concertListeners[owner] = speed
    local fastestSpeed
    for _, listenerSpeed in concertListeners do
        fastestSpeed = math.max(fastestSpeed or 0, listenerSpeed)
    end

    if fastestSpeed == nil then
        if not concertSound or concertFade then
            return
        end
        local sound, group = concertSound, concertGroup
        concertFade = TweenService:Create(group, TweenInfo.new(CONCERT_FADE_SECONDS), { Volume = 0 })
        concertFadeConnection = concertFade.Completed:Connect(function()
            cancelConcertFade()
            sound:Stop()
            sound:Destroy()
            group:Destroy()
            concertSound, concertGroup = nil, nil
        end)
        concertFade:Play()
        return
    end

    cancelConcertFade()
    if not concertSound then
        local template = Instance.new("Sound")
        template.Name = "SoulFurnaceConcert"
        -- Existing ThrillerEmote sound and authored volume.
        template.SoundId = "rbxassetid://94959529501810"
        template.Volume = 0.65
        template.Looped = true
        template.PlaybackSpeed = math.clamp(fastestSpeed, 0.05, 20)
        concertSound = Utils:PlayEmoteSound(true, SoundService, template, true)
        template:Destroy()
        if not concertSound then
            return
        end
        -- Fade the group so live SFX-volume changes cannot overwrite the fade.
        concertGroup = Instance.new("SoundGroup")
        concertGroup.Name = "SoulFurnaceConcert"
        concertGroup.Parent = SoundService
        concertSound.SoundGroup = concertGroup
    end
    concertGroup.Volume = 1
    if fastestSpeed <= 0 then
        concertSound:Pause()
    else
        concertSound.PlaybackSpeed = math.clamp(fastestSpeed, 0.05, 20)
        if concertSound.IsPaused then
            concertSound:Resume()
        end
    end
end

-- Separate from FrozenEffect: only a completed Soul Furnace Concert can play music.
return function(enemyModel, replica, options)
    if options and options.IsSummon then
        return
    end
    local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
    local parameters = gameReplica and gameReplica.Data and gameReplica.Data.Parameters
    if not parameters or parameters.Gamemode ~= "SoulFurnace" then
        return
    end
    local maid = Maid.new()
    local destroyed = false

    local function update()
        if destroyed then
            return
        end
        local gameData = gameReplica.Data
        local data = replica.Data
        local currentParameters = gameData and gameData.Parameters
        if
            gameReplica.Destroyed
            or replica.Destroyed
            or not enemyModel.Parent
            or not data
            or (data.Health and data.Health <= 0)
            or not currentParameters
            or currentParameters.Gamemode ~= "SoulFurnace"
        then
            maid:Destroy()
            return
        end
        -- Set only by SoulFurnace.ForgeEffects.applyConcert after forge completion.
        -- Frozen is intentionally never consulted.
        local concert = if gameData.Active == true then data.SoulFurnaceConcert else nil
        updateConcertMusic(maid, if concert then (concert.Speed or 0) else nil)
    end

    maid:GiveTask(function()
        if destroyed then
            return
        end
        destroyed = true
        updateConcertMusic(maid, nil)
    end)
    maid:GiveTask(replica:OnSet({ "SoulFurnaceConcert" }, update))
    maid:GiveTask(replica:OnSet({ "Health" }, update))
    maid:GiveTask(gameReplica:OnSet({ "Active" }, update))
    maid:GiveTask(gameReplica:OnSet({ "Parameters" }, update))
    maid:GiveTask(enemyModel.Destroying:Connect(function()
        maid:Destroy()
    end))
    replica.Maid:Add(maid)
    gameReplica.Maid:Add(maid)
    update()
end
