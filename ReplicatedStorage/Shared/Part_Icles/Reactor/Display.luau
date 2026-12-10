--[[
    Display  -  what a Reactor's play looks like in the world: a stand-in for every piece that is
    out of place, and the original hidden while its stand-in exists. The four functions Reactor/Play
    calls (wake, move, drop, restore).

    A piece that is a block cut from a part (Reactor/Pieces, Break = "Blocks") gets a stand-in the
    size of the block, and the first block of a part to wake brings stand-ins for all its
    siblings with it: the part is hidden as a whole, so the blocks left standing must be shown.
    A piece that is a shard (Break = "Shards") gets a copy of its template (Reactor/Shards) in
    the part's look of that moment: its Color (unless the shard's colours are in its geometry,
    piece.baked), material, transparency and, for a mesh part, its SurfaceAppearance. A shard's
    template does not sit at the centre of the shard's box, which is what a piece's frame is: a
    shard's stand-in is placed at frame * standOffset, and so is that of a whole part whose
    shape lies off its CFrame (Reactor/Pieces).
    A piece of a stacked ground (Reactor/Layers) that passes through more than one layer has a
    stand-in for each fragment (piece.layered), every one in its own layer's look and placed
    at frame * its own standOffset: they are made, moved and removed together.
    The base under cracked ground (piece.fixed) is drawn darker than the part, as broken ground
    is under its surface; a part that stands with a blade's slot in it (fixed, with a slash) is
    not. A part cut as cracked ground stays solid while it is hidden, on a
    server too: its base never moves, and what is thrown from it lands on it.

    Only stand-ins ever move. They are copies that are not saved (Archivable off, under the
    runtime's folder, marked _PartIcleEmit so the start-up and shut-down sweeps remove strays).
    An original is LIVE user content and is written in one way only: hidden through
    LocalTransparencyModifier, which Roblox neither saves nor replicates, so a crash or a save
    in the middle of a play leaves the place as it was. A server has no such property to use:
    there the original's Transparency, CanCollide and CanQuery, and the Transparency of the
    Decals and Textures on it (a Decal draws on a part that is fully transparent), are set and
    put back from their own values, which this module keeps for as long as the part is hidden.
    Whatever is copied from a hidden part takes those values, not the hide
    (Display.ownTransparency, Display.unhidden): later cuts, a ground's later wounds and a
    ground that grows back all make stand-ins while their part is hidden.

    A piece marked own (Reactor/Owned) is no original: its part is a COPY the runtime made, the
    emitted copy of a part-icle that a Force has reached. Such a part is its own stand-in. It
    is moved itself (at frame * standOffset when its shape lies off its CFrame), so what is
    linked to it goes along, and it is neither copied nor hidden and shown; a drop hides it
    and switches off what draws on it (Display.quiet), and whoever owns it destroys it.

    Display.hide(part, onServer, staysSolid) -> kept, Display.show(part, onServer, kept): that
    one write and its undo, for whoever hides an original itself. A ground with open cracks is
    hidden once by Reactor/GroundDisplay, however many cracks are open, so the displays of its
    cracks are made with keepOriginals and leave it alone.
    Display.serverOnly() -> whether originals are hidden the server's way here
    Display.ownTransparency(instance) -> the Transparency of a part, or of a Decal on one, when
        no server's hide has it at 1
    Display.unhidden(copy, original)   gives a copy of a Decal the look its original has when
        it is not hidden, on a client and on a server
    display.clear() removes every stand-in and shows what this display hid.
]]

local RunService = game:GetService("RunService")

local EngineAttr = require(script.Parent.Parent.EngineAttr)
local Index = require(script.Parent.Index)

local CONFIG_NAME = "PartIcleProperties"
-- How bright the base under cracked ground is, against the part's own colour.
local BASE_SHADE = 0.6
-- A fragment whose top lies this near its piece's top is at the piece's surface.
local FACE_SLACK = 0.05

local Display = {}

-- What a server's hide has written over, by instance: a hidden part's own Transparency,
-- CanCollide and CanQuery with the Decals hidden with it, and each such Decal's own
-- Transparency. Kept here and not by one display: a ground is hidden by
-- Reactor/GroundDisplay while the displays of its wounds make its pieces.
local serverKept = setmetatable({}, { __mode = "k" })

-- A server and nothing else: a live server, Studio's Run mode, the server side of a play
-- test. Studio's edit mode counts as a client (VisualHost has the same rule for its
-- root).
function Display.serverOnly()
    return RunService:IsServer() and not RunService:IsClient()
end

function Display.ownTransparency(instance)
    local kept = serverKept[instance]
    if kept then
        return kept.Transparency
    end
    return instance.Transparency
end

function Display.unhidden(copy, original)
    EngineAttr.writeProp(copy, "LocalTransparencyModifier", 0)
    copy.Transparency = Display.ownTransparency(original)
end

-- Whether a stand-in takes a child of its original along: what draws on the part does.
-- Parts and anything that holds parts do not (they are pieces of their own, as
-- Modules/Scatter's field under a one-part Reactor), nor joints, values, code or the
-- plugin's own children.
function Display.travels(child)
    if child:IsA("BasePart") or child:FindFirstChildWhichIsA("BasePart", true) then
        return false
    end
    if
        child:IsA("JointInstance")
        or child:IsA("Constraint")
        or child:IsA("WeldConstraint")
        or child:IsA("NoCollisionConstraint")
    then
        return false
    end
    if child:IsA("LuaSourceContainer") or child:IsA("ValueBase") then
        return false
    end
    if child.Name == CONFIG_NAME or child:GetAttribute("Transformed") then
        return false
    end
    return true
end

-- Whether a piece is of a part that goes on standing while it is hidden: cracked ground
-- (its crust has a strike, its base is fixed) or a part a blade left a slot in
-- (Reactor/Pieces).
function Display.cracked(piece)
    return piece.strike ~= nil or piece.fixed == true or piece.partStands == true
end

-- A piece of a ground's patch (Reactor/Wounds) carries the ground's own Textures, so a
-- patch at rest cannot be told from the ground around it. Measured in Studio (2026-10-14,
-- checker texture, every piece within 0.05 stud): the engine lays a Texture on a Part
-- from its +X and +Z edges, and on a MeshPart, which is what FragmentAsync cuts, from the
-- middle of its box, which is the piece's box. A union's mapping (a blade's halves) is
-- not settled and keeps the edges. Only the top face is measured: a ground cracked on
-- another face carries none. fragment: one of a stacked ground's piece (piece.layered),
-- with its own part and box.
local function carryTextures(copy, piece, fragment)
    local cut = piece.cut
    -- Only a piece that comes up to the struck face shows any of it
    -- (Reactor/Pieces.reachesFace). The base under cracked ground lies under the surface;
    -- a patch a blade carved is the surface.
    local hiddenBase = piece.fixed and not piece.slash
    if not cut or hiddenBase or not piece.atFace or cut.face.axis ~= "Y" or cut.face.side ~= 1 then
        return
    end
    local part = piece.part
    local middle = piece.rest.Position
    local halfExt = piece.halfExt
    local plain = piece.plain
    if fragment then
        part = fragment.part
        middle = (piece.rest * fragment.offset).Position
        halfExt = fragment.halfExt
        plain = fragment.plain
        -- Of a piece's fragments only the one that comes up to the struck face is its
        -- surface.
        if fragment.offset.Position.Y + halfExt.Y < piece.halfExt.Y - FACE_SLACK then
            return
        end
    end
    -- A layer turned otherwise than its ground has its own Top elsewhere.
    if plain then
        return
    end
    local centre = part.CFrame:PointToObjectSpace(middle)
    local start = halfExt
    if copy:IsA("MeshPart") then
        start = Vector3.zero
    end
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("Texture") and child.Face == Enum.NormalId.Top then
            local texture = child:Clone()
            texture.OffsetStudsU = child.OffsetStudsU + part.Size.X / 2 - (centre.X + start.X)
            texture.OffsetStudsV = child.OffsetStudsV + part.Size.Z / 2 - (centre.Z + start.Z)
            -- The ground's own Texture is hidden while a wound is open: the copy is not.
            Display.unhidden(texture, child)
            texture.Parent = copy
        end
    end
end

-- A shard's stand-in: a copy of its template, looking as the part does now. fragment: one
-- of a stacked ground's piece, whose template and part are its own.
local function makeShard(piece, fragment)
    local part = piece.part
    local template = piece.shard
    if fragment then
        part = fragment.part
        template = fragment.shard
    end
    local copy = template:Clone()
    -- A baked shard has its colours in its geometry (Reactor/Shards, Reactor/Carve) and
    -- keeps the Color it came with. What a blade left of any other part is a union, which
    -- shows the part's colour only when told to.
    local own = copy.Color
    if not piece.baked then
        if copy:IsA("PartOperation") then
            copy.UsePartColor = true
        end
        own = part.Color
    end
    if piece.fixed and not piece.slash then
        own = Color3.new(own.R * BASE_SHADE, own.G * BASE_SHADE, own.B * BASE_SHADE)
    end
    copy.Color = own
    -- A mesh part's SurfaceAppearance is its look, and the engine leaves it off what it
    -- cuts (a TextureID it keeps); the outer faces of a fragment keep the mesh's own
    -- mapping. One under any other part draws nothing there, and would on a fragment of
    -- it.
    local appearance = part:IsA("MeshPart")
        and copy:IsA("MeshPart")
        and part:FindFirstChildWhichIsA("SurfaceAppearance")
    -- A skin's fragment (Reactor/Layers) is cut out of a box, so it has none of the
    -- mesh's mapping.
    local skinned = piece.skin
    if fragment then
        skinned = fragment.skin
    end
    if appearance and not skinned then
        appearance:Clone().Parent = copy
    end
    copy.Material = part.Material
    copy.MaterialVariant = part.MaterialVariant
    copy.Transparency = Display.ownTransparency(part)
    copy.Reflectance = part.Reflectance
    copy.Archivable = false
    copy.Anchored = true
    copy.CanCollide = false
    copy.CanQuery = false
    copy.CanTouch = false
    copy.Locked = true
    copy:SetAttribute("_PartIcleEmit", true)
    carryTextures(copy, piece, fragment)
    return copy
end

local function makeStandIn(piece)
    if piece.shard then
        return makeShard(piece)
    end
    local part = piece.part
    local copy = Instance.fromExisting(part)
    -- A copy of a part a server has hidden has taken the hide with it.
    copy.Transparency = Display.ownTransparency(part)
    copy.Archivable = false
    copy.Anchored = true
    copy.CanCollide = false
    copy.CanQuery = false
    copy.CanTouch = false
    copy.Locked = true
    -- A Reactor that is one part would hand its own marks to its stand-in.
    Index.unmark(copy)
    copy:SetAttribute("_PartIcleEmit", true)
    if piece.blockSize then
        -- A block carries nothing over: what sat on the whole part's faces has no place
        -- on a cut of it.
        copy.Size = piece.blockSize
        return copy
    end
    for _, child in ipairs(part:GetChildren()) do
        if Display.travels(child) then
            local childCopy = child:Clone()
            if childCopy then
                if childCopy:IsA("Decal") then
                    Display.unhidden(childCopy, child)
                end
                childCopy.Parent = copy
            end
        end
    end
    return copy
end

-- Hides or shows a LIVE original and the Decals and Textures directly on it.
local function setLocalHidden(part, hidden)
    local modifier = 0
    if hidden then
        modifier = 1
    end
    EngineAttr.writeProp(part, "LocalTransparencyModifier", modifier)
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("Decal") then
            EngineAttr.writeProp(child, "LocalTransparencyModifier", modifier)
        end
    end
end

-- Hides a LIVE original and returns what Display.show needs to put it back. staysSolid:
-- cracked ground, which goes on carrying what stands and lands on it. On a server the
-- part's own values are read once: a part that is hidden already keeps the ones it was
-- first hidden with.
function Display.hide(part, onServer, staysSolid)
    if not onServer then
        setLocalHidden(part, true)
        return true
    end
    local kept = serverKept[part]
    if not kept then
        kept = { Transparency = part.Transparency, CanCollide = part.CanCollide, CanQuery = part.CanQuery, decals = {} }
        serverKept[part] = kept
        EngineAttr.writeProp(part, "Transparency", 1)
        for _, child in ipairs(part:GetChildren()) do
            if child:IsA("Decal") then
                table.insert(kept.decals, child)
                serverKept[child] = { Transparency = child.Transparency }
                EngineAttr.writeProp(child, "Transparency", 1)
            end
        end
    end
    if staysSolid then
        return kept
    end
    EngineAttr.writeProp(part, "CanCollide", false)
    EngineAttr.writeProp(part, "CanQuery", false)
    return kept
end

-- Shows a LIVE original that Display.hide hid; `kept` is what hide returned. A server's
-- hide is undone on a part that has left the world as well: it may be put back into it.
function Display.show(part, onServer, kept)
    if not onServer then
        if part.Parent then
            setLocalHidden(part, false)
        end
        return
    end
    serverKept[part] = nil
    for _, decal in ipairs(kept.decals) do
        local own = serverKept[decal]
        serverKept[decal] = nil
        if own then
            EngineAttr.writeProp(decal, "Transparency", own.Transparency)
        end
    end
    EngineAttr.writeProp(part, "Transparency", kept.Transparency)
    EngineAttr.writeProp(part, "CanCollide", kept.CanCollide)
    EngineAttr.writeProp(part, "CanQuery", kept.CanQuery)
end

-- Switches off what draws on a COPY the runtime made, and under it: the copy is hidden or
-- has stopped moving while its play goes on. Never called on a user's part.
function Display.quiet(copy)
    for _, descendant in ipairs(copy:GetDescendants()) do
        if
            descendant:IsA("ParticleEmitter")
            or descendant:IsA("Trail")
            or descendant:IsA("Beam")
            or descendant:IsA("Light")
            or descendant:IsA("Highlight")
        then
            descendant.Enabled = false
        end
    end
end

-- Shows a LIVE part that is found hidden with no play to answer for it (Reactor/init:
-- ShowStrandedReactors). Only the local hide can be undone this way: a server's hide
-- keeps the values to put back in its display, and they went with it.
function Display.unhide(part)
    setLocalHidden(part, false)
end

-- pieces: Reactor/Pieces records. folder: where stand-ins live. onServer: true where
-- there is no local hide and the original's own properties are used. keepOriginals: the
-- originals are somebody else's to hide and show.
function Display.new(pieces, folder, onServer, keepOriginals)
    local standIns = {}
    -- index -> the stand-ins of a layered piece's fragments after its first, in their
    -- order. nil until a layered piece is placed: a display without one moves its list as
    -- it is.
    local extras = nil
    local extraFrames = {}
    -- index -> true for a piece whose stand-in was removed (sunk by a Fade, lost in the
    -- air, cut again): a sibling's wake does not bring it back, its own wake and a
    -- restore do.
    local dropped = {}
    -- part -> true while it is hidden, or (on a server) the values to put back.
    local hidden = {}
    local moveParts = {}
    local moveCount = 0
    local display = {}
    -- Only a display with shards rewrites the frames it is handed. A play may gain its
    -- first shard later (Reactor/Recarve), so this is made when one is first placed.
    local offsetFrames = nil

    -- Hides a LIVE original once, however many of its blocks ask.
    local function hideOriginal(part, staysSolid)
        if keepOriginals or hidden[part] then
            return
        end
        hidden[part] = Display.hide(part, onServer, staysSolid)
    end

    local function showOriginal(part)
        local kept = hidden[part]
        if not kept then
            return
        end
        hidden[part] = nil
        Display.show(part, onServer, kept)
    end

    local function place(index)
        local piece = pieces[index]
        if piece.own then
            -- Moved by its box as any other piece: one whose shape lies off its CFrame
            -- has an offset.
            if piece.standOffset then
                offsetFrames = offsetFrames or {}
            end
            standIns[index] = piece.part
            dropped[index] = nil
            return 1
        end
        local layered = piece.layered
        if layered then
            extras = extras or {}
            local more = table.create(#layered - 1)
            for position, fragment in ipairs(layered) do
                local copy = makeShard(piece, fragment)
                copy.CFrame = piece.rest * fragment.standOffset
                copy.Parent = folder
                if position == 1 then
                    standIns[index] = copy
                else
                    more[position - 1] = copy
                end
            end
            extras[index] = more
            dropped[index] = nil
            return #layered
        end
        local copy = makeStandIn(piece)
        if piece.standOffset then
            offsetFrames = offsetFrames or {}
            copy.CFrame = piece.rest * piece.standOffset
        else
            copy.CFrame = piece.rest
        end
        copy.Parent = folder
        standIns[index] = copy
        dropped[index] = nil
        return 1
    end

    -- Removes the stand-ins of a layered piece's other fragments.
    local function dropExtras(index)
        local more = extras and extras[index]
        if more then
            for _, copy in ipairs(more) do
                copy:Destroy()
            end
            extras[index] = nil
        end
    end

    -- Returns how many stand-ins it made, which is what a frame's wake budget counts.
    function display.wake(index)
        local piece = pieces[index]
        local made = 0
        if piece.siblings then
            for _, sibling in ipairs(piece.siblings) do
                if not standIns[sibling] and (sibling == index or not dropped[sibling]) then
                    made += place(sibling)
                end
            end
        elseif not standIns[index] then
            made = place(index)
        end
        if not piece.own then
            hideOriginal(piece.part, Display.cracked(piece))
        end
        return made
    end

    -- Every index must have its stand-in: BulkMoveTo takes a missing one as the end of
    -- the list and refuses the move. Reactor/Play drops a lost piece before it lists the
    -- frame's moves.
    function display.move(indices, frames, count)
        if extras then
            -- A layered piece moves all its stand-ins: the list is longer than the
            -- pieces'.
            local total = 0
            for position = 1, count do
                local index = indices[position]
                local piece = pieces[index]
                local frame = frames[position]
                total += 1
                moveParts[total] = standIns[index]
                if piece.standOffset then
                    extraFrames[total] = frame * piece.standOffset
                else
                    extraFrames[total] = frame
                end
                local more = extras[index]
                if more then
                    local layered = piece.layered
                    for place = 1, #more do
                        total += 1
                        moveParts[total] = more[place]
                        extraFrames[total] = frame * layered[place + 1].standOffset
                    end
                end
            end
            for position = total + 1, moveCount do
                moveParts[position] = nil
                extraFrames[position] = nil
            end
            moveCount = total
            workspace:BulkMoveTo(moveParts, extraFrames, Enum.BulkMoveMode.FireCFrameChanged)
            return
        end
        for position = 1, count do
            moveParts[position] = standIns[indices[position]]
        end
        for position = count + 1, moveCount do
            moveParts[position] = nil
        end
        if offsetFrames then
            for position = 1, count do
                local standOffset = pieces[indices[position]].standOffset
                if standOffset then
                    offsetFrames[position] = frames[position] * standOffset
                else
                    offsetFrames[position] = frames[position]
                end
            end
            for position = count + 1, moveCount do
                offsetFrames[position] = nil
            end
            frames = offsetFrames
        end
        moveCount = count
        workspace:BulkMoveTo(moveParts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end

    function display.drop(index)
        local copy = standIns[index]
        if copy then
            if pieces[index].own then
                -- The part itself: gone from view for good, and its owner's to destroy.
                Display.hide(copy, onServer, false)
                Display.quiet(copy)
            else
                copy:Destroy()
            end
            dropExtras(index)
            standIns[index] = nil
            dropped[index] = true
        end
    end

    -- A block takes its siblings with it: the part comes back whole or not at all.
    function display.restore(index)
        local piece = pieces[index]
        if piece.own then
            standIns[index] = nil
            dropped[index] = nil
            return
        end
        if piece.siblings then
            for _, sibling in ipairs(piece.siblings) do
                display.drop(sibling)
                dropped[sibling] = nil
            end
        else
            display.drop(index)
            dropped[index] = nil
        end
        showOriginal(piece.part)
    end

    function display.clear()
        for index, copy in pairs(standIns) do
            if not pieces[index].own then
                copy:Destroy()
            end
            dropExtras(index)
            standIns[index] = nil
        end
        for part in pairs(table.clone(hidden)) do
            showOriginal(part)
        end
    end

    -- The original of a piece, for whoever must leave it out of a ray.
    function display.original(index)
        return pieces[index].part
    end

    return display
end

return Display
