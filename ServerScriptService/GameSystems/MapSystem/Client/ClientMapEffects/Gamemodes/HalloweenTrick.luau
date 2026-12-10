local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local Effect = {}
Effect.__index = Effect

type Class = typeof(setmetatable(
    {} :: {
        Parameters: {}?,
        Destroyed: boolean,
        Maid: Maid.Class
    },
    Effect
))

local function getLightingConfig(): Instance?
    local lightingConfig = AssetLoader:GetAsset("HalloweenLightingConfig", nil, "Misc")
    if lightingConfig then
        return lightingConfig
    end

    -- GetAsset can miss if Misc is still streaming the config in; retry briefly.
    local deadline = os.clock() + 10
    while os.clock() < deadline do
        task.wait(0.5)
        lightingConfig = AssetLoader:GetAsset("HalloweenLightingConfig", nil, "Misc")
        if lightingConfig then
            return lightingConfig
        end
    end

    return nil
end

function Effect.new(params: {}?): Class
    local self = setmetatable({
        Parameters = params or {},
        Destroyed = false,
        Maid = Maid.new()
    }, Effect)

    self.Maid:GiveTask(task.spawn(function()
        self:Initialize()
    end))

    return self
end

function Effect.Initialize(self: Class)
    self.Maid:GiveTask(Nodes.GET_LIGHTING_PRESET:Connect(function()
        local lightingConfig = getLightingConfig()
        if not lightingConfig then
            warn(`HalloweenTrick missing Misc asset HalloweenLightingConfig`)
            return
        end
        return lightingConfig
    end))
end

function Effect.Destroy(self: Class)
    self.Destroyed = true
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
