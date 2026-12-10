--[[
    Flipbook Module (Updated)
    Changes:
    - tick() replaced with os.clock() for consistency
    - Accepts optional pre-sorted texture list to avoid re-sorting per emission
    - Unified Part/Beam functions via shared _loop/_oneShot helpers
]]

local ContentProvider = game:GetService("ContentProvider")
local RangeMod = require(script.Parent.Range)
local MeshFlipbook = {}

-- - Collects and sorts texture IDs from a flipbook folder.
-- - Call once at data-load time and cache the result.
function MeshFlipbook.GetSortedTextures(flipbookFolder: Folder): { string }
    local decalObjects = {}
    for _, child in pairs(flipbookFolder:GetChildren()) do
        if child.Texture then
            table.insert(decalObjects, child)
        end
    end
    if #decalObjects == 0 then
        return {}
    end

    table.sort(decalObjects, function(a, b)
        return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
    end)

    local textures = {}
    for _, obj in ipairs(decalObjects) do
        table.insert(textures, obj.Texture)
    end

    -- Preload all textures into GPU memory so frame swaps are instant
    if #textures > 0 then
        task.spawn(function()
            ContentProvider:PreloadAsync(textures)
        end)
    end

    return textures
end

-- - Same as above but for beam flipbooks (children are Decals)
function MeshFlipbook.GetSortedBeamTextures(flipbookFolder: Folder): { string }
    local decalObjects = {}
    for _, child in pairs(flipbookFolder:GetChildren()) do
        if child:IsA("Decal") then
            table.insert(decalObjects, child)
        end
    end
    if #decalObjects == 0 then
        return {}
    end

    table.sort(decalObjects, function(a, b)
        return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
    end)

    local textures = {}
    for _, obj in ipairs(decalObjects) do
        table.insert(textures, obj.Texture)
    end

    -- Preload all textures into GPU memory so frame swaps are instant
    if #textures > 0 then
        task.spawn(function()
            ContentProvider:PreloadAsync(textures)
        end)
    end

    return textures
end

local function isLive(clock)
    return clock ~= nil and next(clock) ~= nil
end

local function waitOn(clock, seconds)
    if isLive(clock) then
        clock:Wait(seconds)
    else
        task.wait(seconds)
    end
end

local function clockTime(clock)
    clock:Advance()
    return clock.Time
end

-- Shared loop implementation: cycles through textures for the particle lifetime
local function _loop(particle, decals, target, lifetime, clock)
    if #decals == 0 then
        return
    end

    local framerate = RangeMod.RandomValueFromRange(particle.FlipbookFramerate)
    local frameDelay = 1 / framerate
    local currentFrame = particle.FlipbookStartRandom and math.random(1, #decals) or 1
    local elapsed = 0
    local lastRealTime = os.clock()
    local lastClockTime = if isLive(clock) then clockTime(clock) else nil

    task.spawn(function()
        while elapsed < lifetime do
            target.Texture = decals[currentFrame]
            currentFrame = currentFrame + 1
            if currentFrame > #decals then
                currentFrame = 1
            end
            waitOn(clock, frameDelay)

            local realTime = os.clock()
            if isLive(clock) then
                local now = clockTime(clock)
                elapsed += now - lastClockTime
                lastClockTime = now
            else
                elapsed += realTime - lastRealTime
            end
            lastRealTime = realTime
        end
    end)
end

-- Shared one-shot implementation: plays through textures once over lifetime
local function _oneShot(particle, decals, target, lifetime, clock)
    if #decals == 0 then
        return
    end

    local frameDelay = lifetime / #decals
    local currentFrame = particle.FlipbookStartRandom and math.random(1, #decals) or 1

    task.spawn(function()
        for i = 1, #decals do
            if currentFrame > #decals then
                break
            end
            target.Texture = decals[currentFrame]
            currentFrame = currentFrame + 1
            waitOn(clock, frameDelay)
        end
    end)
end

function MeshFlipbook.Flip(particle, decals: { string }, decal, lifetime, clock)
    if not particle or not particle.FlipbookMode then
        return
    end

    if particle.FlipbookMode == Enum.ParticleFlipbookMode.Loop then
        _loop(particle, decals, decal, lifetime, clock)
    elseif particle.FlipbookMode == Enum.ParticleFlipbookMode.OneShot then
        _oneShot(particle, decals, decal, lifetime, clock)
    end
end

function MeshFlipbook.FlipBeam(flipbookParticle, decals: { string }, beam, lifetime, clock)
    if not flipbookParticle or not decals or not flipbookParticle.FlipbookMode then
        return
    end

    local mode = flipbookParticle.FlipbookMode
    if mode == Enum.ParticleFlipbookMode.Loop then
        _loop(flipbookParticle, decals, beam, lifetime, clock)
    elseif mode == Enum.ParticleFlipbookMode.OneShot then
        _oneShot(flipbookParticle, decals, beam, lifetime, clock)
    end
end

-- Backwards-compatible aliases
MeshFlipbook.Loop = _loop
MeshFlipbook.OneShot = _oneShot
MeshFlipbook.BeamLoop = _loop
MeshFlipbook.BeamOneShot = _oneShot

return MeshFlipbook
