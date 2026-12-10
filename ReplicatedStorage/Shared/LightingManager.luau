local Lighting = game:GetService("Lighting")

local LightingManager = {}

LightingManager.Effects = {}
LightingManager.DefaultProperties = {
    Ambient = Color3.fromRGB(0, 0, 0),
    Brightness = 2,
    ColorShift_Bottom = Color3.fromRGB(0, 0, 0),
    ColorShift_Top = Color3.fromRGB(0, 0, 0),
    EnvironmentDiffuseScale = 1,
    EnvironmentSpecularScale = 1,
    OutdoorAmbient = Color3.fromRGB(128, 128, 128),
    ShadowSoftness = 0.2,

    ClockTime = 14,
    GeographicLatitude = 41.733,

    ExposureCompensation = 0,

    FogColor = Color3.fromRGB(192, 192, 192),
    FogEnd = 100000,
    FogStart = 0
}

-- -- Init effect local newInstance = Instance.new("DepthOfFieldEffect")
-- newInstance.FarIntensity = 1 newInstance.NearIntensity = 2

-- -- Overwrite all dof effects in lighting LightingManager:AddEffect(newInstance, true)

-- -- when destroyed move all effects that was enabled before back to the lighting
-- newInstance:Destroy()

function LightingManager:UpdateEffectType(effectType: string)
    local effectStack = LightingManager.Effects[effectType]
    if not effectStack then
        return
    end

    for index, effect in effectStack do
        effect.Enabled = index == 1
    end
end

function LightingManager:AddEffect(effect: PostEffect, priority: number?)
    local effectType = effect.ClassName
    local effectStack = LightingManager.Effects[effectType]
    local priority = priority or 1

    if not effectStack then
        effectStack = {}
        LightingManager.Effects[effectType] = effectStack

        for _, otherEffect in Lighting:QueryDescendants(effectType) do
            if otherEffect == effect then
                continue
            end

            otherEffect:SetAttribute("Priority", 1)
            otherEffect:SetAttribute("ID", os.clock())
            table.insert(effectStack, otherEffect)
        end
    end

    effect:SetAttribute("Priority", priority)
    effect:SetAttribute("ID", os.clock())
    table.insert(effectStack, effect)

    table.sort(effectStack, function(a: PostEffect, b: PostEffect)
        local priorityA = a:GetAttribute("Priority") or 1
        local priorityB = b:GetAttribute("Priority") or 1
        if priorityA ~= priorityB then
            return priorityA > priorityB
        end
        local idA = a:GetAttribute("ID") or 0
        local idB = b:GetAttribute("ID") or 0
        if idA ~= idB then
            return idA > idB
        end
    end)

    LightingManager:UpdateEffectType(effectType)

    return function()
        LightingManager:RemoveEffect(effect)
    end
end

function LightingManager:RemoveEffect(effect: PostEffect)
    local effectType = effect.ClassName
    local effectStack = LightingManager.Effects[effectType]
    if not effectStack then
        return
    end

    local index = table.find(effectStack, effect)
    if index then
        table.remove(effectStack, index)
        LightingManager:UpdateEffectType(effectType)
    end
end

function LightingManager:SetProperty(object: any, property: string, value: any): ()
    local success, message = pcall(function()
        object[property] = value
    end)

    if not success then
        warn(message)
    end
end

function LightingManager:GetProperty(object: any, property: string): any?
    local success, result = pcall(function()
        return object[property]
    end)

    if not success then
        warn(result)
        return
    end

    return result
end

for property in LightingManager.DefaultProperties do
    LightingManager.DefaultProperties[property] = LightingManager:GetProperty(game.Lighting, property)
end

return LightingManager
