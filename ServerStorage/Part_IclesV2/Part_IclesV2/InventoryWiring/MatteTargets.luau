--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    MatteTargets: where an Inventory insert goes on a selected Matte.
    A Matte's picture and mask each have an Active pill (PictureActive / MaskActive): an insert
    fills every active one, and the picture when neither is.
      MatteTargets.applyTexture(ctx, matte, assetUrl)
          a still image; the frames of what it fills are removed, or they would play over it
      MatteTargets.applyFlipbook(ctx, matte, textures, madeDecals)
          frames into the item's folder of numbered Decals; a Mode of None becomes OneShot.
          Every Decal made is appended to madeDecals, for the caller's preload.
    Both write the LIVE item and leave the undo waypoints to the caller. The runtime stores what was
    written on the item (Particle:SyncMatteField: a game script cannot put a texture on a plane).
]]

local MatteTargets = {}

local PICTURE = { texture = "Texture", folder = "MatteFlipbooks", mode = "FlipbookMode" }
local MASK = { texture = "MaskTexture", folder = "MatteMaskFlipbooks", mode = "MaskFlipbookMode" }

local function targets(ctx, matte)
    local found = {}
    if ctx.TypeRegistry.read(matte, "PictureActive") ~= false then
        table.insert(found, PICTURE)
    end
    if ctx.TypeRegistry.read(matte, "MaskActive") == true then
        table.insert(found, MASK)
    end
    if #found == 0 then
        table.insert(found, PICTURE)
    end
    return found
end

local function sync(ctx, matte)
    if ctx.Part and ctx.Part.SyncMatteField then
        pcall(function()
            ctx.Part:SyncMatteField(matte)
        end)
    end
end

function MatteTargets.applyTexture(ctx, matte, assetUrl)
    for _, target in ipairs(targets(ctx, matte)) do
        pcall(function()
            ctx.TypeRegistry.write(matte, target.texture, assetUrl)
        end)
        local frames = matte:FindFirstChild(target.folder)
        if frames then
            -- Taken out, not destroyed: Studio's undo gives back only what was not
            -- destroyed.
            for _, frame in ipairs(frames:GetChildren()) do
                frame.Parent = nil
            end
        end
    end
    sync(ctx, matte)
end

function MatteTargets.applyFlipbook(ctx, matte, textures, madeDecals)
    for _, target in ipairs(targets(ctx, matte)) do
        local folder = matte:FindFirstChild(target.folder)
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = target.folder
            folder.Parent = matte
        end
        for _, frame in ipairs(folder:GetChildren()) do
            frame.Parent = nil
        end
        for index, textureId in ipairs(textures) do
            local decal = Instance.new("Decal")
            decal.Name = tostring(index)
            decal.Texture = tostring(textureId)
            decal.Parent = folder
            table.insert(madeDecals, decal)
        end
        if ctx.TypeRegistry.read(matte, target.mode) == "None" then
            pcall(function()
                ctx.TypeRegistry.write(matte, target.mode, "OneShot")
            end)
        end
    end
    sync(ctx, matte)
end

return MatteTargets
