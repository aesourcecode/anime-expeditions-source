local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Utils = require(ReplicatedStorage.Shared.Utils)

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local OtherVFX = VisualEffects:WaitForChild("OtherVFX")

local BUTTERFLY_TAG = "ButterflyFoliage"

local Effect = {}
Effect.__index = Effect

function Effect.new(params: {}?)
    local params = params or {}
    local self = setmetatable({
        Parameters = params,
        Maid = Maid.new()
    }, Effect)

    self.Foliage = {}
    self.LastEffect = 0
    self.EffectCooldown = 3
    self.EffectChance = 33

    self.Maid.CollectionAdded = CollectionService:GetInstanceAddedSignal(BUTTERFLY_TAG):Connect(function(part: BasePart)
        self:OnAdded(part)
    end)
    self.Maid.CollectionRemoved = CollectionService:GetInstanceRemovedSignal(BUTTERFLY_TAG):Connect(function(
        part: BasePart
    )
        self:OnRemoved(part)
    end)
    for _, part: BasePart in CollectionService:GetTagged(BUTTERFLY_TAG) do
        self:OnAdded(part)
    end

    return self
end

function Effect:AttemptButterfly(part: BasePart)
    if os.clock() - self.LastEffect < self.EffectCooldown then
        return
    end
    self.LastEffect = os.clock()

    -- Keep after cooldown so its more randomized even on cooldown
    if math.random(0, 100) < self.EffectChance then
        local butterfly = OtherVFX.ButterflyFoliage:Clone()
        butterfly.CFrame = CFrame.new(part.Position)
        butterfly.Size = part.Size
        butterfly.Parent = workspace.Filter
        Utils:Emit(butterfly)
        game.Debris:AddItem(butterfly, 6)

        Utils.Effects:PlaySoundEffectInPosition({ "Butterfly_1", "Butterfly_2" }, part.Position)
    end
end

function Effect:OnAdded(part: BasePart)
    if self.Foliage[part] then
        return
    end
    self.Foliage[part] = part.Touched:Connect(function(hit: BasePart)
        if not Players:GetPlayerFromCharacter(hit.Parent) then
            return
        end
        self:AttemptButterfly(part)
    end)
end

function Effect:OnRemoved(part: BasePart)
    if self.Foliage[part] then
        self.Foliage[part]:Disconnect()
        self.Foliage[part] = nil
    end
end

function Effect:Destroy()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
