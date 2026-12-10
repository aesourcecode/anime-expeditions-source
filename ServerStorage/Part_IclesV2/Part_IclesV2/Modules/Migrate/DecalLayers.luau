--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Migrate/DecalLayers  -  moves a Part's old first-decal routing onto decal layers
    (Part/DecalLayers) with the look unchanged: the part's Transparency / Color / Brightness graphs
    become the first decal's Layer* graphs, the part graphs become the RenderTemplate's flat look,
    other decals stay hidden (LayerTransparency 1), and flat MeshFlipbooks frames move into
    sub-folder "1" for the first decal.
    Called by Migrate.fix and by the Decals panel for an old item. No requires.
]]

local CONFIG_NAME = "PartIcleProperties"

local MigrateDecalLayers = {}

local RIG_FLAGS = {
    "IsLightning",
    "IsCameraShake",
    "IsRocks",
    "IsRope",
    "IsDistortion",
    "IsContainer",
    "IsMatte",
    "IsForce",
    "IsReactor"
}

local function isPartEmitter(item)
    if not item:IsA("BasePart") or item:IsA("Terrain") then
        return false
    end
    for _, flag in ipairs(RIG_FLAGS) do
        if item:GetAttribute(flag) == true then
            return false
        end
    end
    return true
end

local function decalsOf(rt)
    local decals = {}
    if not rt then
        return decals
    end
    for _, child in ipairs(rt:GetChildren()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            table.insert(decals, child)
        end
    end
    return decals
end

-- True while the item still routes its graphs to the first decal.
function MigrateDecalLayers.needs(item)
    if not isPartEmitter(item) then
        return false
    end
    local config = item:FindFirstChild(CONFIG_NAME)
    return config ~= nil and config:GetAttribute("DecalLayers") ~= true
end

-- Numbered frames directly under MeshFlipbooks become sub-folder "1", assigned to the
-- first decal.
local function liftFlatFrames(item, firstDecal)
    local folder = item:FindFirstChild("MeshFlipbooks")
    if not folder then
        return
    end
    local frames = {}
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            table.insert(frames, child)
        end
    end
    if #frames == 0 then
        return
    end
    local target = folder:FindFirstChild("1")
    if not target or not target:IsA("Folder") then
        target = Instance.new("Folder")
        target.Name = "1"
        target.Parent = folder
    end
    for _, frame in ipairs(frames) do
        frame.Parent = target
    end
    firstDecal:SetAttribute("LayerFlipbook", "1")
end

function MigrateDecalLayers.migrate(item)
    if not MigrateDecalLayers.needs(item) then
        return false
    end
    local config = item:FindFirstChild(CONFIG_NAME)
    local rt = item:FindFirstChild("RenderTemplate")
    local decals = decalsOf(rt)
    local hasSurface = rt ~= nil and rt:FindFirstChildWhichIsA("SurfaceAppearance") ~= nil
    if not hasSurface and decals[1] then
        local first = decals[1]
        local transparency = config:GetAttribute("Transparency")
        local color = config:GetAttribute("Color")
        local brightness = config:GetAttribute("Brightness")
        if typeof(transparency) == "NumberSequence" then
            first:SetAttribute("LayerTransparency", transparency)
        end
        if typeof(color) == "ColorSequence" then
            first:SetAttribute("LayerColor", color)
        end
        if typeof(brightness) == "NumberSequence" then
            first:SetAttribute("LayerBrightness", brightness)
        end
        for i = 2, #decals do
            decals[i]:SetAttribute("LayerTransparency", NumberSequence.new(1))
        end
        -- The mesh keeps the look the RenderTemplate had while the decal carried the
        -- animation.
        config:SetAttribute("Transparency", NumberSequence.new(rt.Transparency))
        config:SetAttribute("Color", ColorSequence.new(rt.Color))
        config:SetAttribute("Brightness", NumberSequence.new(1))
        liftFlatFrames(item, first)
    elseif not hasSurface then
        -- Plain mesh: Brightness scales the mesh colour in this format, so 1 keeps the
        -- look.
        config:SetAttribute("Brightness", NumberSequence.new(1))
    end
    config:SetAttribute("DecalLayers", true)
    return true
end

return MigrateDecalLayers
