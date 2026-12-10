--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Converts the older saved formats (baked, unbaked, and the older physics units) to the current
    one. Called by Migrate.
]]

local TypeRegistry = require(script.Parent.Parent.Part.TypeRegistry)

local Convert = {}

local function scaleSequence(seq, factor)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return seq
    end
    local kps = seq.Keypoints
    local new = {}
    for _, kp in ipairs(kps) do
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, kp.Value * factor, kp.Envelope * math.abs(factor)))
    end
    return NumberSequence.new(new)
end

-- Copies a BakedFactors config's attributes into a new config. A value missing under its
-- prefixed name (attrName) is read under the plain property name, as older saves stored
-- it.
local function _convertBakedGeneric(item, baked, typeDef)
    local config = Instance.new("Configuration")
    config.Name = TypeRegistry.CONFIG_NAME

    for propName, propDef in pairs(typeDef.properties) do
        local attrName = TypeRegistry.getAttrName(typeDef, propName)
        local bakedAttrName = propDef.attrName or propName
        local raw = baked:GetAttribute(bakedAttrName)
        if raw == nil and bakedAttrName ~= propName then
            raw = baked:GetAttribute(propName)
        end
        if raw ~= nil then
            config:SetAttribute(attrName, raw)
        elseif not propDef.optional then
            if propDef.type == "enum" then
                config:SetAttribute(attrName, propDef.default.Name)
            else
                config:SetAttribute(attrName, propDef.default)
            end
        end
    end

    config.Parent = item
    -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
    baked.Parent = nil
    item:SetAttribute("IsBaked", nil)
    return config
end

function Convert.convertBakedPart(item, baked)
    _convertBakedGeneric(item, baked, TypeRegistry.Types.Part)
end

function Convert.convertBakedBeam(item, baked, migrateGraphBlender)
    _convertBakedGeneric(item, baked, TypeRegistry.Types.Beam)
    local gb = item:FindFirstChild("GraphBlender")
    if gb then
        migrateGraphBlender(gb)
    end
end

function Convert.convertBakedPointLight(item, baked)
    _convertBakedGeneric(item, baked, TypeRegistry.Types.PointLight)
end

-- Fills missing defaults on a new config; an optional property stays absent.
local function _fillDefaults(config, typeDef)
    for propName, propDef in pairs(typeDef.properties) do
        local attrName = TypeRegistry.getAttrName(typeDef, propName)
        if config:GetAttribute(attrName) == nil and not propDef.optional then
            if propDef.type == "enum" then
                config:SetAttribute(attrName, propDef.default.Name)
            else
                config:SetAttribute(attrName, propDef.default)
            end
        end
    end
end

function Convert.convertUnbakedPart(item, factors)
    local typeDef = TypeRegistry.Types.Part
    local config = Instance.new("Configuration")
    config.Name = TypeRegistry.CONFIG_NAME

    local main = factors:FindFirstChild("Main")
    local sz = factors:FindFirstChild("Size")
    local rot = factors:FindFirstChild("Rotation")
    local rs = factors:FindFirstChild("RotationSpeed")

    if main then
        config:SetAttribute("Brightness", main.Size)
        config:SetAttribute("Color", main.Color)
        config:SetAttribute("Transparency", main.Transparency)
        config:SetAttribute("Speed", main.Squash)
        config:SetAttribute("Lifetime", main.Lifetime)
        config:SetAttribute("Rate", main.Rate)
        config:SetAttribute("SpreadAngle", main.SpreadAngle)
        config:SetAttribute("Acceleration", main.Acceleration)
        config:SetAttribute("Drag", main.Drag)
        config:SetAttribute("Shape", main.Shape.Name)
        config:SetAttribute("ShapeInOut", main.ShapeInOut.Name)
        -- The native ShapeStyle Surface becomes LookAtInitially; surface spawning is
        -- ShapePartial's job here.
        config:SetAttribute("LookAtInitially", main.ShapeStyle == Enum.ParticleEmitterShapeStyle.Surface)
        config:SetAttribute("ShapePartial", main.ShapePartial)
        config:SetAttribute("EmissionDirection", main.EmissionDirection.Name)
        config:SetAttribute("FlipbookMode", main.FlipbookMode.Name)
        config:SetAttribute("FlipbookFramerate", main.FlipbookFramerate)
        config:SetAttribute("FlipbookStartRandom", main.FlipbookStartRandom)
    end

    if sz then
        if sz:FindFirstChild("X") then
            config:SetAttribute("SizeX", sz.X.Size)
        end
        if sz:FindFirstChild("Y") then
            config:SetAttribute("SizeY", sz.Y.Size)
        end
        if sz:FindFirstChild("Z") then
            config:SetAttribute("SizeZ", sz.Z.Size)
        end
    end

    if rot then
        if rot:FindFirstChild("X") then
            config:SetAttribute("RotX", rot.X.Rotation)
        end
        if rot:FindFirstChild("Y") then
            config:SetAttribute("RotY", rot.Y.Rotation)
        end
        if rot:FindFirstChild("Z") then
            config:SetAttribute("RotZ", rot.Z.Rotation)
        end
    end

    if rs then
        if rs:FindFirstChild("X") then
            config:SetAttribute("RotSpeedX", rs.X.Squash)
        end
        if rs:FindFirstChild("Y") then
            config:SetAttribute("RotSpeedY", rs.Y.Squash)
        end
        if rs:FindFirstChild("Z") then
            config:SetAttribute("RotSpeedZ", rs.Z.Squash)
        end
    end

    local vv = factors:FindFirstChild("VelocityVectored")
    local vvBool = vv and vv.Value or false
    config:SetAttribute("VelocityVectored", vvBool)
    -- VelocityVectored becomes DirMode: true -> "Local", false -> "RigidLocal".
    config:SetAttribute("DirMode", vvBool and "Local" or "RigidLocal")
    local im = factors:FindFirstChild("InvertMotion")
    config:SetAttribute("InvertMotion", im and im.Value or false)
    local en = factors:FindFirstChild("Enabled")
    config:SetAttribute("Enabled", en and en.Value or false)
    local tkf = factors:FindFirstChild("TotalKeyFrames")
    config:SetAttribute("TotalKeyFrames", tkf and tkf.Value or 100)
    local pl = factors:FindFirstChild("PartLife")
    config:SetAttribute("PartLife", pl and pl.Value or 0)
    config:SetAttribute("RotMode", factors:GetAttribute("RotMode") or "OverLife")

    local rt = factors:FindFirstChild("RenderTemplate")
    if rt then
        rt.Parent = item
    end
    local mf = factors:FindFirstChild("MeshFlipbooks")
    if mf then
        mf.Parent = item
    end

    _fillDefaults(config, typeDef)
    config.Parent = item
    factors.Parent = nil
    item:SetAttribute("IsBaked", nil)
end

function Convert.convertUnbakedBeam(item, factors, migrateGraphBlender)
    local typeDef = TypeRegistry.Types.Beam
    local config = Instance.new("Configuration")
    config.Name = TypeRegistry.CONFIG_NAME

    local lt = factors:FindFirstChild("LifeTime")
    if lt then
        config:SetAttribute("BeamLifetime", lt.Lifetime)
        config:SetAttribute("Rate", lt.Rate)
    end

    local tkf = factors:FindFirstChild("TotalKeyFrames")
    config:SetAttribute("TotalKeyFrames", tkf and tkf.Value or 100)
    local en = factors:FindFirstChild("Enabled")
    config:SetAttribute("Enabled", en and en.Value or false)

    local props = factors:FindFirstChild("Properties")
    if props then
        local propMap = {
            Brightness = "BeamBrightness",
            CurveSize0 = "CurveSize0",
            CurveSize1 = "CurveSize1",
            Width0 = "Width0",
            Width1 = "Width1",
            LightEmission = "LightEmission",
            Segments = "Segments",
            TextureLength = "TextureLength",
            TextureSpeed = "TextureSpeed"
        }
        for childName, attrName in pairs(propMap) do
            local obj = props:FindFirstChild(childName)
            if obj then
                config:SetAttribute(attrName, obj.Size)
            end
        end
    end

    local fb = factors:FindFirstChild("Flipbook")
    if fb then
        config:SetAttribute("BeamFlipbookMode", fb.FlipbookMode.Name)
        config:SetAttribute("BeamFlipbookFramerate", fb.FlipbookFramerate)
        config:SetAttribute("BeamFlipbookStartRandom", fb.FlipbookStartRandom)
    end

    local rt = factors:FindFirstChild("RenderTemplate")
    if rt then
        rt.Parent = item
    end
    local gb = factors:FindFirstChild("GraphBlender")
    if gb then
        local existingGb = item:FindFirstChild("GraphBlender")
        if existingGb then
            existingGb.Parent = nil
        end
        gb.Parent = item
        migrateGraphBlender(gb)
    end
    local bf = factors:FindFirstChild("BeamFlipbooks")
    if bf then
        bf.Parent = item
    end

    _fillDefaults(config, typeDef)
    config.Parent = item
    factors.Parent = nil
    item:SetAttribute("IsBaked", nil)
end

function Convert.convertUnbakedPointLight(item, factors)
    local typeDef = TypeRegistry.Types.PointLight
    local config = Instance.new("Configuration")
    config.Name = TypeRegistry.CONFIG_NAME

    local lt = factors:FindFirstChild("Lifetime")
    if lt then
        config:SetAttribute("Lifetime", lt.Lifetime)
        config:SetAttribute("Rate", lt.Rate)
    end

    local tkf = factors:FindFirstChild("TotalKeyFrames")
    config:SetAttribute("TotalKeyFrames", tkf and tkf.Value or 100)
    local en = factors:FindFirstChild("Enabled")
    config:SetAttribute("Enabled", en and en.Value or false)

    local range = factors:FindFirstChild("Range")
    if range then
        config:SetAttribute("PLRange", range.Size)
    end
    local brightness = factors:FindFirstChild("Brightness")
    if brightness then
        config:SetAttribute("PLBrightness", brightness.Size)
    end
    local color = factors:FindFirstChild("Color")
    if color then
        config:SetAttribute("PLColor", color.Color)
    end

    local rt = factors:FindFirstChild("RenderTemplate")
    if rt then
        rt.Parent = item
    end

    _fillDefaults(config, typeDef)
    config.Parent = item
    factors.Parent = nil
    item:SetAttribute("IsBaked", nil)
end

-- Older physics units: Speed x10, Drag / average life, Acceleration x 10 / average life.

function Convert.convertPhysics(item)
    local config = TypeRegistry.getConfig(item)
    if not config then
        return
    end
    if not item:IsA("BasePart") then
        return
    end

    local lifetime = config:GetAttribute("Lifetime")
    local avgLife = 1
    if lifetime and typeof(lifetime) == "NumberRange" then
        avgLife = (lifetime.Min + lifetime.Max) / 2
        if avgLife <= 0 then
            avgLife = 1
        end
    end

    local speedSeq = config:GetAttribute("Speed")
    if speedSeq and typeof(speedSeq) == "NumberSequence" then
        config:SetAttribute("Speed", scaleSequence(speedSeq, 10))
    end

    local drag = config:GetAttribute("Drag")
    if drag and type(drag) == "number" and drag ~= 0 then
        config:SetAttribute("Drag", drag / avgLife)
    end

    local accel = config:GetAttribute("Acceleration")
    if accel and typeof(accel) == "Vector3" and accel.Magnitude > 0 then
        config:SetAttribute("Acceleration", accel * (10 / avgLife))
    end
end

return Convert
