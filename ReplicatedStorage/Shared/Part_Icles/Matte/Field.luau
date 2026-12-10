--[[
    Matte/Field  -  the picture a Matte's shapes show: planes whose vertex alpha is 0. A
    ViewportFrame draws nothing for such a mesh until a Glass part stands in front of it, which
    then shows it (measured in Studio, 2026-10-12; an ordinary part, however transparent, is
    not shown that way, and the plane itself must be at Transparency 0).

    PLANES are unit squares in their own XY plane, facing +Z, that differ in their texture
    coordinates alone: across itself each repeats the picture `span` times, or shows that
    share of it when span is under 1, always centred on the picture's middle. Matte/View
    picks one by the size the picture is asked at, so a small picture needs no crowd of
    planes and a large one no plane beyond a part's size.

    A game script may not write SurfaceAppearance.ColorMap (it needs the Plugin capability), so
    the texture is STORED: the plugin keeps a SurfaceAppearance in the Matte item's child
    MatteField, a Folder, and a play copies it onto its planes. A Matte without one shows bare
    planes in its Color. A flipbook's frames are stored the same way, as SurfaceAppearances
    named 1..N in MatteField's own child Frames; what the user edits is the item's folder
    MatteFlipbooks of numbered Decals, as a mesh's MeshFlipbooks.

    The MASK is a plane of the same kind that stands in FRONT of the shapes, textured in
    AlphaMode Transparency: where its texture is opaque the plane is drawn, which hides the
    shape behind it and, the plane's own alpha being 0, leaves the layer empty there, so the
    world shows; where its texture is see-through the plane is not drawn and the shape is
    (measured in Studio, 2026-10-12). Its still texture and frames are stored in MatteField's
    child Mask (Still, and 1..N); its frames are the item's folder MatteMaskFlipbooks.
    The texture lies over the plane's own colour (AlphaMode Overlay), which is BACKING: where
    the image is transparent a shape shows that, not the grey a Glass part draws with nothing
    behind it.

      Field.NAME                        the stored child's name
      Field.SPANS                       every plane's span, ascending; a plane is named by its place here
      Field.plane(index) -> MeshPart or nil   the loaded plane (never parented); nil while it loads
      Field.bare(index, name) -> MeshPart or nil   a new plane for a play, with no texture; nil while the plane loads
      Field.still(item) -> SurfaceAppearance or nil   the stored still picture
      Field.BACKING                     the colour of a plane that wears a texture
      Field.frames(item) -> { SurfaceAppearance }   the stored frames, in order
      Field.flipbookTextures(item) -> { string }    the texture ids of MatteFlipbooks, in order
      Field.store(item, texture) -> boolean
          plugin only. Puts `texture` into the item's stored child ("" removes it); false
          when the engine refuses the texture.
      Field.inStep(item, texture) -> boolean   plugin only: the stored child holds `texture`
      Field.storeFrames(item, textures) -> boolean   plugin only: the stored frames become `textures`
      Field.framesInStep(item, textures) -> boolean  plugin only
      Field.maskStill(item), Field.maskFrames(item)          the stored mask
      Field.storeMask / maskInStep / storeMaskFrames / maskFramesInStep   as for the picture

    The store functions mutate the LIVE item (its MatteField child); everything else works
    on copies.
]]

local AssetService = game:GetService("AssetService")

local Field = {}

Field.NAME = "MatteField"
-- The item's folder of numbered Decals: the frames as the user keeps them.
Field.FLIPBOOK = "MatteFlipbooks"
-- The item's folder of numbered Decals for the mask.
Field.MASK_FLIPBOOK = "MatteMaskFlipbooks"
-- MatteField's children that hold the stored frames and the stored mask.
local FRAMES = "Frames"
local MASK = "Mask"
local STILL = "Still"

local PLANES = {
    { span = 1 / 16, mesh = "rbxassetid://109697954021705" },
    { span = 1 / 8, mesh = "rbxassetid://105515425430393" },
    { span = 1 / 4, mesh = "rbxassetid://133204333374156" },
    { span = 1 / 2, mesh = "rbxassetid://110201460857748" },
    { span = 1, mesh = "rbxassetid://95616810785060" },
    { span = 4, mesh = "rbxassetid://72910309858637" },
    { span = 16, mesh = "rbxassetid://74445454192363" },
    { span = 64, mesh = "rbxassetid://92190435164571" }
}
-- A load that failed is tried again after this many seconds.
local RETRY_SECONDS = 5
-- What a textured plane shows where its image is transparent.
local BACKING = Color3.new(0, 0, 0)
Field.BACKING = BACKING

Field.SPANS = {}
for index, entry in ipairs(PLANES) do
    Field.SPANS[index] = entry.span
end

local function quiet(part)
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Massless = true
    part.Material = Enum.Material.SmoothPlastic
    part.Color = Color3.new(1, 1, 1)
end

local function load(entry)
    entry.loading = true
    task.spawn(function()
        local ok, loaded = pcall(function()
            return AssetService:CreateMeshPartAsync(Content.fromUri(entry.mesh))
        end)
        entry.loading = false
        if ok and loaded then
            quiet(loaded)
            entry.plane = loaded
        else
            entry.failedAt = os.clock()
        end
    end)
end

function Field.plane(index)
    local entry = PLANES[index]
    if not entry then
        return nil
    end
    if entry.plane then
        return entry.plane
    end
    if not entry.loading and not (entry.failedAt and os.clock() - entry.failedAt < RETRY_SECONDS) then
        load(entry)
    end
    return nil
end

-- The texture the plugin stored on a Matte item, or nil.
local function storedAppearance(item)
    local stored = item and item:FindFirstChild(Field.NAME)
    return stored and stored:FindFirstChildOfClass("SurfaceAppearance")
end

function Field.still(item)
    return storedAppearance(item)
end

function Field.bare(index, name)
    local template = Field.plane(index)
    if not template then
        return nil
    end
    local field = template:Clone()
    field.Name = name
    field.Archivable = false
    return field
end

-- Children named by a number, in that order.
local function numbered(holder, className)
    local found = {}
    for _, child in ipairs(holder:GetChildren()) do
        if child:IsA(className) and tonumber(child.Name) then
            table.insert(found, child)
        end
    end
    table.sort(found, function(first, second)
        return tonumber(first.Name) < tonumber(second.Name)
    end)
    return found
end

function Field.frames(item)
    local stored = item and item:FindFirstChild(Field.NAME)
    local holder = stored and stored:FindFirstChild(FRAMES)
    if not holder then
        return {}
    end
    return numbered(holder, "SurfaceAppearance")
end

-- The stored mask's holder, or nil.
local function maskHolder(item)
    local stored = item and item:FindFirstChild(Field.NAME)
    return stored and stored:FindFirstChild(MASK)
end

function Field.maskStill(item)
    local holder = maskHolder(item)
    return holder and holder:FindFirstChild(STILL)
end

function Field.maskFrames(item)
    local holder = maskHolder(item)
    if not holder then
        return {}
    end
    return numbered(holder, "SurfaceAppearance")
end

-- The texture ids of one of the item's folders of numbered Decals (MatteFlipbooks unless
-- named).
function Field.flipbookTextures(item, folderName)
    local folder = item:FindFirstChild(folderName or Field.FLIPBOOK)
    local textures = {}
    if folder then
        for _, decal in ipairs(numbered(folder, "Decal")) do
            local texture = decal.Texture
            -- A bare id is a content id a Decal accepts and a SurfaceAppearance may not.
            if string.match(texture, "^%d+$") then
                texture = "rbxassetid://" .. texture
            end
            if texture ~= "" then
                table.insert(textures, texture)
            end
        end
    end
    return textures
end

local function sameTextures(frames, textures)
    if #frames ~= #textures then
        return false
    end
    for index, frame in ipairs(frames) do
        if frame.ColorMap ~= textures[index] then
            return false
        end
    end
    return true
end

function Field.framesInStep(item, textures)
    return sameTextures(Field.frames(item), textures)
end

function Field.maskFramesInStep(item, textures)
    return sameTextures(Field.maskFrames(item), textures)
end

function Field.maskInStep(item, texture)
    local still = Field.maskStill(item)
    if texture == "" then
        return still == nil
    end
    return still ~= nil and still.ColorMap == texture
end

function Field.inStep(item, texture)
    local stored = item:FindFirstChild(Field.NAME)
    if stored and not stored:IsA("Folder") then
        return false
    end
    local appearance = stored and stored:FindFirstChildOfClass("SurfaceAppearance")
    if texture == "" then
        return appearance == nil
    end
    return appearance ~= nil and appearance.ColorMap == texture
end

-- The item's stored child as a Folder, made when `wanted`. A holder of another class is
-- replaced: under a MeshPart a SurfaceAppearance would dress it.
local function holderOf(item, wanted)
    local stored = item:FindFirstChild(Field.NAME)
    if stored and not stored:IsA("Folder") then
        -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
        stored.Parent = nil
        stored = nil
    end
    if not stored and wanted then
        stored = Instance.new("Folder")
        stored.Name = Field.NAME
        stored.Parent = item
    end
    return stored
end

-- A stored child that holds nothing any more is removed.
local function tidy(stored)
    if stored and #stored:GetChildren() == 0 then
        stored.Parent = nil
    end
end

-- A SurfaceAppearance showing `texture`, or nil when the engine refuses it. A mask's cuts
-- by its alpha; a picture's lies over the plane's backing.
local function appearanceOf(texture, existing, masks)
    local appearance = existing or Instance.new("SurfaceAppearance")
    appearance.AlphaMode = masks and Enum.AlphaMode.Transparency or Enum.AlphaMode.Overlay
    local ok = pcall(function()
        appearance.ColorMap = texture
    end)
    if not ok then
        return nil
    end
    return appearance
end

function Field.store(item, texture)
    local stored = holderOf(item, false)
    local existing = stored and stored:FindFirstChildOfClass("SurfaceAppearance")
    if texture == "" then
        if existing then
            existing.Parent = nil
        end
        tidy(stored)
        return true
    end
    local appearance = appearanceOf(texture, existing)
    if not appearance then
        return false
    end
    appearance.Parent = holderOf(item, true)
    return true
end

function Field.storeFrames(item, textures)
    local stored = holderOf(item, false)
    local holder = stored and stored:FindFirstChild(FRAMES)
    if holder then
        holder.Parent = nil
    end
    if #textures == 0 then
        tidy(stored)
        return true
    end
    holder = Instance.new("Folder")
    holder.Name = FRAMES
    for index, texture in ipairs(textures) do
        local appearance = appearanceOf(texture, nil)
        if not appearance then
            holder:Destroy()
            tidy(stored)
            return false
        end
        appearance.Name = tostring(index)
        appearance.Parent = holder
    end
    holder.Parent = holderOf(item, true)
    return true
end

-- The stored mask's holder as a Folder under the item's stored child, made when `wanted`.
local function maskHolderOf(item, wanted)
    local stored = holderOf(item, wanted)
    local holder = stored and stored:FindFirstChild(MASK)
    if not holder and wanted then
        holder = Instance.new("Folder")
        holder.Name = MASK
        holder.Parent = stored
    end
    return holder
end

-- A mask holder that holds nothing any more is removed, and the stored child after it.
local function tidyMask(item)
    local stored = holderOf(item, false)
    local holder = stored and stored:FindFirstChild(MASK)
    tidy(holder)
    tidy(stored)
end

function Field.storeMask(item, texture)
    local existing = Field.maskStill(item)
    if texture == "" then
        if existing then
            existing.Parent = nil
        end
        tidyMask(item)
        return true
    end
    local appearance = appearanceOf(texture, existing, true)
    if not appearance then
        return false
    end
    appearance.Name = STILL
    appearance.Parent = maskHolderOf(item, true)
    return true
end

function Field.storeMaskFrames(item, textures)
    for _, frame in ipairs(Field.maskFrames(item)) do
        frame.Parent = nil
    end
    local made = {}
    for index, texture in ipairs(textures) do
        local appearance = appearanceOf(texture, nil, true)
        if not appearance then
            for _, frame in ipairs(made) do
                frame:Destroy()
            end
            tidyMask(item)
            return false
        end
        appearance.Name = tostring(index)
        table.insert(made, appearance)
    end
    if #made > 0 then
        local holder = maskHolderOf(item, true)
        for _, frame in ipairs(made) do
            frame.Parent = holder
        end
    end
    tidyMask(item)
    return true
end

return Field
