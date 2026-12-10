local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Utils = require(Shared:WaitForChild("Utils"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local EnemyEffects = VisualEffects:WaitForChild("EnemyEffects")

local StatusEffect = {}
local Maids = {}

local function getAsset(assetName: string): Instance?
    local wetPart = EnemyEffects:FindFirstChild(assetName)
    return wetPart
end

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        return
    end
    if not Nodes.GET_SETTING_VALUE:InvokeSelf("DisplayEnemyEffects") then
        return
    end

    local wet = getAsset("Wet")
    if not wet then
        warn("wet VFX asset is missing: Wet")
        return
    end

    local maid = Maid.new()
    Maids[model] = maid
    replica.Maid:Add(maid)

    local primaryPart = model.PrimaryPart
    if not primaryPart then
        return
    end
    local timeManager = TimeManager.new(1)
    maid:Add(timeManager)

    local clone = wet:Clone()
    clone.Parent = model
    clone:PivotTo(primaryPart.CFrame)
    maid:Add(clone)

    local weldRoot = clone
    if weldRoot and weldRoot:IsA("BasePart") then
        local boundingCFrame, boundingSize = model:GetBoundingBox()
        weldRoot.Size = boundingSize
        weldRoot.CFrame = boundingCFrame
        weldRoot.Transparency = 1
        Utils:LockObject(weldRoot)

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = primaryPart
        weld.Part1 = weldRoot
        weld.Parent = weldRoot
        weldRoot.Anchored = false
        maid:Add(weld)
    end
    maid:Add(function()
        weldRoot:Destroy()
    end)

    timeManager:GetParticles():AbsoluteEnable(clone)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
