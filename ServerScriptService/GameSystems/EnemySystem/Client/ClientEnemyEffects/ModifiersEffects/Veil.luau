local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local TagInfo = Information.EnemyModifiers.List.Veil
local Maids = {}
local Veil = {}

local function createPart(model: Model, replica: ReplicaClient.Replica)
    local part = Instance.new("Part", model)
    part.Shape = Enum.PartType.Ball
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Material = Enum.Material.ForceField
    part.Anchored = false
    part.Size = Vector3.new(TagInfo.Range * 2, TagInfo.Range * 2, TagInfo.Range * 2)
    part.Color = Color3.new(0.85098, 0.647059, 1)

    local positionOnGround = Utils:GetPositionOnGround(model.PrimaryPart.CFrame.Position)
    local position = positionOnGround
    part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))

    local weld = Instance.new("WeldConstraint", part)
    weld.Part0 = model.PrimaryPart
    weld.Part1 = part

    return part
end

function Veil.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
        replica.Maid:Add(Maids[model])

        local newPart = createPart(model, replica)
        Maids[model]:Add(newPart)

        replica.Maid:Add(function()
            Maids[model] = nil
        end)
    end
end

function Veil.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return Veil
