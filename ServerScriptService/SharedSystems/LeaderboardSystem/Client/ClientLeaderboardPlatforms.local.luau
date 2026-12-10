local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Maid = require("@packages/Maid")
local Utils = require(Shared:WaitForChild("Utils"))

const TAG = "LeaderboardPlatform"

type Entry = {
    key: string,
    value: number
}

local tagMaid = Maid.new()

local animationCount = 0
local animatioNames = {
    "GuitarJamminEmote",
    "GriddyEmote",
    "ScubaEmote",
    "StraightArmsDanceEmote"
}

local function setPlatformPlayer(entry: Entry, instance: BasePart, leaderboard: BasePart, maid: Maid.Class)
    local animationIndex = (animationCount % #animatioNames) + 1
    local userIds = string.split(entry.key, ",")
    local userId = tonumber(userIds[1])
    if not userId then
        return
    end
    animationCount += 1

    maid.CharacterThread = task.spawn(function()
        local humanoidDescription = Players:GetHumanoidDescriptionFromUserIdAsync(userId)
        local character = Players:CreateHumanoidModelFromDescriptionAsync(humanoidDescription, Enum.HumanoidRigType.R6)
        if not character then
            return
        end

        maid.Character = character

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.EvaluateStateMachine = false
        end

        for _, basePart: BasePart in character:QueryDescendants("BasePart") do
            basePart.CanCollide = false
            basePart.CanTouch = false
            basePart.CanQuery = false
        end
        character.PrimaryPart = character.HumanoidRootPart
        character.PrimaryPart.Anchored = true

        local _, boundingSize = character:GetBoundingBox()
        local pivot = instance:GetPivot() -- * CFrame.Angles(0, math.rad(90), 0)
        local cframe = pivot + Vector3.new(0, instance.Size.Y / 2 + 3, 0)
        character:PivotTo(cframe)
        character.Parent = workspace.NPCS

        maid.AnimationThread = task.spawn(function()
            local animationName = animatioNames[animationIndex]
            local emoteAsset = AssetLoader:GetAsset(animationName)
            if not emoteAsset then
                warn("unable to get emote asset", animationName)
                return
            end

            local animationsDirectory = emoteAsset:FindFirstChild("Animations")
            local animation = animationsDirectory and animationsDirectory:FindFirstChildOfClass("Animation")
            if not animation then
                return
            end
            if not character or not character.Parent then
                return
            end

            local newTrack = Utils:PlayAnimation(character, animation, Enum.AnimationPriority.Action4, true)
            maid:Add(newTrack)
        end)
    end)
end

local function setupDefaultLeaderboard(instance: BasePart, leaderboard: BasePart, maid: Maid.Class)
    local leaderboardName = leaderboard:GetAttribute("LeaderboardName")
    local requestSignal = Nodes.LEADERBOARD_GET:Request(leaderboardName)
    requestSignal:Timeout(10)
    requestSignal:Once(function(result: {})
        local entry = result[1]
        if entry then
            setPlatformPlayer(entry, instance, leaderboard, maid)
        end
    end)
    maid:GiveTask(requestSignal)
end

local function setupTag(instance: BasePart)
    local model = instance:FindFirstAncestorOfClass("Model")
    if not model then
        return
    end

    local leaderboard = model:QueryDescendants(".LeaderboardDisplay")[1]
    if not leaderboard then
        return
    end

    local maid = Maid.new()
    tagMaid[instance] = maid

    local leaderboardType = leaderboard:GetAttribute("LeaderboardType")
    if leaderboardType == "Tournament" then
    else
        setupDefaultLeaderboard(instance, leaderboard, maid)
    end
end

local function cleanupTag(instance: BasePart)
    tagMaid[instance] = nil
end

local function cleanupAll()
    tagMaid:DoCleaning()
end

Nodes.CURRENT_ZONE:Connect(function(zoneName: string?)
    tagMaid:DoCleaning()

    if zoneName == "Leaderboards" then
        for _, tagged in CollectionService:GetTagged(TAG) do
            setupTag(tagged)
        end
        tagMaid:GiveTask(CollectionService:GetInstanceAddedSignal(TAG):Connect(setupTag))
        tagMaid:GiveTask(CollectionService:GetInstanceRemovedSignal(TAG):Connect(cleanupTag))
    end
end)
