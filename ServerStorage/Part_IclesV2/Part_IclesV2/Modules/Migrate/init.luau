--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The only module that knows the older saved formats, and the Scan / Fix tool's checks:
    - Factors folders (unbaked: ParticleEmitters used as curve holders)
    - BakedFactors configurations (baked attributes)
    - older physics units (speed x10, drag / avgLifetime, accel x 10 / avgLifetime)
    - the older GraphBlender DurationOfBlend / BlendSpeed shape
    A converted item has one PartIcleProperties Configuration; the older structures are removed.
      Migrate.detect(item) -> "new" | "old_baked" | "old_unbaked" | "old_old" | nil
      Migrate.getIssues(item) -> issues        Migrate.scanAll() -> fixItems, migrateItems
      Migrate.convert(item) -> boolean         Migrate.fix(item) -> updated
]]

-- task.wait between requires spreads the start-up work across frames.
local TypeRegistry = require(script.Parent.Part.TypeRegistry)
task.wait()
local Convert = require(script.Convert)
task.wait()
local AxisLinks = require(script.Parent.Part.AxisLinks)
task.wait()

local Migrate = {}
-- Sub-modules. DecalLayers and GraphBlender require nothing; Drag requires Part/DragModel
-- and Natives Part/AtRest, both leaves.
Migrate.DecalLayers = require(script.DecalLayers)
Migrate.Drag = require(script.Drag)
Migrate.Natives = require(script.Natives)
local GraphBlender = require(script.GraphBlender)
Migrate._hasGraphBlenderIssues = GraphBlender.hasIssues
Migrate._migrateGraphBlender = GraphBlender.migrate

-- The Transformed attribute first, else Factors / BakedFactors as evidence.
function Migrate.detect(item)
    local hasTransformed = item:GetAttribute("Transformed") == true
    if not hasTransformed then
        if not item:FindFirstChild("Factors") and not item:FindFirstChild("BakedFactors") then
            return nil
        end
    end

    if item:FindFirstChild(TypeRegistry.CONFIG_NAME) then
        return "new"
    end

    local hasQwinkle = item:GetAttribute("Qwinkle") == true
    local isBaked = item:GetAttribute("IsBaked") == true

    if isBaked and item:FindFirstChild("BakedFactors") then
        return hasQwinkle and "old_baked" or "old_old"
    end

    if item:FindFirstChild("Factors") then
        return hasQwinkle and "old_unbaked" or "old_old"
    end

    return nil
end

-- Issues for Scan; takes transformed items and items in an older format.
function Migrate.getIssues(item)
    -- A Reactor keeps its parts as built: it has none of the structure checked below.
    if item:GetAttribute("IsReactor") == true then
        return {}
    end
    local format = Migrate.detect(item)
    if not format and not item:GetAttribute("Transformed") then
        return {}
    end
    local issues = {}

    if format == "old_old" then
        table.insert(issues, "Old version (needs migration + physics conversion)")
    elseif format == "old_baked" or format == "old_unbaked" then
        table.insert(issues, "Old format (needs conversion to V4)")
    end

    if not item:FindFirstChild("EmitParent") then
        table.insert(issues, "Missing EmitParent")
    end
    if item:GetAttribute("IsEmitter") == nil then
        table.insert(issues, "Missing IsEmitter")
    end
    if item:GetAttribute("EmitCount") == nil then
        table.insert(issues, "Missing EmitCount")
    end
    if item:GetAttribute("EmitDuration") == nil then
        table.insert(issues, "Missing EmitDuration")
    end
    if item:GetAttribute("EmitDelay") == nil then
        table.insert(issues, "Missing EmitDelay")
    end
    if item:GetAttribute("EmissionMode") == nil then
        table.insert(issues, "Missing EmissionMode")
    end
    if item:GetAttribute("AnimateLoop") == nil then
        table.insert(issues, "Missing AnimateLoop")
    end
    -- noLink: Rope, CameraShake and the rigs have no Link structure. noLinkStructure:
    -- Lightning has Link / LinkMode and none of the rest.
    local isLightning = item:GetAttribute("IsLightning") == true
    local noLink = item:GetAttribute("IsCameraShake") == true
        or item:GetAttribute("IsRocks") == true
        or item:GetAttribute("IsRope") == true
        or item:GetAttribute("IsDistortion") == true
        or item:GetAttribute("IsContainer") == true
        or item:GetAttribute("IsMatte") == true
        or item:GetAttribute("IsForce") == true
    local noLinkStructure = isLightning or noLink
    if
        (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model"))
        and not noLink
        and item:GetAttribute("LinkMode") == nil
    then
        table.insert(issues, "Missing LinkMode")
    end

    -- Trails and unbaked items keep their data elsewhere.
    if
        not item:IsA("Trail")
        and not item:FindFirstChild(TypeRegistry.CONFIG_NAME)
        and format ~= "old_unbaked"
        and format ~= "old_old"
    then
        table.insert(issues, "Missing PartIcleProperties config")
    end

    if
        (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model"))
        and not noLink
        and not item:FindFirstChild("Link")
    then
        table.insert(issues, "Missing Link")
    end

    -- Only BaseParts have target acceleration.
    if item:IsA("BasePart") and not noLinkStructure and not item:FindFirstChild("AccelTarget") then
        table.insert(issues, "Missing AccelTarget")
    end

    -- Lightning's Point mode and Rope's end anchor.
    if (isLightning or item:GetAttribute("IsRope") == true) and not item:FindFirstChild("Target") then
        table.insert(issues, "Missing Target")
    end

    -- Matches what _fixStructure creates, so Scan shows it before Fix.
    if item:IsA("BasePart") and not noLinkStructure and not item:FindFirstChild("MeshFlipbooks") then
        table.insert(issues, "Missing MeshFlipbooks folder")
    end
    if Migrate.DecalLayers.needs(item) then
        table.insert(issues, "Legacy decal routing (Fix promotes to decal layers)")
    end
    if item:IsA("Beam") and not item:FindFirstChild("BeamFlipbooks") then
        table.insert(issues, "Missing BeamFlipbooks folder")
    end
    if item:IsA("ImageLabel") and not item:FindFirstChild("ImageFlipbooks") then
        table.insert(issues, "Missing ImageFlipbooks folder")
    end

    if item:IsA("Beam") then
        local gb = nil
        if format == "old_baked" or format == "new" or format == nil then
            gb = item:FindFirstChild("GraphBlender")
        elseif format == "old_unbaked" then
            local f = item:FindFirstChild("Factors")
            gb = f and f:FindFirstChild("GraphBlender")
        end
        if gb and Migrate._hasGraphBlenderIssues(gb) then
            table.insert(issues, "Old GraphBlender format")
        end
        if (format == "new" or format == nil) and not item:FindFirstChild("GraphBlender") then
            table.insert(issues, "Missing GraphBlender")
        end
    end

    if format == "old_baked" or format == "new" or format == nil then
        if not item:FindFirstChild("RenderTemplate") then
            table.insert(issues, "Missing RenderTemplate")
        end
    elseif format == "old_unbaked" or format == "old_old" then
        local factors = item:FindFirstChild("Factors")
        if factors and not factors:FindFirstChild("RenderTemplate") then
            table.insert(issues, "Missing RenderTemplate")
        end
    end

    if format == "new" then
        local missing = Migrate._getMissingConfigProps(item)
        if missing > 0 then
            table.insert(issues, missing .. " missing config properties")
        end
    end
    if Migrate.Drag.needs(item) then
        table.insert(issues, "Drag on the old formula (Fix converts the number, the motion stays)")
    end
    if Migrate.Natives.needs(item) then
        table.insert(
            issues,
            "A Beam or Light of the RenderTemplate is on at rest (Fix turns it off there, every copy keeps it)"
        )
    end

    return issues
end

function Migrate._getTypeProps(item)
    -- Through TypeRegistry, so every type is covered without a branch here.
    local typeDef = TypeRegistry.getTypeFor(item)
    return typeDef and typeDef.properties or nil
end

-- An optional property (TypeData) is never missing: its absence is its default.
function Migrate._getMissingConfigProps(item)
    local config = item:FindFirstChild(TypeRegistry.CONFIG_NAME)
    local props = Migrate._getTypeProps(item)
    if not config or not props then
        return 0
    end
    local count = 0
    for propName, propDef in pairs(props) do
        local attrName = propDef.attrName or propName
        local raw = config:GetAttribute(attrName)
        local stale = type(raw) == "number" and (propDef.type == "NumberSequence" or propDef.type == "NumberRange")
        if (raw == nil and not propDef.optional) or stale then
            count += 1
        end
    end
    return count
end

-- Fills missing config properties. A boolean, number or enum takes the value the
-- RenderTemplate or item already has, so a setting made natively survives Fix.
function Migrate._fillConfigDefaults(item)
    local config = item:FindFirstChild(TypeRegistry.CONFIG_NAME)
    local props = Migrate._getTypeProps(item)
    if not config or not props then
        return false
    end
    local rt = item:FindFirstChild("RenderTemplate")
    local sources = {}
    if rt then
        table.insert(sources, rt)
    end
    table.insert(sources, item)
    local updated = false

    -- DirMode absent: taken from VelocityVectored, the attribute it replaces, which is
    -- then removed.
    if props.DirMode and config:GetAttribute("DirMode") == nil then
        local legacy = config:GetAttribute("VelocityVectored")
        if legacy ~= nil then
            config:SetAttribute("DirMode", legacy and "Local" or "RigidLocal")
            config:SetAttribute("VelocityVectored", nil)
            updated = true
        end
    end

    -- DisplacementMode absent: "Local" when a PosOffset graph is set (those always ran
    -- spawn-local), else the "Global" default.
    if props.DisplacementMode and config:GetAttribute("DisplacementMode") == nil then
        local function hasNonZeroSequence(name)
            local seq = config:GetAttribute(name)
            if typeof(seq) ~= "NumberSequence" then
                return false
            end
            for _, k in ipairs(seq.Keypoints) do
                if k.Value ~= 0 or k.Envelope ~= 0 then
                    return true
                end
            end
            return false
        end
        if hasNonZeroSequence("PosOffsetX") or hasNonZeroSequence("PosOffsetY") or hasNonZeroSequence("PosOffsetZ") then
            config:SetAttribute("DisplacementMode", "Local")
            updated = true
        end
    end

    -- UseShape absent: an old ShapeInOut of InAndOut meant shape on, so it becomes
    -- UseShape = true with ShapeInOut Outward (the same look); Outward stays shape off.
    if props.UseShape and config:GetAttribute("UseShape") == nil then
        local sio = config:GetAttribute("ShapeInOut")
        local hadShape = sio == Enum.ParticleEmitterShapeInOut.InAndOut.Name
            or sio == "InAndOut"
            or sio == Enum.ParticleEmitterShapeInOut.InAndOut
        config:SetAttribute("UseShape", hadShape == true)
        if hadShape then
            config:SetAttribute("ShapeInOut", "Outward")
        end
        updated = true
    end
    -- LookAtInitially absent: false. An old ShapeStyle "Surface" is often stale, and Fix
    -- must not turn on what the user never used.
    if props.LookAtInitially and config:GetAttribute("LookAtInitially") == nil then
        config:SetAttribute("LookAtInitially", false)
        updated = true
    end
    for propName, propDef in pairs(props) do
        local attrName = propDef.attrName or propName
        local raw = config:GetAttribute(attrName)
        -- Scalar saved before the property became a graph or a range: promote to the flat
        -- equivalent.
        if propDef.type == "NumberSequence" and type(raw) == "number" then
            config:SetAttribute(attrName, NumberSequence.new(raw))
            updated = true
        elseif propDef.type == "NumberRange" and type(raw) == "number" then
            config:SetAttribute(attrName, NumberRange.new(raw))
            updated = true
        elseif raw == nil and not propDef.optional then
            local val = nil
            -- A simple type takes the RenderTemplate's or source's own value.
            if propDef.type == "boolean" or propDef.type == "number" or propDef.type == "enum" then
                for _, src in ipairs(sources) do
                    local ok, liveVal = pcall(function()
                        return src[propName]
                    end)
                    if ok and liveVal ~= nil then
                        if propDef.type == "enum" and typeof(liveVal) == "EnumItem" then
                            val = liveVal.Name
                            break
                        elseif propDef.type == "boolean" and type(liveVal) == "boolean" then
                            val = liveVal
                            break
                        elseif propDef.type == "number" and type(liveVal) == "number" then
                            val = liveVal
                            break
                        end
                    end
                end
            end
            if val == nil then
                val = propDef.default
                if propDef.type == "enum" and val then
                    val = val.Name
                end
            end
            config:SetAttribute(attrName, val)
            updated = true
        end
    end
    return updated
end

-- Adds the identity attributes and children an item needs.
function Migrate._fixStructure(item)
    local updated = false
    -- Lightning, Rope and CameraShake skip the AccelTarget / ShapePart / MeshFlipbooks
    -- structure. Lightning keeps Link / LinkMode / LinkSource.
    local isLightning = item:GetAttribute("IsLightning") == true
    local isCameraShake = item:GetAttribute("IsCameraShake") == true
    local isRocks = item:GetAttribute("IsRocks") == true
    local isRope = item:GetAttribute("IsRope") == true
    local isDistortion = item:GetAttribute("IsDistortion") == true
    local noLinkStructure = isLightning
        or isCameraShake
        or isRocks
        or isRope
        or isDistortion
        or item:GetAttribute("IsContainer") == true
        or item:GetAttribute("IsMatte") == true
        or item:GetAttribute("IsForce") == true
    local noLink = noLinkStructure and not isLightning
    if not item:FindFirstChild("EmitParent") then
        local ep = Instance.new("ObjectValue")
        ep.Name = "EmitParent"
        ep.Parent = item
        updated = true
    end
    if
        (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model"))
        and not noLink
        and not item:FindFirstChild("Link")
    then
        local lk = Instance.new("ObjectValue")
        lk.Name = "Link"
        lk.Parent = item
        updated = true
    end
    if (isLightning or isRope) and not item:FindFirstChild("Target") then
        local tv = Instance.new("ObjectValue")
        tv.Name = "Target"
        tv.Parent = item
        updated = true
    end
    if item:GetAttribute("IsEmitter") == nil then
        item:SetAttribute("IsEmitter", true)
        updated = true
    end
    -- Same default as Transform, and what the runtime assumes for a missing EmitCount.
    if item:GetAttribute("EmitCount") == nil then
        item:SetAttribute("EmitCount", 1)
        updated = true
    end
    -- 0 for most types. A Trail stores EmitDuration as a STRING range ("0, 0"), which its
    -- directAccess readers parse.
    if item:GetAttribute("EmitDuration") == nil then
        local default = item:IsA("Trail") and "0, 0" or 0
        item:SetAttribute("EmitDuration", default)
        updated = true
    end
    if item:GetAttribute("EmitDelay") == nil then
        item:SetAttribute("EmitDelay", 0)
        updated = true
    end
    if item:GetAttribute("EmissionMode") == nil then
        item:SetAttribute("EmissionMode", "Emit")
        updated = true
    end
    if item:GetAttribute("AnimateLoop") == nil then
        item:SetAttribute("AnimateLoop", false)
        updated = true
    end
    if
        (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model"))
        and not noLink
        and item:GetAttribute("LinkMode") == nil
    then
        item:SetAttribute("LinkMode", "Follow")
        updated = true
    end
    -- LinkSource absent: "None", or "Object" when Link already holds a pick.
    if
        (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model"))
        and not noLink
        and item:GetAttribute("LinkSource") == nil
    then
        local lk = item:FindFirstChild("Link")
        local hasPick = lk and lk:IsA("ObjectValue") and lk.Value ~= nil
        item:SetAttribute("LinkSource", hasPick and "Object" or "None")
        updated = true
    end
    if item:IsA("BasePart") and not noLinkStructure and not item:FindFirstChild("MeshFlipbooks") then
        local f = Instance.new("Folder")
        f.Name = "MeshFlipbooks"
        f.Parent = item
        updated = true
    end
    -- BaseParts only; empty until AccelerationTowardsInstance is used.
    if item:IsA("BasePart") and not noLinkStructure and not item:FindFirstChild("AccelTarget") then
        local at = Instance.new("ObjectValue")
        at.Name = "AccelTarget"
        at.Parent = item
        updated = true
    end
    -- ShapePart points at the source itself, so the picker shows it rather than "(none)";
    -- the runtime falls back to the source anyway. Lightning too: it backs the spawn
    -- Shape.
    if item:IsA("BasePart") and not item:FindFirstChild("ShapePart") then
        local sp = Instance.new("ObjectValue")
        sp.Name = "ShapePart"
        sp.Value = item
        sp.Parent = item
        updated = true
    end
    -- Only the source carries AccelTarget: one in the RenderTemplate is taken out
    -- (_ensureRenderTemplate strips fresh copies).
    if item:IsA("BasePart") then
        local rt = item:FindFirstChild("RenderTemplate")
        local leaked = rt and rt:FindFirstChild("AccelTarget")
        -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
        if leaked then
            leaked.Parent = nil
            updated = true
        end
    end
    if item:IsA("Beam") and not item:FindFirstChild("BeamFlipbooks") then
        local f = Instance.new("Folder")
        f.Name = "BeamFlipbooks"
        f.Parent = item
        updated = true
    end
    -- ImageLabel: the source gets ImageFlipbooks (for Inventory inserts); a stray one in
    -- the RenderTemplate goes, as it would weigh down every emitted copy.
    if item:IsA("ImageLabel") then
        if not item:FindFirstChild("ImageFlipbooks") then
            local f = Instance.new("Folder")
            f.Name = "ImageFlipbooks"
            f.Parent = item
            updated = true
        end
        local rt = item:FindFirstChild("RenderTemplate")
        if rt then
            local rtFF = rt:FindFirstChild("ImageFlipbooks")
            if rtFF then
                rtFF.Parent = nil
                updated = true
            end
        end
    end
    -- PreloadTexture defaults to false on every type with textures, Models included.
    if
        (item:IsA("BasePart") or item:IsA("Beam") or item:IsA("Trail") or item:IsA("ImageLabel") or item:IsA("Model"))
        and item:GetAttribute("PreloadTexture") == nil
    then
        item:SetAttribute("PreloadTexture", false)
        updated = true
    end
    -- A source PE's or Trail's .Enabled is left alone: ambient streams and directAccess
    -- Trails use it, and emitted copies use :Emit(count).
    return updated
end

-- Makes a missing RenderTemplate for a BasePart (hides the parent, takes out its visual
-- children) or a PointLight (turns it off). Other types build theirs in their own
-- Transform paths.
function Migrate._ensureRenderTemplate(item, parent)
    if parent:FindFirstChild("RenderTemplate") then
        return false
    end
    local ok, t = pcall(function()
        return item:Clone()
    end)
    if not ok or not t then
        return false
    end
    t.Name = "RenderTemplate"
    for _, c in ipairs(t:GetChildren()) do
        if c:GetAttribute("Transformed") then
            continue
        end
        if
            c.Name == "Factors"
            or c.Name == "BakedFactors"
            or c.Name == TypeRegistry.CONFIG_NAME
            or c.Name == "EmitParent"
            or c.Name == "Link"
            or c.Name == "AccelTarget"
            or c.Name == "Target"
            or c.Name == "MeshFlipbooks"
            or c.Name == "MeshFrames"
            or c.Name == "BeamFlipbooks"
            or c.Name == "ImageFlipbooks"
            or c.Name == "GraphBlender"
            or c:IsA("BasePart")
            or c:IsA("Script")
            or c:IsA("LocalScript")
        then
            c:Destroy()
        end
    end
    for a in pairs(t:GetAttributes()) do
        t:SetAttribute(a, nil)
    end
    if t:IsA("BasePart") then
        t.Anchored = true
        t.CanCollide = false
        t.CanQuery = false
        t.CanTouch = false
        t.CastShadow = false
        t.Massless = true
        t.Transparency = 1
        for _, c in ipairs(t:GetChildren()) do
            if c:IsA("Decal") or c:IsA("Texture") then
                c.Transparency = 1
            end
        end
    end
    t.Parent = parent
    -- Visual children are taken out with Parent = nil, not Destroy: Fix runs between
    -- waypoints. Transform moves the originals in instead (Part/Transform cloneWithout);
    -- kept alike by hand.
    if parent:IsA("BasePart") then
        parent.Transparency = 1
        for _, c in ipairs(parent:GetChildren()) do
            if c ~= t and (c:IsA("SpecialMesh") or c:IsA("Decal") or c:IsA("Texture")) then
                c.Parent = nil
            end
        end
    elseif parent:IsA("Light") then
        parent.Enabled = false
    end
    return true
end

-- Converts an item from any older format to the current one.
function Migrate.convert(item)
    local format = Migrate.detect(item)
    if not format or format == "new" then
        return false
    end
    local isPreQwinkle = (format == "old_old")
    -- An item in an older format may lack the Transformed attribute.
    if not item:GetAttribute("Transformed") then
        item:SetAttribute("Transformed", true)
    end

    local ok, err = pcall(function()
        if format == "old_baked" or (format == "old_old" and item:GetAttribute("IsBaked")) then
            local baked = item:FindFirstChild("BakedFactors")
            if not baked then
                error("Missing BakedFactors")
            end
            if item:IsA("Light") then
                Convert.convertBakedPointLight(item, baked)
            elseif item:IsA("Beam") then
                Convert.convertBakedBeam(item, baked, Migrate._migrateGraphBlender)
            else
                Convert.convertBakedPart(item, baked)
            end
        else
            local factors = item:FindFirstChild("Factors")
            if not factors then
                error("Missing Factors")
            end
            if item:IsA("Light") then
                Convert.convertUnbakedPointLight(item, factors)
            elseif item:IsA("Beam") then
                Convert.convertUnbakedBeam(item, factors, Migrate._migrateGraphBlender)
            else
                Convert.convertUnbakedPart(item, factors)
            end
        end
    end)

    if not ok then
        warn("Part-Icles [Migrate]: Failed to convert " .. item:GetFullName() .. ": " .. tostring(err))
        return false
    end

    if isPreQwinkle then
        Convert.convertPhysics(item)
    end
    -- AFTER conversion, so it does not make duplicate flipbook folders.
    Migrate._fixStructure(item)
    Migrate._ensureRenderTemplate(item, item)
    -- LightInfluence 0 on source and RenderTemplate, as Transform sets on new Beams.
    if item:IsA("Beam") then
        if item.LightInfluence ~= 0 then
            item.LightInfluence = 0
        end
        local rt = item:FindFirstChild("RenderTemplate")
        if rt and rt:IsA("Beam") and rt.LightInfluence ~= 0 then
            rt.LightInfluence = 0
        end
    end
    -- As Migrate.fix does, so old attribute swaps (VelocityVectored -> DirMode) land now.
    Migrate._fillConfigDefaults(item)
    Migrate.Natives.migrate(item)
    item:SetAttribute("Qwinkle", true)
    return true
end

-- Every service's items with issues.
function Migrate.scanAll()
    local fixItems, migrateItems = {}, {}
    -- Lighting holds transformed Atmosphere / Blur / Bloom / CC, StarterGui the
    -- ImageLabels; StarterPack and ReplicatedFirst hold stashed templates.
    for _, service in ipairs({
        workspace,
        game:GetService("ReplicatedStorage"),
        game:GetService("ServerStorage"),
        game:GetService("Lighting"),
        game:GetService("StarterGui"),
        game:GetService("StarterPack"),
        game:GetService("ReplicatedFirst")
    }) do
        -- Yields every 500 descendants so a big place does not stall the editor during
        -- Scan.
        local count = 0
        for _, obj in ipairs(service:GetDescendants()) do
            count = count + 1
            if count % 500 == 0 then
                task.wait()
            end
            if
                not obj:GetAttribute("Transformed")
                and not obj:FindFirstChild("Factors")
                and not obj:FindFirstChild("BakedFactors")
            then
                continue
            end
            local issues = Migrate.getIssues(obj)
            if #issues > 0 then
                print("Part-Icles [Scan]: " .. obj:GetFullName() .. "   -   " .. table.concat(issues, ", "))
                local fmt = Migrate.detect(obj)
                if fmt == "old_unbaked" or fmt == "old_baked" or fmt == "old_old" then
                    table.insert(migrateItems, obj)
                else
                    table.insert(fixItems, obj)
                end
            end
        end
    end
    return fixItems, migrateItems
end

-- Structural fixes for an item already in the current format.
function Migrate.fix(item)
    if item:GetAttribute("IsReactor") == true then
        return false
    end
    local fmt = Migrate.detect(item)
    if not fmt and not item:GetAttribute("Transformed") then
        return false
    end
    if not item:GetAttribute("Transformed") then
        item:SetAttribute("Transformed", true)
    end
    local updated = Migrate._fixStructure(item)
    if item:IsA("Beam") then
        if item.LightInfluence ~= 0 then
            item.LightInfluence = 0
            updated = true
        end
        local rt = item:FindFirstChild("RenderTemplate")
        if rt and rt:IsA("Beam") and rt.LightInfluence ~= 0 then
            rt.LightInfluence = 0
            updated = true
        end
        local gb = item:FindFirstChild("GraphBlender")
        if gb then
            if Migrate._migrateGraphBlender(gb) then
                updated = true
            end
        else
            gb = Instance.new("Folder")
            gb.Name = "GraphBlender"
            local s1 = Instance.new("Configuration")
            s1.Name = "1"
            s1:SetAttribute("Time", 0)
            s1:SetAttribute("Transparency", NumberSequence.new(0))
            s1:SetAttribute("Color", ColorSequence.new(Color3.new(1, 1, 1)))
            s1:SetAttribute("_AutoTime", true)
            s1.Parent = gb
            gb.Parent = item
            updated = true
        end
    end
    if Migrate._ensureRenderTemplate(item, item) then
        updated = true
    end
    if not item:IsA("Trail") and not item:FindFirstChild(TypeRegistry.CONFIG_NAME) then
        local config = Instance.new("Configuration")
        config.Name = TypeRegistry.CONFIG_NAME
        config.Parent = item
        updated = true
    end
    if Migrate._fillConfigDefaults(item) then
        updated = true
    end
    if Migrate.DecalLayers.migrate(item) then
        updated = true
    end
    if Migrate.Drag.migrate(item) then
        updated = true
    end
    if Migrate.Natives.migrate(item) then
        updated = true
    end
    -- Writes back a cleaned AxisLinks topology: the runtime drops chains and cycles as it
    -- reads, but the raw *LinkedTo attributes stay until written, and the panel shows
    -- them.
    local cfg = TypeRegistry.getConfig(item)
    if cfg then
        local axisGroups = {
            { "SizeX", "SizeY", "SizeZ" },
            { "RotX", "RotY", "RotZ" },
            { "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            { "PosX", "PosY", "PosZ" }
        }
        for _, axes in ipairs(axisGroups) do
            local raw = {}
            local hasAny = false
            for _, axis in ipairs(axes) do
                local v = cfg:GetAttribute(axis .. "LinkedTo")
                if v ~= nil then
                    hasAny = true
                end
                raw[axis] = v
            end
            if hasAny then
                local cleaned = AxisLinks.sanitize(raw)
                for _, axis in ipairs(axes) do
                    local newVal = cleaned[axis] or ""
                    if cfg:GetAttribute(axis .. "LinkedTo") ~= newVal then
                        cfg:SetAttribute(axis .. "LinkedTo", newVal)
                        updated = true
                    end
                end
            end
        end
    end
    -- Repairs the Events tree (malformed children, default attributes, cached
    -- _CompiledEventModule copies, an empty folder). Looked up under pcall, so a build
    -- without Part/EventsSchema still runs.
    local _partFolder = script.Parent and script.Parent:FindFirstChild("Part")
    local _esModule = _partFolder and _partFolder:FindFirstChild("EventsSchema")
    local ok, EventsSchema = false, nil
    if _esModule then
        ok, EventsSchema = pcall(require, _esModule)
    end
    if ok and EventsSchema and EventsSchema.sanitize then
        if EventsSchema.sanitize(item) then
            updated = true
        end
    end
    return updated
end

return Migrate
