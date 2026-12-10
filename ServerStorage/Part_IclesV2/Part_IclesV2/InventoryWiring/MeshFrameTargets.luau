--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- An Inventory insert onto mesh frames: a selected Folder or Model of frames (an
-- emitter's MeshFrames folder, or the Importer's output) takes textures onto its frames,
-- which carry them at play time (Part/MeshFrames). Shared by the flipbook and
-- single-texture inserts.

local LocalMeshFrames = require(script.Parent.Parent.Modules.LocalMeshFrames)

local MeshFrameTargets = {}

local function firstDecal(part)
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            return child
        end
    end
    return nil
end

-- Writes one texture onto a frame (or a RenderTemplate) the way the runtime reads it.
local function writeTexture(part, texture)
    pcall(function()
        if part:IsA("MeshPart") then
            part.TextureID = texture
            return
        end
        local mesh = part:FindFirstChildOfClass("SpecialMesh")
        local decal = firstDecal(part)
        if decal then
            decal.Texture = texture
        elseif mesh then
            mesh.TextureId = texture
        end
    end)
end

-- Frame sets among the selection: every Folder or Model holding frames. A set made of an
-- emitter's own MeshFrames folder also names that emitter so its RenderTemplate can take
-- image 1.
function MeshFrameTargets.selectedSets(selection)
    local sets = {}
    for _, inst in ipairs(selection) do
        if inst:IsA("Folder") or inst:IsA("Model") then
            local frames = LocalMeshFrames.collectFrames({ inst })
            if #frames > 0 then
                local emitter = nil
                if inst.Name == "MeshFrames" and inst.Parent and inst.Parent:GetAttribute("Transformed") then
                    emitter = inst.Parent
                end
                table.insert(sets, { frames = frames, emitter = emitter })
            end
        end
    end
    return sets
end

-- Pool reads _PoolGen: pooled clones are rebuilt after the RenderTemplate's look changes.
local function bumpPoolGen(emitter)
    local rt = emitter:FindFirstChild("RenderTemplate")
    if not rt then
        return
    end
    local current = rt:GetAttribute("_PoolGen") or 0
    pcall(function()
        rt:SetAttribute("_PoolGen", current + 1)
    end)
end

-- Frame k gets texture ((k - 1) mod #textures) + 1, so a shorter flipbook cycles; the
-- emitter's RenderTemplate gets texture 1 so a new clone starts on it. Returns the unused
-- count.
function MeshFrameTargets.applyTextures(set, textures)
    local count = #textures
    if count == 0 then
        return 0
    end
    for index, frame in ipairs(set.frames) do
        writeTexture(frame, tostring(textures[((index - 1) % count) + 1]))
    end
    if set.emitter then
        local rt = set.emitter:FindFirstChild("RenderTemplate")
        if rt then
            writeTexture(rt, tostring(textures[1]))
        end
        bumpPoolGen(set.emitter)
    end
    return math.max(0, count - #set.frames)
end

return MeshFrameTargets
