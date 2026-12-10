local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local StatusEffect = {}
local Maids = {}
local partList = {
    "Right Arm",
    "Left Arm",
    "Right Leg",
    "Left Leg"
}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end

    local randomPart = partList[math.random(1, #partList)]
    local part = model:FindFirstChild(randomPart)
    if not part then
        return
    end

    local cleanupList = Utils:MakeDescendantsTransparent(model, part)
    Maids[model]:Add(function()
        for i, v in cleanupList do
            v.Transparency = 0
        end
        cleanupList = nil
    end)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
