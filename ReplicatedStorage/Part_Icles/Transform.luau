--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Transform mixin  -  makes an instance a part-icle: attributes, a PartIcleProperties Configuration
    and a RenderTemplate; the source hidden. TransformModel for Models.
]]

local TypeRegistry = require(script.Parent.TypeRegistry)
local DragModel = require(script.Parent.DragModel)
local AtRest = require(script.Parent.AtRest)

return function(Particle)
    -- Fired after any Transform.
    if not Particle.TransformCompleted then
        Particle.TransformCompleted = Instance.new("BindableEvent")
    end

    -- True when `inst` is `holder` or sits inside it.
    local function isWithin(inst, holder)
        return inst == holder or inst:IsDescendantOf(holder)
    end

    -- What a holder carries into its RenderTemplate: native emitters, lights,
    -- attachments, transformed emitters; a Beam or Trail only when both its attachments
    -- are inside.
    local function isNestedContent(child, holder)
        if child:GetAttribute("Transformed") or child:IsA("Attachment") then
            return true
        end
        if child:IsA("ParticleEmitter") or child:IsA("Light") then
            return true
        end
        if child:IsA("Beam") or child:IsA("Trail") then
            local attachment0 = child.Attachment0
            local attachment1 = child.Attachment1
            return (attachment0 == nil or isWithin(attachment0, holder))
                and (attachment1 == nil or isWithin(attachment1, holder))
        end
        return false
    end

    -- The children that move into the RenderTemplate: nested content, and for a part that
    -- shows nothing once transformed its own mesh, decals and textures.
    local function carriedChildren(part, carriesNested, carriesLooks)
        local nested, looks = {}, {}
        for _, child in ipairs(part:GetChildren()) do
            if carriesNested and isNestedContent(child, part) then
                table.insert(nested, child)
            elseif carriesLooks and (child:IsA("SpecialMesh") or child:IsA("Decal")) then
                table.insert(looks, child)
            end
        end
        return nested, looks
    end

    -- A copy of `item` without `carried` (non-Archivable for the Clone, restored at
    -- once). They never leave the item here: Studio's undo keeps a child moved between
    -- parents in the place and loses one destroyed or moved through nil, so the
    -- RenderTemplate is parented first and they move in after.
    local function cloneWithout(item, carried)
        local archivable = table.create(#carried)
        for index, child in ipairs(carried) do
            archivable[index] = child.Archivable
            child.Archivable = false
        end
        local copy = item:Clone()
        for index, child in ipairs(carried) do
            child.Archivable = archivable[index]
        end
        return copy
    end

    -- Children a transformed Model owns itself; everything else belongs in its
    -- RenderTemplate.
    local MODEL_INTERNALS = { EmitParent = true, Link = true, AccelTarget = true }
    MODEL_INTERNALS[TypeRegistry.CONFIG_NAME] = true

    -- A plain Trail or Beam is promoted: it gets PartIcleProperties and becomes
    -- TrailEmitter / Beam.
    function Particle:Transform(part)
        if part:GetAttribute("Transformed") then
            return
        end
        local typeDef = TypeRegistry.getTypeFor(part)
        -- A Reactor: no RenderTemplate, nothing hidden.
        if
            not typeDef
            and (part:IsA("Model") or part:IsA("BasePart"))
            and part:GetAttribute("IsReactor")
            and TypeRegistry.Types.Reactor
        then
            return self:TransformReactor(part, TypeRegistry.Types.Reactor)
        end
        if not typeDef then
            -- Lightning and CameraShake: their classChecks need the config made below, so
            -- resolved by hand.
            if part:IsA("BasePart") and part:GetAttribute("IsLightning") and TypeRegistry.Types.Lightning then
                typeDef = TypeRegistry.Types.Lightning
            elseif part:IsA("BasePart") and part:GetAttribute("IsCameraShake") and TypeRegistry.Types.CameraShake then
                typeDef = TypeRegistry.Types.CameraShake
            elseif part:IsA("BasePart") and part:GetAttribute("IsRocks") and TypeRegistry.Types.Rocks then
                typeDef = TypeRegistry.Types.Rocks
            elseif part:IsA("BasePart") and part:GetAttribute("IsRope") and TypeRegistry.Types.Rope then
                typeDef = TypeRegistry.Types.Rope
            elseif part:IsA("BasePart") and part:GetAttribute("IsDistortion") and TypeRegistry.Types.Distortion then
                typeDef = TypeRegistry.Types.Distortion
            elseif
                (part:IsA("BasePart") or part:IsA("Attachment"))
                and part:GetAttribute("IsContainer")
                and TypeRegistry.Types.Container
            then
                typeDef = TypeRegistry.Types.Container
            elseif
                (part:IsA("BasePart") or part:IsA("Attachment"))
                and part:GetAttribute("IsForce")
                and TypeRegistry.Types.Force
            then
                typeDef = TypeRegistry.Types.Force
            elseif part:IsA("BasePart") and part:GetAttribute("IsMatte") and TypeRegistry.Types.Matte then
                typeDef = TypeRegistry.Types.Matte
            else
                return
            end
        end
        local isLightning = typeDef == TypeRegistry.Types.Lightning
        local isCameraShake = typeDef == TypeRegistry.Types.CameraShake
        local isRocks = typeDef == TypeRegistry.Types.Rocks
        local isRope = typeDef == TypeRegistry.Types.Rope
        local isDistortion = typeDef == TypeRegistry.Types.Distortion
        -- Containers and Mattes are holders only: their own look, no link, target or
        -- shape children.
        local isContainer = typeDef == TypeRegistry.Types.Container or typeDef == TypeRegistry.Types.Matte
        -- A Force draws nothing and emits no copy.
        local isForce = typeDef == TypeRegistry.Types.Force

        -- Promoting: the emitter's typeDef first, so the Configuration gets its defaults.
        if typeDef.directAccess then
            if part:IsA("Trail") and TypeRegistry.Types.TrailEmitter then
                typeDef = TypeRegistry.Types.TrailEmitter
            elseif part:IsA("Beam") and TypeRegistry.Types.Beam then
                typeDef = TypeRegistry.Types.Beam
            else
                return
            end
        end

        if part:IsA("Model") then
            -- No PrimaryPart needed: the pivot is computed.
            return self:TransformModel(part, typeDef)
        end

        local config = TypeRegistry.createConfig(part, typeDef)
        -- A new item's Drag is Roblox's (DragModel.luau).
        DragModel.mark(config)

        -- A Part, rig or Attachment carries its nested content in the RenderTemplate, so
        -- every copy has it. CameraShake, Distortion and Force emit no copy: their
        -- children stay. A Container keeps its look; its RenderTemplate gets a copy.
        local emitsNoClone = isCameraShake or isDistortion or isForce
        local nested, looks = carriedChildren(
            part,
            not emitsNoClone and (part:IsA("BasePart") or part:IsA("Attachment")),
            part:IsA("BasePart") and not isContainer
        )

        local renderTemplate = cloneWithout(part, table.move(looks, 1, #looks, #nested + 1, table.clone(nested)))
        renderTemplate.Name = "RenderTemplate"

        for _, child in renderTemplate:GetChildren() do
            if child:GetAttribute("Transformed") or child:IsA("Attachment") then
                continue
            end
            if
                child.Name == TypeRegistry.CONFIG_NAME
                or child.Name == "EmitParent"
                or child.Name == "Link"
                or child.Name == "AccelTarget"
                or child.Name == "Target"
                or child.Name == "ImageFlipbooks"
            then
                child:Destroy()
            elseif part:IsA("Light") or part:IsA("Highlight") or part:IsA("Sound") then
                child:Destroy()
            elseif part:IsA("Attachment") then
                -- Plugin internals go; authored Trails, Beams and Decals stay.
                if child.Name == "MeshFlipbooks" or child.Name == "BeamFlipbooks" or child.Name == "GraphBlender" then
                    child:Destroy()
                end
            elseif part:IsA("ImageLabel") then
                -- UI decorators stay.
                if not child:IsA("UIComponent") then
                    child:Destroy()
                end
            elseif
                not child:IsA("SpecialMesh")
                and not child:IsA("Decal")
                and not child:IsA("Texture")
                and not child:IsA("SurfaceAppearance")
            then
                -- A SurfaceAppearance stays (Emit reads it).
                child:Destroy()
            end
        end

        -- Plugin attributes go; the user's stay.
        for _, attrName in ipairs({
            "Transformed",
            "Qwinkle",
            "IsEmitter",
            "EmitCount",
            "EmitDuration",
            "EmitDelay",
            "EmissionMode",
            "AnimateLoop",
            "PreloadTexture",
            "LinkMode",
            "LinkSource"
        }) do
            renderTemplate:SetAttribute(attrName, nil)
        end

        if renderTemplate:IsA("BasePart") then
            renderTemplate.Anchored = true
            renderTemplate.CanCollide = false
            renderTemplate.CanQuery = false
            renderTemplate.CanTouch = false
            renderTemplate.CastShadow = false
            renderTemplate.Massless = true
            renderTemplate.Locked = true
            renderTemplate.Transparency = 1
            for _, c in ipairs(renderTemplate:GetChildren()) do
                if c:IsA("Decal") or c:IsA("Texture") then
                    c.Transparency = 1
                end
            end
        end

        if renderTemplate:IsA("Attachment") then
            renderTemplate.CFrame = CFrame.new()
        end

        -- In the place before the item's children move in (cloneWithout).
        renderTemplate.Parent = part
        for _, child in ipairs(nested) do
            child.Parent = renderTemplate
        end

        -- The RenderTemplate's native emitters off (they ignore a hidden parent);
        -- transformed ones keep theirs.
        for _, desc in ipairs(renderTemplate:GetDescendants()) do
            if (desc:IsA("ParticleEmitter") or desc:IsA("Trail")) and not desc:GetAttribute("Transformed") then
                desc.Enabled = false
            end
        end
        -- Beams and Lights off there too, on in every copy (AtRest).
        AtRest.silence(renderTemplate)

        -- The source's look becomes the defaults, read before its mesh and decals move:
        -- SpecialMesh.Scale wins for Size; decals keep their look through decal layers.
        if
            part:IsA("BasePart")
            and not part:IsA("Terrain")
            and not isCameraShake
            and not isDistortion
            and not isContainer
            and not isForce
        then
            local sizeVec = part.Size
            local meshChild = part:FindFirstChildWhichIsA("SpecialMesh")
            if meshChild then
                sizeVec = meshChild.Scale
            end
            local colorVal = part.Color
            local transparencyVal = part.Transparency
            if isLightning or isRope then
                -- Lightning and Rope: Thickness instead of Size.
                config:SetAttribute("Thickness", NumberSequence.new(math.max(0.05, math.min(part.Size.X, part.Size.Y))))
            elseif not isRocks then
                -- Rocks: chunk size = the RenderTemplate's Size x ChunkScale.
                config:SetAttribute("SizeX", NumberSequence.new(sizeVec.X))
                config:SetAttribute("SizeY", NumberSequence.new(sizeVec.Y))
                config:SetAttribute("SizeZ", NumberSequence.new(sizeVec.Z))
                config:SetAttribute("DecalLayers", true)
            end
            config:SetAttribute("Color", ColorSequence.new(colorVal))
            config:SetAttribute("Transparency", NumberSequence.new(transparencyVal))
        end

        -- The source hides; its mesh, decals and textures are in the RenderTemplate.
        if part:IsA("BasePart") and not isContainer then
            for _, child in ipairs(looks) do
                child.Parent = renderTemplate
                if child:IsA("Decal") then
                    child.Transparency = 1
                end
            end
            part.Transparency = 1
            -- Rocks spawn at the source: a solid invisible source would throw them apart.
            if isRocks then
                part.CanCollide = false
            end
        elseif part:IsA("Light") then
            part.Enabled = false
        elseif part:IsA("Sound") then
            part:Stop()
            part.Playing = false
        elseif part:IsA("Highlight") then
            part.Enabled = false
        elseif part:IsA("PostProcessEffect") then
            part.Enabled = false
        elseif part:IsA("ImageLabel") then
            part.Visible = false
        end

        if part:IsA("Light") then
            config:SetAttribute("PLRange", NumberSequence.new(part.Range))
            config:SetAttribute("PLBrightness", NumberSequence.new(part.Brightness))
            config:SetAttribute("PLColor", ColorSequence.new(part.Color))
            config:SetAttribute("Shadows", part.Shadows)
            if part:IsA("SpotLight") or part:IsA("SurfaceLight") then
                config:SetAttribute("PLAngle", NumberSequence.new(part.Angle))
                config:SetAttribute("PLFace", part.Face.Name)
            end
        end
        if part:IsA("Sound") then
            config:SetAttribute("SndVolume", NumberSequence.new(part.Volume))
            config:SetAttribute("SndPlaybackSpeed", NumberSequence.new(part.PlaybackSpeed))
            config:SetAttribute("RollOffMin", part.RollOffMinDistance)
            config:SetAttribute("RollOffMax", part.RollOffMaxDistance)
            config:SetAttribute("Looped", part.Looped)
            renderTemplate.Playing = false
        end

        -- Post effects and Atmosphere: their values as one-keypoint sequences.
        if part:IsA("BlurEffect") then
            config:SetAttribute("BlurSize", NumberSequence.new(part.Size))
        elseif part:IsA("BloomEffect") then
            config:SetAttribute("BloomIntensity", NumberSequence.new(part.Intensity))
            config:SetAttribute("BloomSize", NumberSequence.new(part.Size))
            config:SetAttribute("BloomThreshold", NumberSequence.new(part.Threshold))
        elseif part:IsA("ColorCorrectionEffect") then
            config:SetAttribute("CCBrightness", NumberSequence.new(part.Brightness))
            config:SetAttribute("CCContrast", NumberSequence.new(part.Contrast))
            config:SetAttribute("CCSaturation", NumberSequence.new(part.Saturation))
            config:SetAttribute("CCTintColor", ColorSequence.new(part.TintColor))
        elseif part:IsA("Atmosphere") then
            config:SetAttribute("AtmDensity", NumberSequence.new(part.Density))
            config:SetAttribute("AtmOffset", NumberSequence.new(part.Offset))
            config:SetAttribute("AtmGlare", NumberSequence.new(part.Glare))
            config:SetAttribute("AtmHaze", NumberSequence.new(part.Haze))
            config:SetAttribute("AtmColor", ColorSequence.new(part.Color))
            config:SetAttribute("AtmDecay", ColorSequence.new(part.Decay))
        elseif part:IsA("Highlight") then
            config:SetAttribute("HLFillColor", ColorSequence.new(part.FillColor))
            config:SetAttribute("HLFillTransparency", NumberSequence.new(part.FillTransparency))
            config:SetAttribute("HLOutlineColor", ColorSequence.new(part.OutlineColor))
            config:SetAttribute("HLOutlineTransparency", NumberSequence.new(part.OutlineTransparency))
            config:SetAttribute("HLDepthMode", part.DepthMode.Name)
            -- The Adornee picker's ObjectValue; unset, the source's Adornee then its
            -- parent.
            if not part:FindFirstChild("Adornee") then
                local ad = Instance.new("ObjectValue")
                ad.Name = "Adornee"
                ad.Value = nil
                ad.Parent = part
            end
        end

        -- The RenderTemplate must never render live.
        if renderTemplate:IsA("PostProcessEffect") then
            renderTemplate.Enabled = false
        end

        if part:IsA("ImageLabel") then
            if renderTemplate:IsA("ImageLabel") then
                renderTemplate.Visible = false
            end
            -- Only the default background goes clear; a translucent one stays.
            if part.BackgroundTransparency == 0 then
                part.BackgroundTransparency = 1
            end
            config:SetAttribute("Image", part.Image)
            config:SetAttribute("Position", part.Position)
            config:SetAttribute("ImgSize", part.Size)
            config:SetAttribute("AnchorPoint", part.AnchorPoint)
            config:SetAttribute("ZIndex", part.ZIndex)
            config:SetAttribute("ScaleType", part.ScaleType.Name)
            config:SetAttribute("ResampleMode", part.ResampleMode.Name)
            if not part:FindFirstChild("ImageFlipbooks") then
                local ff = Instance.new("Folder")
                ff.Name = "ImageFlipbooks"
                ff.Parent = part
            end
        end

        if
            part:IsA("BasePart")
            and not part:IsA("Terrain")
            and not isLightning
            and not isCameraShake
            and not isRocks
            and not isRope
            and not isDistortion
            and not isContainer
            and not isForce
        then
            if not part:FindFirstChild("MeshFlipbooks") then
                local mf = Instance.new("Folder")
                mf.Name = "MeshFlipbooks"
                mf.Parent = part
            end
        end

        -- A promoted Trail: source and RenderTemplate off (each copy on), its scalar
        -- graphs and TrailLife captured from the source.
        if part:IsA("Trail") then
            part.Enabled = false
            if renderTemplate:IsA("Trail") then
                renderTemplate.Enabled = false
            end
            config:SetAttribute("TEmitBrightness", NumberSequence.new(part.Brightness))
            config:SetAttribute("TEmitLightEmission", NumberSequence.new(part.LightEmission))
            config:SetAttribute("TEmitLightInfluence", NumberSequence.new(part.LightInfluence))
            config:SetAttribute("TEmitTextureLength", NumberSequence.new(part.TextureLength))
            config:SetAttribute("TEmitMinLength", NumberSequence.new(part.MinLength))
            config:SetAttribute("TEmitMaxLength", NumberSequence.new(part.MaxLength))
            config:SetAttribute("TEmitTrailLife", NumberRange.new(part.Lifetime))
            -- The first GraphBlender state from the Trail's current Width, Transparency
            -- and Color.
            if not part:FindFirstChild("GraphBlender") then
                local gb = Instance.new("Folder")
                gb.Name = "GraphBlender"
                local s1 = Instance.new("Configuration")
                s1.Name = "1"
                s1:SetAttribute("Time", 0)
                s1:SetAttribute("Width", part.WidthScale or NumberSequence.new(1))
                s1:SetAttribute("Transparency", part.Transparency or NumberSequence.new(0))
                s1:SetAttribute("Color", part.Color or ColorSequence.new(Color3.new(1, 1, 1)))
                s1:SetAttribute("_AutoTime", true)
                s1.Parent = gb
                gb.Parent = part
            end
            if not part:FindFirstChild("TrailFlipbooks") then
                local tf = Instance.new("Folder")
                tf.Name = "TrailFlipbooks"
                tf.Parent = part
            end
        end

        if part:IsA("Beam") then
            part.Enabled = false
            part.LightInfluence = 0 -- unlit
            if renderTemplate:IsA("Beam") then
                renderTemplate.Enabled = false
                renderTemplate.LightInfluence = 0
            end

            if not part:FindFirstChild("BeamFlipbooks") then
                local bf = Instance.new("Folder")
                bf.Name = "BeamFlipbooks"
                bf.Parent = part
            end

            config:SetAttribute("BeamBrightness", NumberSequence.new(part.Brightness))
            config:SetAttribute("CurveSize0", NumberSequence.new(part.CurveSize0))
            config:SetAttribute("CurveSize1", NumberSequence.new(part.CurveSize1))
            config:SetAttribute("Width0", NumberSequence.new(part.Width0))
            config:SetAttribute("Width1", NumberSequence.new(part.Width1))
            config:SetAttribute("LightEmission", NumberSequence.new(part.LightEmission))
            config:SetAttribute("BeamLightInfluence", NumberSequence.new(0))
            config:SetAttribute("Segments", NumberSequence.new(part.Segments))
            config:SetAttribute("TextureLength", NumberSequence.new(part.TextureLength))
            config:SetAttribute("TextureSpeed", NumberSequence.new(part.TextureSpeed))
            config:SetAttribute("FaceCamera", part.FaceCamera)
            config:SetAttribute("ZOffset", part.ZOffset)
            config:SetAttribute("BeamTextureMode", part.TextureMode.Name)

            -- _AutoTime: a state's Time set by Add State, not by hand.
            local gb = Instance.new("Folder")
            gb.Name = "GraphBlender"
            local s1 = Instance.new("Configuration")
            s1.Name = "1"
            s1:SetAttribute("Time", 0)
            s1:SetAttribute("Transparency", part.Transparency)
            s1:SetAttribute("Color", part.Color)
            s1:SetAttribute("_AutoTime", true)
            s1.Parent = gb
            gb.Parent = part
        end

        if not part:FindFirstChild("EmitParent") then
            local ep = Instance.new("ObjectValue")
            ep.Name = "EmitParent"
            ep.Value = nil
            ep.Parent = part
        end

        if
            (part:IsA("BasePart") or part:IsA("Attachment"))
            and not isCameraShake
            and not isRocks
            and not isRope
            and not isDistortion
            and not isContainer
            and not part:FindFirstChild("Link")
        then
            local lk = Instance.new("ObjectValue")
            lk.Name = "Link"
            lk.Parent = part
        end

        if
            (part:IsA("BasePart") or isForce)
            and not isLightning
            and not isCameraShake
            and not isRocks
            and not isRope
            and not isDistortion
            and not isContainer
            and not part:FindFirstChild("AccelTarget")
        then
            local at = Instance.new("ObjectValue")
            at.Name = "AccelTarget"
            at.Value = nil
            at.Parent = part
        end

        -- ShapePart: with UseShape, particles spawn in its volume. The source by default,
        -- so the picker shows it; Lightning uses it for the bolt's start.
        if
            part:IsA("BasePart")
            and not isCameraShake
            and not isRocks
            and not isRope
            and not isDistortion
            and not isContainer
            and not isForce
            and not part:FindFirstChild("ShapePart")
        then
            local sp = Instance.new("ObjectValue")
            sp.Name = "ShapePart"
            sp.Value = part
            sp.Parent = part
        end

        -- Lightning's Point endpoint and Rope's end anchor.
        if (isLightning or isRope) and not part:FindFirstChild("Target") then
            local tv = Instance.new("ObjectValue")
            tv.Name = "Target"
            tv.Value = nil
            tv.Parent = part
        end

        part:SetAttribute("Transformed", true)
        part:SetAttribute("Qwinkle", true)
        -- One id per authored emitter, inherited by copies: the even spread's shared
        -- counter.
        part:SetAttribute("_EvenCycleId", game:GetService("HttpService"):GenerateGUID(false))
        -- One emission per Emit (as Migrate and TransformModel).
        part:SetAttribute("EmitCount", 1)
        part:SetAttribute("EmitDuration", 0)
        part:SetAttribute("EmitDelay", 0)
        part:SetAttribute("IsEmitter", true)
        if part:IsA("BasePart") or part:IsA("Beam") or part:IsA("Trail") or part:IsA("ImageLabel") then
            part:SetAttribute("PreloadTexture", false)
        end
        -- Atmosphere is one per Lighting: Animate by default.
        part:SetAttribute("EmissionMode", part:IsA("Atmosphere") and "Animate" or "Emit")
        part:SetAttribute("AnimateLoop", false)
        -- Link-driven types only.
        if
            not isContainer
            and (
                (part:IsA("BasePart") and not isCameraShake and not isRocks and not isRope and not isDistortion)
                or part:IsA("Beam")
                or part:IsA("Attachment")
                or part:IsA("Model")
            )
        then
            part:SetAttribute("LinkMode", "Follow")
            part:SetAttribute("LinkSource", "None")
        end
        pcall(function()
            Particle.TransformCompleted:Fire(part)
        end)
    end

    -- A Model's own children move into the RenderTemplate (Motor6Ds and controllers
    -- intact).
    function Particle:TransformModel(model, typeDef)
        if model:GetAttribute("Transformed") then
            return
        end
        DragModel.mark(TypeRegistry.createConfig(model, typeDef))

        -- The pivot first: the Model gives up its PrimaryPart below, and its origin must
        -- not follow the RenderTemplate when Animate moves it.
        local pivot = model:GetPivot()
        local primaryPart = model.PrimaryPart
        local contents = {}
        for _, child in ipairs(model:GetChildren()) do
            if not MODEL_INTERNALS[child.Name] then
                table.insert(contents, child)
            end
        end

        -- Cloned empty, keeping the Model's properties and scale.
        local renderTemplate = cloneWithout(model, contents)
        renderTemplate.Name = "RenderTemplate"
        for _, child in renderTemplate:GetChildren() do
            child:Destroy()
        end
        for _, attrName in ipairs({
            "Transformed",
            "Qwinkle",
            "IsEmitter",
            "EmitCount",
            "EmitDuration",
            "EmitDelay",
            "EmissionMode",
            "AnimateLoop"
        }) do
            renderTemplate:SetAttribute(attrName, nil)
        end

        -- PrimaryPart cleared before the children move, so an undo sets it again once
        -- they are back.
        model.PrimaryPart = nil
        -- In the place before the children move in.
        renderTemplate.Parent = model
        for _, child in ipairs(contents) do
            child.Parent = renderTemplate
        end
        renderTemplate.PrimaryPart = primaryPart
        renderTemplate.WorldPivot = pivot
        model.WorldPivot = pivot

        -- Parts anchored, native emitters off; the parts stay clickable.
        for _, desc in renderTemplate:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
                desc.CanCollide = false
                desc.CanQuery = false
                desc.CanTouch = false
                desc.CastShadow = false
                desc.Massless = true
            elseif (desc:IsA("ParticleEmitter") or desc:IsA("Trail")) and not desc:GetAttribute("Transformed") then
                desc.Enabled = false
            end
        end

        if not model:FindFirstChild("EmitParent") then
            local ep = Instance.new("ObjectValue")
            ep.Name = "EmitParent"
            ep.Value = nil
            ep.Parent = model
        end

        if not model:FindFirstChild("Link") then
            local lk = Instance.new("ObjectValue")
            lk.Name = "Link"
            lk.Parent = model
        end

        model:SetAttribute("Transformed", true)
        model:SetAttribute("Qwinkle", true)
        model:SetAttribute("EmitCount", 1)
        model:SetAttribute("EmitDuration", 0)
        model:SetAttribute("EmitDelay", 0)
        model:SetAttribute("IsEmitter", true)
        model:SetAttribute("PreloadTexture", false)
        model:SetAttribute("EmissionMode", "Emit")
        model:SetAttribute("AnimateLoop", false)
        model:SetAttribute("LinkMode", "Follow")
        model:SetAttribute("LinkSource", "None")
        pcall(function()
            Particle.TransformCompleted:Fire(model)
        end)
    end
end
