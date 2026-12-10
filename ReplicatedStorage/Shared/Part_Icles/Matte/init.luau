--[[
    Matte Mixin  -  Emit + Update for Mattes: a transformed Part that draws nothing itself and
    turns the part-icles nested in it into windows onto one picture.

    Every shape has a layer of its own (Matte/Layer): a picture shown on a sheet where the
    shape is, so the world hides it and is covered by it as a Highlight's Occluded mode does.
    The sheet lies in the face of the shape's box that the camera sees most of (View.sheet):
    a flat mesh's own surface, the near side of any other. What a shape stands on cannot cut
    its picture, and each mesh is sorted against the world on its own.
    That is View Mode Tilted. In the other modes (View.MODES) every shape shares ONE layer:
    on a sheet tilted into a face of the box around all the shapes (Semi Tilt), or on one
    that faces the camera at the shapes' middle, in front of them all, or right at the
    camera, over everything. One ViewportFrame for the whole play, and shapes that overlap
    fade as one picture.

    What the RenderTemplate carries is fired from the source (NestedEmit) with the copy as
    its link, each where it stands in the RenderTemplate, and marked as the Matte's. A shape
    is whatever of it is a part: a mesh part-icle's copy (EmitPart: _matteFor, _matteJoin),
    the chunks of a debris burst, the segments of a bolt or a rope and the parts of a Model
    part-icle's copy (_matteCarry: one shape, and one layer, for the pieces of one emit).
    Such a part plays in the world as it does anywhere, hidden, and a Glass twin of it stands
    in the layer's ViewportFrame (Matte/Twins), where Glass shows the layer's field
    (Matte/Field: planes with the Matte's texture) and nothing else: a window onto a picture
    laid on the screen, not on the mesh. The picture is square, Texture Scale view heights
    tall, centred on the view and repeated to fill it.
    Glass shows the field only on faces that look at the camera, so a DoubleSided mesh gets a
    mirrored twin for its other side (Matte/Sides), along the axis Back Faces names.
    The shapes move, turn, resize and change their mesh (Mesh Frames) by their own settings;
    their own colour, transparency, textures and flipbooks are left out. What a ViewportFrame
    cannot draw plays in the world at the shape's place: the emitters, beams, trails and
    lights in a shape's copy, and the Attachment, Beam, Trail, light and Highlight part-icles
    nested in it (a Highlight lies over the picture). A lightning's strike disk is left out.
    An item in Animate mode plays its own RenderTemplate and is no shape.

    Over the play's Lifetime the Matte's Brightness (above 1 glows where the place has a
    BloomEffect), Transparency (fades the whole layer) and Color (tints the picture) are read.
    A Matte with stored frames (Matte/Field) and a Flipbook Mode other than None plays them
    as its picture on the frame clock of Modules/Part/Flipbook: OneShot once over the
    Lifetime, Loop and PingPong at the Framerate. A flipbook's Timeline graph is that clock's
    own time over the play (0 its start, 1 its end): flat holds a frame, steeper plays
    faster; the picture's flipbook and the mask's each have one.
    A Matte with a stored mask lays it in front of its shapes: where the mask's texture is
    opaque the shapes are cut away and the world shows. The mask has a still texture and a
    flipbook of its own, on the same clock, which is what dissolves a shape. Where the mask
    is half see-through its own colour shows, a rim round every hole: Edge Color tints it
    and Edge Brightness makes it that many times as bright as the picture (View.glow).
    The play is kept until its Lifetime is over and its last shape is gone; shapes still
    there when it is taken away go with it.
    Client or plugin only: without a camera and a gui container nothing is emitted.

    Mutates: its own copy of the RenderTemplate and its layers (both made here). A shape's
    part is a CLONE its own play made; hidden here, it is never pooled. Field.store, called
    here in the plugin alone, writes the LIVE item's stored field.
    Cross-file: Emit.luau calls _matteFor before it reads a copy's decals and _matteJoin
    before it parents the copy; Rocks/init, Lightning/init, Rope/init and EmitModel call
    _matteCarry once their play's parts exist and before they are parented;
    Lightning/ImpactDisk reads pData._matteCarried; NestedEmit.walk forwards emitCtx._matte to
    deeper leaves; Engine.luau calls _placeMattes at the END of its frame step, after every
    play has moved and the camera has its final frame (Matte/Place).
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local Constants = require(script.Parent.PartConstants)
local Pool = require(script.Parent.Pool)
local NestedEmit = require(script.Parent.NestedEmit)
local ParticlesMod = require(script.Parent.Particles)
local FlipbookMod = require(script.Parent.Flipbook)
local Preload = require(script.Parent.Preload)
local GuiHost = require(script.Parent.GuiHost)
local Log = require(script.Parent.Log)
local Field = require(script.Field)
local Layer = require(script.Layer)
local LayerPool = require(script.LayerPool)
local Looks = require(script.Looks)
local Place = require(script.Place)
local Twins = require(script.Twins)
local View = require(script.View)

-- A play whose clock is held still is dropped after this long in real time.
local STALLED_PLAY_SECONDS = 180

-- Field.store writes a SurfaceAppearance's texture, which only the plugin may.
local IS_PLUGIN = pcall(function()
    return game:GetService("Selection"):Get()
end)

return function(Particle)
    local warnedNoScreen = false
    -- The Matte plays alive, for the pass at the end of the engine's step.
    local playing = {}
    -- First stored frame -> true once its set was asked of the engine; a set stored anew
    -- has new frames.
    local preloaded = setmetatable({}, { __mode = "k" })

    -- Matte discriminator; shared by init.luau Emit dispatch + Lifecycle EmitAnimate
    -- dispatch.
    function Particle._isMatte(item)
        return item:IsA("BasePart") and item:GetAttribute("IsMatte") == true
    end

    -- Plugin only: keeps a Matte item's stored texture the one its config names, and its
    -- stored frames those of its MatteFlipbooks folder. Mutates the LIVE item's
    -- MatteField child.
    function Particle:SyncMatteField(item)
        local config = item:FindFirstChild("PartIcleProperties")
        if not config then
            return false
        end
        local stored = true
        local changed = false
        local texture = config:GetAttribute("Texture") or ""
        if not Field.inStep(item, texture) then
            stored = Field.store(item, texture)
            changed = true
        end
        local frames = Field.flipbookTextures(item)
        if not Field.framesInStep(item, frames) then
            stored = Field.storeFrames(item, frames) and stored
            changed = true
        end
        local mask = config:GetAttribute("MaskTexture") or ""
        if not Field.maskInStep(item, mask) then
            stored = Field.storeMask(item, mask) and stored
            changed = true
        end
        local maskFrames = Field.flipbookTextures(item, Field.MASK_FLIPBOOK)
        if not Field.maskFramesInStep(item, maskFrames) then
            stored = Field.storeMaskFrames(item, maskFrames) and stored
            changed = true
        end
        -- The layers and the copies kept for the item are of what was stored before.
        if changed then
            LayerPool.drop(item)
            Looks.drop(item)
        end
        return stored
    end

    -- Destroys the layers and textures kept for later plays. Engine's Deactivate calls
    -- it.
    function Particle:_dropMatteLayers()
        LayerPool.flush()
        Looks.flush()
    end

    -- Called by EmitPart with its new copy (a CLONE), before it reads the copy's decals:
    -- the play of the Matte that carries this emit, or nil. A shape shows the field, not
    -- a look of its own.
    function Particle:_matteFor(emitCtx, visualPart)
        local matte = emitCtx and emitCtx._matte
        if not matte or matte._released then
            return nil
        end
        for _, child in ipairs(visualPart:GetChildren()) do
            if child:IsA("Decal") or child:IsA("SurfaceAppearance") then
                child:Destroy()
            elseif child:IsA("SpecialMesh") then
                child.TextureId = ""
            end
        end
        if visualPart:IsA("MeshPart") then
            visualPart.TextureID = ""
        end
        return matte
    end

    -- Gives a record its layer (its own, or the one the play's records share) and its
    -- place in the play.
    local function seat(matte, record)
        -- A layer a record of this play has left keeps its planes: the next record takes
        -- it.
        record.layer = matte._layer
            or table.remove(matte._spare)
            or LayerPool.take(matte._sourceItem, matte._host, matte._folder)
        record.sheet = record.layer.sheet
        Twins.settle(record, record.layer.viewport)
        table.insert(matte._shapes, record)
    end

    -- Called by EmitPart before it parents a shape's copy (a CLONE): hides it in the
    -- world, keeps the mesh's own colour and transparency off it, and stands its Glass
    -- twin in a layer.
    function Particle:_matteJoin(matte, pData)
        local visualPart = pData.VisualPart
        pData.SkipTransparency = true
        pData.SkipColor = true
        -- A hidden copy must not be handed to a later play of the mesh.
        pData._noPool = true
        Twins.hide(visualPart)
        seat(matte, Twins.single(visualPart, matte.BackFaces))
    end

    -- Called by the emit of a play made of several parts (a debris burst, a bolt, a rope,
    -- a Model's copy; all CLONES the play owns), once they exist and before they are
    -- parented: when a Matte carries the emit, hides them in the world and shows them
    -- together, as one shape. `parts` is the play's own list, or nil for every part under
    -- its visual that draws; `axes` and `spine` name the box around them (Twins.group).
    -- Returns whether a Matte took them.
    function Particle:_matteCarry(emitCtx, pData, parts, axes, spine)
        local matte = emitCtx and emitCtx._matte
        if not matte or matte._released then
            return false
        end
        local holder = pData.VisualPart
        parts = parts or Twins.partsOf(holder)
        pData._noPool = true
        pData._matteCarried = true
        for _, part in ipairs(parts) do
            Twins.hide(part)
        end
        seat(matte, Twins.group(holder, parts, matte.BackFaces, axes, spine))
        return true
    end

    function Particle:UpdateMatte(pData, dt, currentTime)
        local copy = pData.VisualPart
        if not copy or not copy.Parent then
            return true
        end
        if pData._parentAlive and not pData._parentAlive[1] then
            return true
        end
        if currentTime - pData.StartTime > STALLED_PLAY_SECONDS then
            return true
        end

        local timescale = 1
        if pData._tsOverride ~= nil and currentTime < (pData._tsOverrideUntil or 0) then
            timescale = pData._tsOverride
        end
        timescale = Particle._clockTs(pData, timescale)
        local elapsed = pData._effectiveElapsed
        if not pData._timeFrozen then
            elapsed = math.clamp(elapsed + dt * timescale, 0, pData.LifeTime)
            pData._effectiveElapsed = elapsed
        end

        local followed = pData._followItem
        if followed and followed.Parent then
            copy.CFrame = followed.CFrame
        end
        return elapsed >= pData.LifeTime and #pData._shapes == 0
    end

    -- Called by Engine.luau at the end of its frame step: lays every Matte play's layers.
    function Particle:_placeMattes()
        LayerPool.sweep()
        Looks.sweep()
        if #playing == 0 then
            return
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end
        Place.begin()
        for _, pData in ipairs(playing) do
            Place.frame(pData, camera)
        end
        Place.finish()
    end

    function Particle:EmitMatte(item, link, emitCtx)
        if not item or not item.Parent then
            return
        end
        local data = self:GetEmitData(item, emitCtx)
        if not data or not data.RenderTemplate then
            return
        end

        local host = GuiHost.resolveContainer()
        local camera = workspace.CurrentCamera
        if not host or not camera then
            if not warnedNoScreen then
                warnedNoScreen = true
                Log.warn(
                    "[Part-Icles] a Matte draws on a player's screen: emit it from a LocalScript. Nothing was emitted."
                )
            end
            return
        end
        if IS_PLUGIN then
            self:SyncMatteField(item)
        end

        local copy = Pool.acquireOrCopyBare(data.RenderTemplate, "Matte", false)
        copy.Archivable = false
        -- Silent until fired below: an emitter left Enabled would start on its own once
        -- parented.
        for _, descendant in ipairs(copy:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                descendant.Enabled = false
            end
        end
        local worldCFrame, tiedToSource = Constants.playOrigin(item.CFrame, emitCtx)
        copy.CFrame = worldCFrame
        copy.Parent = data.EmitParent or NestedEmit.resolveCloneParent(item, link, emitCtx) or self:GetFolder()

        local graphs = {
            Brightness = data.Brightness,
            Transparency = data.Transparency,
            Color = data.Color,
            EdgeBrightness = data.MaskEdgeBrightness,
            EdgeColor = data.MaskEdgeColor,
            -- nil for the plain ramp (GetDataRig.readMatte): the flipbook then runs on
            -- the play's own time.
            FlipbookTime = data.FlipbookTime,
            MaskFlipbookTime = data.MaskFlipbookTime
        }
        local pData = {
            Type = "Matte",
            VisualPart = copy,
            Events = data.Events,
            StartTime = os.clock(),
            TotalKeyFrames = 1,
            CurrentStep = -1,
            LifeTime = math.max(RangeMod.RandomValueFromRange(data.Lifetime), 0.001),
            PartLife = 0,
            Graphs = graphs,
            Seeds = {
                Brightness = GraphMod.GenerateSeed(graphs.Brightness),
                Transparency = GraphMod.GenerateSeed(graphs.Transparency),
                EdgeBrightness = GraphMod.GenerateSeed(graphs.EdgeBrightness),
                FlipbookTime = graphs.FlipbookTime and GraphMod.GenerateSeed(graphs.FlipbookTime),
                MaskFlipbookTime = graphs.MaskFlipbookTime and GraphMod.GenerateSeed(graphs.MaskFlipbookTime)
            },
            _effectiveElapsed = 0,
            TextureScale = data.TextureScale,
            BackFaces = data.BackFaces,
            ViewMode = data.ViewMode,
            _host = host,
            _folder = self:GetFolder(),
            -- The layer every shape shares, in any View Mode but Tilted; nil there.
            _layer = nil,
            _sheet = {},
            -- Semi Tilt: the box around the shapes, and the shape whose axes it takes.
            _group = {},
            _lead = nil,
            _shapes = {},
            -- Tilted: layers whose shape is gone, for the play's next shapes.
            _spare = {},
            _picture = nil,
            _flip = nil,
            _mask = nil,
            _maskFlip = nil,
            _followItem = tiedToSource and item or nil
        }
        pData._sourceItem = item
        -- Pool off: nothing an earlier play kept is taken, and this play keeps nothing.
        local pooled = data.Pool ~= false
        if not pooled then
            LayerPool.drop(item)
            Looks.drop(item)
        end
        if data.ViewMode ~= View.MODES.Tilted then
            -- One kept from an earlier play of this item has its planes already.
            pData._layer = LayerPool.take(item, host, pData._folder)
            pData._sheet = pData._layer.sheet
        end

        -- The stored frames, when the Matte plays a flipbook; the planes take copies of
        -- them.
        local frames = data.FlipbookMode ~= "None" and Field.frames(item) or {}
        if #frames > 0 then
            pData._flip = FlipbookMod.layerState(
                nil,
                frames,
                data.FlipbookMode,
                RangeMod.RandomValueFromRange(data.FlipbookFramerate),
                data.FlipbookStartRandom,
                data.FlipbookReverse
            )
            if not preloaded[frames[1]] then
                preloaded[frames[1]] = true
                Preload.ask(frames)
            end
        end
        -- Where a layer's picture comes from (Matte/Layer): bare planes, and the stored
        -- frame they wear.
        pData._picture = {
            owner = item,
            backing = Field.BACKING,
            needsLook = false,
            plane = function(index)
                return Field.bare(index, "Field")
            end,
            look = function(frame)
                return frames[frame] or Field.still(item)
            end
        }

        -- The mask: its frames when it plays a flipbook, else its still texture; none of
        -- either, no mask.
        local maskFrames = data.MaskFlipbookMode ~= "None" and Field.maskFrames(item) or {}
        local maskStill = Field.maskStill(item)
        if #maskFrames > 0 then
            pData._maskFlip = FlipbookMod.layerState(
                nil,
                maskFrames,
                data.MaskFlipbookMode,
                RangeMod.RandomValueFromRange(data.MaskFlipbookFramerate),
                data.MaskFlipbookStartRandom,
                data.MaskFlipbookReverse
            )
            if not preloaded[maskFrames[1]] then
                preloaded[maskFrames[1]] = true
                Preload.ask(maskFrames)
            end
        end
        if #maskFrames > 0 or maskStill then
            pData._mask = {
                distance = Place.MASK_NEAREST,
                scale = data.MaskScale,
                frame = 0,
                from = {
                    owner = item,
                    needsLook = true,
                    plane = function(index)
                        return Field.bare(index, "Mask")
                    end,
                    look = function(frame)
                        return maskFrames[frame] or maskStill
                    end
                }
            }
        end

        pData._onReclaim = function()
            pData._released = true
            local listed = table.find(playing, pData)
            if listed then
                playing[listed] = playing[#playing]
                playing[#playing] = nil
            end
            -- The layers are kept for the item's next play (Matte/LayerPool), their twins
            -- taken out first, or destroyed when the Matte's Pool is off; the hidden
            -- parts the twins stood for are taken away here.
            local function done(layer)
                if pooled then
                    LayerPool.give(item, layer)
                else
                    Layer.destroy(layer)
                end
            end
            for _, record in ipairs(pData._shapes) do
                Twins.destroy(record)
                if not pData._layer then
                    done(record.layer)
                end
                Pool.dropCloneMap(record.holder or record.source)
                Twins.dismiss(record)
            end
            if pData._layer then
                done(pData._layer)
            end
            for _, layer in ipairs(pData._spare) do
                done(layer)
            end
            if not pooled then
                Looks.drop(item)
            end
        end
        -- Riding an emitted parent copy: die with it (see UpdatePointLight).
        if emitCtx and emitCtx._parentAlive and not data.EmitParent then
            pData._parentAlive = emitCtx._parentAlive
        end
        Particle._seedTsOverride(pData, item)

        pData._nestedAlive = { true }
        self:_registerEmit(pData, emitCtx)
        table.insert(playing, pData)

        -- The copy's own emitters play in the world; the copy holds nothing transformed
        -- (Pool.copyBare).
        local alive = self:_makeAliveCheck()
        for _, descendant in ipairs(copy:GetDescendants()) do
            ParticlesMod.EnableEmitSingle(descendant, alive)
        end

        NestedEmit.walk(
            self,
            data.RenderTemplate,
            copy,
            pData._nestedAlive,
            emitCtx,
            nil,
            function(carriedItem, carriedCtx)
                carriedCtx._matte = pData
                NestedEmit.keepPlace(carriedItem, carriedCtx, data.RenderTemplate)
            end
        )
    end
end
