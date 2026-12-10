--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    MeshAppearance: maps the look of a Forge mesh bundle onto a converted Part emitter.
      mesh    Transparency from Part_Transparency_Start / End (+ curve); a Start carrying a Decal
              hides the mesh by default. Color stays Start.Color (Forge never tweens it).
      decals  A Start decal with a same-named End decal fades Transparency and tweens Color3 from
              Start to End; one without a partner keeps its authored look.

    Decal values land as LayerTransparency / LayerColor / LayerBrightness on the RenderTemplate decal.
    Cross-file: Modules/Part/DecalLayers reads those names, and Transform stamps DecalLayers = true so
    the mesh graphs and the layer graphs stay separate.

    API (the Forge originals are only read):
      apply(ctx, sourceModel, startPart, endPart, emitter, warpFn)  writes the emitter clone and its RenderTemplate
      applyFlipbooks(startPart, emitter)  -> total frames, longest unsynced pass in seconds
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)

local MeshAppearance = {}

-- Splits an HDR Color3 (a component above 1) into a displayable colour and a brightness
-- factor.
local function splitHDR(color)
    local peak = math.max(color.R, color.G, color.B)
    if peak > 1 then
        return Color3.new(color.R / peak, color.G / peak, color.B / peak), peak
    end
    return color, 1
end

-- Decal / Texture children in child order (Texture inherits Decal).
local function decalsOf(part)
    local decals = {}
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("Decal") then
            table.insert(decals, child)
        end
    end
    return decals
end

local function writeMesh(ctx, sourceModel, startPart, emitter, warpFn)
    local partDefault = startPart:FindFirstChildOfClass("Decal") and 1 or 0
    local legacyStart = Helpers.attr(sourceModel, "Mesh_StartTransparency", partDefault)
    local legacyEnd = Helpers.attr(sourceModel, "Mesh_EndTransparency", partDefault)
    local transparencyStart = Helpers.attr(sourceModel, "Part_Transparency_Start", legacyStart)
    local transparencyEnd = Helpers.attr(sourceModel, "Part_Transparency_End", legacyEnd)
    local curve = sourceModel:GetAttribute("Part_Transparency_Curve")

    local TR = ctx.TypeRegistry
    TR.write(
        emitter,
        "Transparency",
        CurveSampling.seqLerpCurved(transparencyStart, transparencyEnd, curve, nil, warpFn)
    )
    TR.write(emitter, "Color", ColorSequence.new(Helpers.clampColor(startPart.Color)))
end

local function writeLayer(layer, fromDecal, endPart, legacyStart, legacyEnd, warpFn)
    local toDecal = endPart:FindFirstChild(fromDecal.Name)
    if not (toDecal and toDecal:IsA("Decal")) then
        layer:SetAttribute("LayerTransparency", NumberSequence.new(fromDecal.Transparency))
        return
    end

    local transparencyStart = Helpers.attr(fromDecal, "Transparency_Start", legacyStart)
    local transparencyEnd = Helpers.attr(fromDecal, "Transparency_End", legacyEnd)
    local curve = fromDecal:GetAttribute("Transparency_Curve")
    layer:SetAttribute(
        "LayerTransparency",
        CurveSampling.seqLerpCurved(transparencyStart, transparencyEnd, curve, nil, warpFn)
    )

    local startColor, startBrightness = splitHDR(fromDecal.Color3)
    local endColor, endBrightness = splitHDR(toDecal.Color3)
    layer:SetAttribute("LayerColor", Helpers.colorSeq2(startColor, endColor))
    if startBrightness ~= 1 or endBrightness ~= 1 then
        layer:SetAttribute("LayerBrightness", Helpers.seq2(startBrightness, endBrightness))
    end
end

function MeshAppearance.apply(ctx, sourceModel, startPart, endPart, emitter, warpFn)
    writeMesh(ctx, sourceModel, startPart, emitter, warpFn)

    local renderTemplate = emitter:FindFirstChild("RenderTemplate")
    if not renderTemplate then
        return
    end

    local legacyStart = Helpers.attr(sourceModel, "Decal_StartTransparency", 0)
    local legacyEnd = Helpers.attr(sourceModel, "Decal_EndTransparency", 1)
    -- The RenderTemplate is a clone of Start, so its decals pair with Start's by child
    -- order.
    local sourceDecals = decalsOf(startPart)
    for index, layer in ipairs(decalsOf(renderTemplate)) do
        local fromDecal = sourceDecals[index]
        if fromDecal then
            writeLayer(layer, fromDecal, endPart, legacyStart, legacyEnd, warpFn)
        end
    end
end

-- Each Forge decal flipbook becomes a MeshFlipbooks sub-folder bound to its
-- RenderTemplate decal by LayerFlipbook: OneShot over the life with SyncDuration (or no
-- Flipbook_Change_Duration), else a Loop with one pass per Flipbook_Change_Duration
-- seconds.
function MeshAppearance.applyFlipbooks(startPart, emitter)
    local folder = emitter:FindFirstChild("MeshFlipbooks")
    local renderTemplate = emitter:FindFirstChild("RenderTemplate")
    if not (folder and renderTemplate) then
        return 0, 0
    end
    for _, child in ipairs(folder:GetChildren()) do
        child:Destroy()
    end

    local layers = decalsOf(renderTemplate)
    local totalFrames = 0
    local longestPass = 0
    for index, fromDecal in ipairs(decalsOf(startPart)) do
        local layer = layers[index]
        local frames = fromDecal:GetAttribute("FlipbookEnabled")
            and Helpers.deserializeFlipbook(fromDecal:GetAttribute("FlipbookTextures"))
        if layer and frames and #frames > 0 then
            -- "None" and "" are reserved LayerFlipbook values (no flipbook / the flat
            -- frame set).
            local baseName = fromDecal.Name
            if baseName == "" or baseName == "None" then
                baseName = "Flipbook"
            end
            local set = Instance.new("Folder")
            set.Name = Helpers.uniqueChildName(folder, baseName)
            for frameIndex, assetId in ipairs(frames) do
                local frame = Instance.new("Decal")
                frame.Name = tostring(frameIndex)
                frame.Texture = "rbxassetid://" .. tostring(math.floor(assetId))
                frame.Parent = set
            end
            set.Parent = folder
            layer:SetAttribute("LayerFlipbook", set.Name)

            local passSeconds = fromDecal:GetAttribute("Flipbook_Change_Duration")
            local hasOwnPace = typeof(passSeconds) == "number"
                and passSeconds > 0
                and fromDecal:GetAttribute("SyncDuration") ~= true
            if hasOwnPace then
                layer:SetAttribute("LayerFlipbookMode", "Loop")
                layer:SetAttribute("LayerFlipbookFramerate", NumberRange.new(math.max(1, #frames / passSeconds)))
                longestPass = math.max(longestPass, passSeconds)
            else
                layer:SetAttribute("LayerFlipbookMode", "OneShot")
            end
            totalFrames += #frames
        end
    end
    return totalFrames, longestPass
end

return MeshAppearance
