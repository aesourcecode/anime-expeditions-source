local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local ConcertRig = require(Shared.EmoteRuntime.ConcertRig)
local EmoteRuntime = require(Shared:WaitForChild("EmoteRuntime"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

local PlayerScripts = Player:WaitForChild("PlayerScripts")
local ControlModule = require(PlayerScripts.PlayerModule:WaitForChild("ControlModule"))

local isEmoting, isStopping = false, false
local currentFollowerEmote
local joinPrompts = {} :: { [string]: ProximityPrompt }
local emoteMaids = {} :: { [number]: Maid.Class }
local emoteRequests = {} :: { [number]: {} }

local function playFollowerEmote(maid, resourceKey: string, definition, options)
    local models = {}
    for _, descendant in options.Character:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(models, descendant)
        end
    end
    if #models == 0 then
        table.insert(models, options.Character)
    end

    local contexts = {}
    local closed = false
    local function cleanup()
        closed = true
        for _, context in contexts do
            context:Destroy()
        end
        table.clear(contexts)
    end
    -- One follower owns all of its tagged actors, including when it is replaced.
    maid[resourceKey] = cleanup
    local success, message = pcall(function()
        for _, model in models do
            if closed then
                return
            end
            local actorOptions = table.clone(options)
            actorOptions.Character = model
            local context = EmoteRuntime.Play(definition, actorOptions)
            if closed then
                context:Destroy()
                return
            end
            table.insert(contexts, context)
        end
    end)
    if not success then
        cleanup()
        error(message, 0)
    end
end

local function clearAllJoinPrompts()
    for sessionId, prompt in pairs(joinPrompts) do
        if prompt then
            prompt:Destroy()
        end
        joinPrompts[sessionId] = nil
    end
end

-- Stop emoting
local function clearMaidForUser(userId: number)
    emoteRequests[userId] = nil
    if emoteMaids[userId] then
        emoteMaids[userId]:DoCleaning()
    end
end

local function stopEmoteLocal()
    if isStopping then
        return
    end
    isStopping = true

    clearMaidForUser(Player.UserId)
    isEmoting = false
    currentFollowerEmote = nil

    local request = Nodes.EMOTE_STOP:Request()
    request:Timeout(1)
    request:Wait()

    isStopping = false
end
Nodes.REQUEST_STOP_EMOTE:Connect(stopEmoteLocal)

local function onEmoteForceStop(ownerUserId: number)
    clearMaidForUser(ownerUserId)
    if ownerUserId == Player.UserId then
        isEmoting = false
        currentFollowerEmote = nil
    end
end
Nodes.EMOTE_FORCE_STOP:Connect(onEmoteForceStop)

-- Request to play emote, will fire playEmote if success
local function requestEmote(emoteName: string)
    stopEmoteLocal()
    Nodes.EMOTE_PLAY:FireServer(emoteName)
end

local function playEmote(
    ownerUserId: number,
    emoteName: string,
    index: number?,
    participants: {},
    seed: number?,
    startTime: number?,
    extraData: {}?
)
    local owner = Players:GetPlayerByUserId(ownerUserId)
    if not owner then
        return
    end

    local request = {}
    emoteRequests[ownerUserId] = request
    local emoteModule = AssetLoader:GetAsset(emoteName)
    if not emoteModule or emoteRequests[ownerUserId] ~= request then
        return
    end
    if Players:GetPlayerByUserId(ownerUserId) ~= owner then
        return
    end

    local character = owner.Character
    local humanoid: Humanoid = character and character:FindFirstChild("Humanoid")
    local isLocal = (owner == Player)
    local participants = participants or {}

    local maid = emoteMaids[ownerUserId]
    if not maid then
        emoteMaids[ownerUserId] = Maid.new()
        maid = emoteMaids[ownerUserId]
    end

    local emote = EmoteRuntime.GetDefinition(emoteName, emoteModule)
    if not emote then
        return
    end
    if emoteRequests[ownerUserId] ~= request then
        return
    end
    local emoteData = emote.Information

    if emoteData.GhostCompanions then
        -- Respawn/streaming can deliver the play event before all R6 parts arrive.
        local deadline = os.clock() + 5
        while true do
            if emoteRequests[ownerUserId] ~= request then
                return
            end
            character = owner.Character
            humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if
                character
                and character:IsDescendantOf(workspace)
                and humanoid
                and humanoid.Health > 0
                and ConcertRig.IsReady(character)
            then
                break
            end
            if os.clock() >= deadline then
                return
            end
            task.wait()
        end
    end

    if not humanoid then
        return
    end

    maid:DoCleaning()
    local function playForCharacter(model: Model, resourceKey: string?)
        local options = {
            Character = model,
            Assets = emoteModule,
            Role = index,
            IsLocal = isLocal,
            UserId = ownerUserId,
            Participants = participants,
            Seed = seed,
            ExtraData = extraData
        }
        if resourceKey then
            playFollowerEmote(maid, resourceKey, emote, options)
            return
        end
        local context = EmoteRuntime.Play(emote, options)
        local function cleanup()
            context:Destroy()
        end
        maid:GiveTask(cleanup)
    end
    playForCharacter(character)

    if isLocal and not emoteData.IgnoreFollowers and not next(participants) then
        currentFollowerEmote = {
            Definition = emote,
            Assets = emoteModule,
            ExtraData = extraData,
            Index = index,
            Participants = participants,
            Seed = seed
        }

        local followers = Nodes.GET_PLAYER_FOLLOWERS:InvokeSelf(Player) or {}
        for followerId, followerData in followers do
            if not followerData.model then
                continue
            end
            playForCharacter(followerData.model, `FollowerEmote_{followerId}`)
        end
    else
        currentFollowerEmote = nil
    end

    if not isLocal then
        return
    end

    if Nodes.IS_RIDING_MOUNT:InvokeSelf() then
        Nodes.MOUNT_REQUEST_DISMOUNT:FireServer()
    end

    local isRealEmote = participants and #participants > 0
    if isRealEmote then
        clearAllJoinPrompts()
        isEmoting = true
    end

    if emoteData.MovementCancel or emoteName == "GriddyEmote" then
        maid:GiveTask(RunService.RenderStepped:Connect(function()
            local moveVector: Vector3 = ControlModule:GetMoveVector()
            if emoteData.MovementCancel and moveVector and moveVector.Magnitude > 0 then
                stopEmoteLocal()
            end

            if humanoid.Jump == true or (emoteData.MovementCancel and character:GetAttribute("Dashing")) then
                stopEmoteLocal()
            end
        end))
    end
end
Nodes.PLAY_EMOTE:Connect(playEmote)

-- Follower Emotes

local function reapplyFollowerEmote(unitId: string)
    if not unitId or not currentFollowerEmote then
        return
    end

    local maid = emoteMaids[Player.UserId]
    if not maid then
        return
    end

    local followers = Nodes.GET_PLAYER_FOLLOWERS:InvokeSelf(Player) or {}
    local followerData = followers[unitId]

    if not followerData or not followerData.model then
        return
    end

    playFollowerEmote(maid, `FollowerEmote_{unitId}`, currentFollowerEmote.Definition, {
        Character = followerData.model,
        Assets = currentFollowerEmote.Assets,
        Role = currentFollowerEmote.Index,
        IsLocal = true,
        UserId = Player.UserId,
        Participants = currentFollowerEmote.Participants,
        Seed = currentFollowerEmote.Seed,
        ExtraData = currentFollowerEmote.ExtraData
    })
end

local function handleReapplyFollowerEmote(player: Player, unitId: string)
    if player ~= Player then
        return
    end
    task.defer(reapplyFollowerEmote, unitId)
end
Nodes.UNIT_ADD_TO_PLAYER:Connect(handleReapplyFollowerEmote)
Nodes.UNIT_UPDATE_FOR_PLAYER:Connect(handleReapplyFollowerEmote)

-- Prompts to join duel+ emotes
Nodes.EMOTE_OFFER:Connect(function(ownerUserId: number, sessionId: string, emoteName: string)
    if ownerUserId == Player.UserId then
        return
    end

    if joinPrompts[sessionId] then
        return
    end

    local owner = Players:GetPlayerByUserId(ownerUserId)
    if not owner then
        return
    end

    local character = owner.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "JoinEmotePrompt"
    prompt.ObjectText = owner.Name
    prompt.ActionText = "Join Emote"
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Style = Enum.ProximityPromptStyle.Custom
    prompt.HoldDuration = 0
    prompt.Parent = root

    joinPrompts[sessionId] = prompt

    prompt.Triggered:Connect(function(triggeringPlayer)
        if isStopping then
            return
        end
        if isEmoting then
            stopEmoteLocal()
        end

        Nodes.EMOTE_JOIN:FireServer(ownerUserId)

        if joinPrompts[sessionId] == prompt then
            joinPrompts[sessionId] = nil
        end
        prompt:Destroy()
    end)
end)

Nodes.EMOTE_REVOKE:Connect(function(sessionId: string)
    local prompt = joinPrompts[sessionId]
    if not prompt then
        return
    end

    joinPrompts[sessionId] = nil
    prompt:Destroy()
end)

Players.PlayerRemoving:Connect(function(player: Player)
    emoteRequests[player.UserId] = nil
    local maid = emoteMaids[player.UserId]
    if maid then
        maid:Destroy()
        emoteMaids[player.UserId] = nil
    end
end)

Nodes.BIND_SETTING:InvokeSelf("OtherEmoteSFXEnabled", function(isEnabled: boolean)
    if not isEnabled then
        Utils:StopAllEmoteSounds()
    end
end)

require(script.Parent.ConcertGhosts)()
