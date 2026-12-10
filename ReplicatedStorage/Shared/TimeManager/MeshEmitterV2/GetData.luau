--[[
    Part-Icles GetData Mixin
    Injects GetData onto Particle. Reads all properties into a data table for the emit/update pipeline.
]]

local MeshFlipMod = require(script.Parent.Flipbook)
local TypeRegistry = require(script.Parent.TypeRegistry)

return function(Particle)
    function Particle:GetData(item)
        local data = {}

        local config = TypeRegistry.getConfig(item)
        if not config then
            return nil
        end

        -- EmitParent lives directly on the item
        local ep = item:FindFirstChild("EmitParent")
        data.EmitParent = ep and ep:IsA("ObjectValue") and ep.Value or nil

        -- Link ObjectValue (weld emitted particles to another part's CFrame)
        local lk = item:FindFirstChild("Link")
        data.Link = lk and lk:IsA("ObjectValue") and lk.Value or nil
        data.LinkMode = item:GetAttribute("LinkMode") or "Weld"

        -- RenderTemplate is always a direct child in V4 format
        data.RenderTemplate = item:FindFirstChild("RenderTemplate")

        local tkf = config:GetAttribute("TotalKeyFrames") or 0
        data.TotalKeyFrames = tkf > 0 and tkf or 100

        -- Enabled: always on the Configuration
        data.CheckEnabled = function()
            return config.Parent ~= nil and config:GetAttribute("Enabled") == true
        end

        -- ===================== MODEL =====================
        if item:IsA("Model") then
            data.PartLife = config:GetAttribute("PartLife") or 0
            data.VelocityVectored = config:GetAttribute("VelocityVectored") or false
            data.InvertMotion = config:GetAttribute("InvertMotion") or false
            data.RotMode = config:GetAttribute("RotMode") or "OverLife"
            data.Lifetime = config:GetAttribute("Lifetime") or NumberRange.new(1)
            data.Rate = config:GetAttribute("Rate") or 10

            local emitDirName = config:GetAttribute("EmissionDirection")
            data.EmissionDirection = emitDirName and Enum.NormalId[emitDirName] or Enum.NormalId.Top

            data.ParticleData = {
                SpreadAngle = config:GetAttribute("SpreadAngle") or Vector2.new(0, 0),
                Acceleration = config:GetAttribute("Acceleration") or Vector3.new(0, 0, 0),
                Drag = config:GetAttribute("Drag") or 0
            }

            data.Speed = config:GetAttribute("Speed")
            data.Scale = config:GetAttribute("Scale")

            data.RotX = config:GetAttribute("RotX")
            data.RotY = config:GetAttribute("RotY")
            data.RotZ = config:GetAttribute("RotZ")

            data.RotSpeedX = config:GetAttribute("RotSpeedX")
            data.RotSpeedY = config:GetAttribute("RotSpeedY")
            data.RotSpeedZ = config:GetAttribute("RotSpeedZ")

            return data
        end

        -- ===================== POINTLIGHT =====================
        if item:IsA("PointLight") then
            data.PartLife = 0
            data.Lifetime = config:GetAttribute("Lifetime") or NumberRange.new(1)
            data.Rate = config:GetAttribute("Rate") or 10
            data.PLRange = config:GetAttribute("PLRange")
            data.PLBrightness = config:GetAttribute("PLBrightness")
            data.PLColor = config:GetAttribute("PLColor")
            return data
        end

        -- ===================== ATTACHMENT =====================
        if item:IsA("Attachment") then
            data.PartLife = config:GetAttribute("PartLife") or 0
            data.VelocityVectored = config:GetAttribute("VelocityVectored") or false
            data.InvertMotion = config:GetAttribute("InvertMotion") or false
            data.RotMode = config:GetAttribute("RotMode") or "OverLife"
            data.Lifetime = config:GetAttribute("Lifetime") or NumberRange.new(1)
            data.Rate = config:GetAttribute("Rate") or 10

            local emitDirName = config:GetAttribute("EmissionDirection")
            data.EmissionDirection = emitDirName and Enum.NormalId[emitDirName] or Enum.NormalId.Top

            data.ParticleData = {
                SpreadAngle = config:GetAttribute("SpreadAngle") or Vector2.new(0, 0),
                Acceleration = config:GetAttribute("Acceleration") or Vector3.new(0, 0, 0),
                Drag = config:GetAttribute("Drag") or 0
            }

            data.Speed = config:GetAttribute("Speed")

            data.RotX = config:GetAttribute("RotX")
            data.RotY = config:GetAttribute("RotY")
            data.RotZ = config:GetAttribute("RotZ")

            data.RotSpeedX = config:GetAttribute("RotSpeedX")
            data.RotSpeedY = config:GetAttribute("RotSpeedY")
            data.RotSpeedZ = config:GetAttribute("RotSpeedZ")

            return data
        end

        data.PartLife = config:GetAttribute("PartLife") or 0

        -- ===================== BEAM =====================
        if item:IsA("Beam") then
            data.GraphBlender = item:FindFirstChild("GraphBlender")
            data.Lifetime = config:GetAttribute("BeamLifetime") or NumberRange.new(1)
            data.Rate = config:GetAttribute("Rate") or 10

            -- Flipbook
            data.BeamFlipbooks = item:FindFirstChild("BeamFlipbooks")
            data.FlipbookParticle = {
                FlipbookMode = config:GetAttribute("BeamFlipbookMode")
                        and Enum.ParticleFlipbookMode[config:GetAttribute("BeamFlipbookMode")]
                    or nil,
                FlipbookFramerate = config:GetAttribute("BeamFlipbookFramerate") or nil,
                FlipbookStartRandom = config:GetAttribute("BeamFlipbookStartRandom") or false
            }

            if data.BeamFlipbooks then
                data.CachedBeamTextures = MeshFlipMod.GetSortedBeamTextures(data.BeamFlipbooks)
            end

            data.BeamProps = {
                Brightness = config:GetAttribute("BeamBrightness"),
                CurveSize0 = config:GetAttribute("CurveSize0"),
                CurveSize1 = config:GetAttribute("CurveSize1"),
                Width0 = config:GetAttribute("Width0"),
                Width1 = config:GetAttribute("Width1"),
                LightEmission = config:GetAttribute("LightEmission"),
                Segments = config:GetAttribute("Segments"),
                TextureLength = config:GetAttribute("TextureLength"),
                TextureSpeed = config:GetAttribute("TextureSpeed")
            }
            return data
        end

        -- ===================== PART =====================
        data.MeshFlipbooks = item:FindFirstChild("MeshFlipbooks")
        if data.MeshFlipbooks then
            data.CachedMeshTextures = MeshFlipMod.GetSortedTextures(data.MeshFlipbooks)
        end

        data.VelocityVectored = config:GetAttribute("VelocityVectored") or false
        data.InvertMotion = config:GetAttribute("InvertMotion") or false
        data.RotMode = config:GetAttribute("RotMode") or "OverLife"
        data.Lifetime = config:GetAttribute("Lifetime") or NumberRange.new(1)
        data.Rate = config:GetAttribute("Rate") or 10

        local shapeName = config:GetAttribute("Shape")
        local shapeInOutName = config:GetAttribute("ShapeInOut")
        local shapeStyleName = config:GetAttribute("ShapeStyle")
        local emitDirName = config:GetAttribute("EmissionDirection")

        data.Shape = shapeName and Enum.ParticleEmitterShape[shapeName] or Enum.ParticleEmitterShape.Box
        data.ShapeInOut = shapeInOutName and Enum.ParticleEmitterShapeInOut[shapeInOutName]
            or Enum.ParticleEmitterShapeInOut.Outward
        data.ShapeStyle = shapeStyleName and Enum.ParticleEmitterShapeStyle[shapeStyleName]
            or Enum.ParticleEmitterShapeStyle.Volume
        data.EmissionDirection = emitDirName and Enum.NormalId[emitDirName] or Enum.NormalId.Top

        data.ParticleData = {
            Shape = data.Shape,
            ShapeInOut = data.ShapeInOut,
            ShapeStyle = data.ShapeStyle,
            ShapePartial = config:GetAttribute("ShapePartial") or 0,
            EmissionDirection = data.EmissionDirection,
            SpreadAngle = config:GetAttribute("SpreadAngle") or Vector2.new(0, 0),
            Acceleration = config:GetAttribute("Acceleration") or Vector3.new(0, 0, 0),
            Drag = config:GetAttribute("Drag") or 0,
            FlipbookMode = config:GetAttribute("FlipbookMode")
                    and Enum.ParticleFlipbookMode[config:GetAttribute("FlipbookMode")]
                or nil,
            FlipbookFramerate = config:GetAttribute("FlipbookFramerate") or nil,
            FlipbookStartRandom = config:GetAttribute("FlipbookStartRandom") or false
        }

        data.Transparency = config:GetAttribute("Transparency")
        data.Color = config:GetAttribute("Color")
        data.Speed = config:GetAttribute("Speed")
        data.Brightness = config:GetAttribute("Brightness")

        data.SizeX = config:GetAttribute("SizeX")
        data.SizeY = config:GetAttribute("SizeY")
        data.SizeZ = config:GetAttribute("SizeZ")

        data.RotX = config:GetAttribute("RotX")
        data.RotY = config:GetAttribute("RotY")
        data.RotZ = config:GetAttribute("RotZ")

        data.RotSpeedX = config:GetAttribute("RotSpeedX")
        data.RotSpeedY = config:GetAttribute("RotSpeedY")
        data.RotSpeedZ = config:GetAttribute("RotSpeedZ")

        return data
    end
end
