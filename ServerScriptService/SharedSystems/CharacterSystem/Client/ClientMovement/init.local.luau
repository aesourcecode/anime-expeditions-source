local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer

local Maid = require("@packages/Maid").new()
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local AnimationFolder = script:WaitForChild("Animations")
local Animations = {}

local HandleDash = require(script.HandleDash)
local HandleFootsteps = require(script.HandleFootsteps)
local HandleLean = require(script.HandleLean)
local HandleSprint = require(script.HandleSprint)
local HandleStateChanged = require(script.HandleStateChanged)

--[[

    # Player attribute "SprintAnimation" to change Sprint animation (or default Nil)
    # Player attribute "DoubleJumpAnimation" to change DJ animation (or default Nil)

]]

local function onCharacterAdded(character)
    Maid:DoCleaning()

    local humanoid: Humanoid = character:WaitForChild("Humanoid")
    local animator: Animator = humanoid:FindFirstChildOfClass("Animator") or humanoid
    local rootPart = character:WaitForChild("HumanoidRootPart") or character.PrimaryPart
    humanoid.EvaluateStateMachine = true

    humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

    Animations = {}

    for _, animation in AnimationFolder:GetChildren() do
        Animations[animation.Name] = animator:LoadAnimation(animation)
    end

    local Config = {
        Player = Player,
        Maid = Maid,
        Character = character,
        Animations = Animations,
        AnimationFolder = AnimationFolder
    }

    HandleStateChanged(Config)
    HandleLean(Config)
    HandleSprint(Config)
    HandleDash(Config)
    HandleFootsteps(Config)
end

Player.CharacterAdded:Connect(function(character)
    onCharacterAdded(character)
end)

if Player.Character then
    onCharacterAdded(Player.Character)
end

-- enable canquery (footstep purposes)

const canQueryObjectsOn = { -- all of them needs to be lowercase
    "water"
}

local queryMaid = Maid.new()

local function EnableCanQuery(mapFolder: Folder)
    if not mapFolder or not mapFolder.Parent then
        return
    end

    local function EvaluateCanQuery(v: Instance)
        local objectLowerName = string.lower(v.Name)

        for _, canQueryObjectName in canQueryObjectsOn do
            if string.find(objectLowerName, canQueryObjectName) then
                v.CanQuery = true
            end
        end
    end

    for _, v in mapFolder:QueryDescendants("[CanQuery=false]") do
        local objectLowerName = string.lower(v.Name)
        EvaluateCanQuery(v)
    end

    queryMaid:GiveTask(mapFolder.DescendantAdded:Connect(function(v)
        if v:IsA("BasePart") then
            EvaluateCanQuery(v)
        end
    end))
end

Nodes.MAP_LOAD_SETTINGS:Connect(function(mapName: string, mapFolder: Folder)
    queryMaid:DoCleaning()
    EnableCanQuery(mapFolder)
end)
