local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fusion = require("@packages/Fusion")
local LightingManager = require(ReplicatedStorage.Shared.LightingManager)

-- The preview borrows its map's lighting only while visible. Keep the original instances
-- so closing the editor restores the world's exact sky and effects.
return function(scope: Fusion.Scope, preset: Configuration?)
    if not preset then
        return
    end
    local properties = {}
    local effects = {}
    local detached = {}
    local created = {}
    for name, value in preset:GetAttributes() do
        if LightingManager.DefaultProperties[name] ~= nil then
            properties[name] = Lighting[name]
            Lighting[name] = value
        end
    end
    for _, effect in Lighting:GetChildren() do
        if effect:IsA("PostEffect") then
            effects[effect] = effect.Enabled
            effect.Enabled = false
        elseif effect:IsA("Sky") or effect:IsA("Atmosphere") then
            table.insert(detached, effect)
            effect.Parent = nil
        end
    end
    for _, source in preset:GetChildren() do
        if source:IsA("PostEffect") or source:IsA("Sky") or source:IsA("Atmosphere") then
            local clone = source:Clone()
            clone.Name = "AvatarEditor" .. source.Name
            clone.Parent = Lighting
            table.insert(created, clone)
        end
    end
    table.insert(scope, function()
        for _, effect in created do
            effect:Destroy()
        end
        for _, effect in detached do
            -- A map change may retire its old lighting while this menu is open.
            pcall(function()
                effect.Parent = Lighting
            end)
        end
        for effect, enabled in effects do
            effect.Enabled = enabled
        end
        for name, value in properties do
            Lighting[name] = value
        end
    end)
end
