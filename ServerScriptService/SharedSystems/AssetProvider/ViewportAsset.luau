-- Clone the same asset boundary as full delivery so sibling references stay remapped.
-- Only the normal Model is trimmed; other variants retain their original contents.
return function(source: Instance, assetName: string): (Folder?, number | string)
    local sourceModel = source:FindFirstChild(assetName) or source:FindFirstChild("Model") or source
    if not source:IsA("Folder") or not sourceModel:IsA("Model") or sourceModel ~= source:FindFirstChild("Model") then
        return nil, "Unsupported normal model layout"
    end

    local asset = source:Clone()
    if not asset then
        return nil, "Asset is not Archivable"
    end

    local model = asset:FindFirstChild("Model")
    if not model or not model:IsA("Model") then
        asset:Destroy()
        return nil, "Normal model was not cloned"
    end

    local effects = {}
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Trail") then
            if #descendant:GetChildren() > 0 then
                asset:Destroy()
                return nil, "Effect contains retained descendants"
            end
            effects[descendant] = true
        end
    end

    -- Scripts can depend on effect paths. ObjectValues in sibling variants can also
    -- reference this Model, so inspect the whole cloned asset before removing anything.
    for _, descendant in asset:GetDescendants() do
        if descendant:IsA("LuaSourceContainer") then
            asset:Destroy()
            return nil, "Asset contains scripts"
        end
        if descendant:IsA("ObjectValue") and effects[descendant.Value] then
            asset:Destroy()
            return nil, "Retained value references an effect"
        end
    end

    local removed = 0
    for effect in effects do
        effect:Destroy()
        removed += 1
    end
    return asset, removed
end
