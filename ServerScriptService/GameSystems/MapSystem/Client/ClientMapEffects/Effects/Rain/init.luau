local Maid = require("@packages/Maid")

local RainModule = require(script.RainModule)

local Effect = {}
Effect.__index = Effect

function Effect.new(params: {}?)
    local params = params or {}
    local self = setmetatable({
        Parameters = params,
        Maid = Maid.new()
    }, Effect)

    if params.Texture then
        RainModule:SetStraightTexture(params.Texture)
    else
        RainModule:SetStraightTexture("rbxassetid://1822883048")
    end
    if params.ImpactTexture then
        RainModule:SetSplashTexture(params.ImpactTexture)
        RainModule:SetTopDownTexture(params.ImpactTexture)
    else
        RainModule:SetSplashTexture("rbxassetid://1822856633")
        RainModule:SetTopDownTexture("rbxassetid://1822856633")
    end
    if params.Sound then
        RainModule:SetSoundId(params.Sound)
    else
        RainModule:SetSoundId("rbxassetid://1516791621")
    end
    RainModule:SetColor(params.Color or Color3.fromRGB(255, 255, 255))
    RainModule:SetSpeedRatio(params.Speed or 0.5)
    RainModule:SetIntensityRatio(params.Intensity or 0.2)
    RainModule:SetTransparency(params.Transparency or 0.7)
    RainModule:SetDirection(params.Direction or Vector3.new(0.3, -1, 0))
    RainModule:Enable()

    return self
end

function Effect:Destroy()
    RainModule:Disable()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
