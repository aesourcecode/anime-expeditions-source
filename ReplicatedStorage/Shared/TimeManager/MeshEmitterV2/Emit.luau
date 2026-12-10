--[[
    Part-Icles Emit Mixin
    Injects EmitPart, EmitAttachment, EmitBeam onto Particle.
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local ParticlesMod = require(script.Parent.Particles)
local MeshFlipMod = require(script.Parent.Flipbook)
local Constants = require(script.Parent.PartConstants)
local DirectionVectors = Constants.DirectionVectors
local shapeFunctions = Constants.shapeFunctions

return function(Particle)
    function Particle:EmitPart(part, link)
        local data = self:GetData(part)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end

        -- STEP 1: Shape offset
        local unrotatedCF = part.CFrame
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local rawWorldDirection = unrotatedCF[dirInfo.vector] * dirInfo.multiplier

        local shapeFunc = shapeFunctions[data.ParticleData.Shape]
        local localOffset = Vector3.new()
        local localRotation = CFrame.new()

        if shapeFunc and data.ParticleData.ShapeInOut == Enum.ParticleEmitterShapeInOut.InAndOut then
            localOffset, localRotation = shapeFunc(part, data.ParticleData)
        end

        local initialCF = unrotatedCF
        if
            typeof(localRotation) == "CFrame"
            and data.ParticleData.ShapeStyle == Enum.ParticleEmitterShapeStyle.Surface
        then
            local rx, ry, rz = initialCF:ToEulerAnglesXYZ()
            initialCF = CFrame.new((initialCF * CFrame.new(localOffset)).Position)
                * localRotation
                * CFrame.Angles(rx, ry, rz)
        else
            initialCF = CFrame.new((initialCF * CFrame.new(localOffset)).Position) * initialCF.Rotation
        end

        -- STEP 2: Initial rotation
        local RX = RangeMod.RandomValueFromRange(data.RotX)
        local RY = RangeMod.RandomValueFromRange(data.RotY)
        local RZ = RangeMod.RandomValueFromRange(data.RotZ)
        initialCF = initialCF * CFrame.Angles(math.rad(RX), math.rad(RY), math.rad(RZ))

        -- STEP 3: Base direction
        local baseDirection
        if data.VelocityVectored then
            baseDirection = initialCF[dirInfo.vector] * dirInfo.multiplier
        else
            baseDirection = rawWorldDirection
        end

        -- STEP 4: Spread
        local randomX, randomY = 0, 0
        if data.ParticleData.SpreadAngle.X > 0 or data.ParticleData.SpreadAngle.Y > 0 then
            randomX = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.X
            randomY = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.Y
        end
        local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)

        local cf = CFrame.lookAt(Vector3.new(), baseDirection)
        cf = cf * spreadRotation
        baseDirection = cf.LookVector

        -- STEP 5: Generate seeds (needed before pre-sim)
        local seeds = {
            SizeX = GraphMod.GenerateSeed(data.SizeX),
            SizeY = GraphMod.GenerateSeed(data.SizeY),
            SizeZ = GraphMod.GenerateSeed(data.SizeZ),
            RotSpeedX = GraphMod.GenerateSeed(data.RotSpeedX),
            RotSpeedY = GraphMod.GenerateSeed(data.RotSpeedY),
            RotSpeedZ = GraphMod.GenerateSeed(data.RotSpeedZ),
            Speed = GraphMod.GenerateSeed(data.Speed),
            Brightness = GraphMod.GenerateSeed(data.Brightness),
            Transparency = GraphMod.GenerateSeed(data.Transparency)
        }

        -- STEP 6: InvertMotion pre-simulation
        local invertMotion = data.InvertMotion
        local simLocalCFrames = nil

        if invertMotion then
            simLocalCFrames = self:PreSimulateForward(data, seeds, initialCF, baseDirection, spreadRotation, link, Time)
        end

        -- STEP 7: Spawn visual
        local visualPart = data.RenderTemplate:Clone()
        local parentCF_now = link and (data.LinkMode == "Follow" and CFrame.new(link.Position) or link.CFrame)
            or CFrame.new()
        local localCF

        if invertMotion and simLocalCFrames then
            -- Place at the endpoint (last step of forward sim)
            local endLocalCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
            localCF = endLocalCF
            visualPart.CFrame = parentCF_now * localCF
        else
            localCF = link and parentCF_now:ToObjectSpace(initialCF) or initialCF
            visualPart.CFrame = parentCF_now * localCF
        end

        local pData = {
            Type = "Part",
            VisualPart = visualPart,
            Link = link,
            LinkMode = data.LinkMode,
            SpecialMesh = visualPart:FindFirstChildOfClass("SpecialMesh"),
            Decal = visualPart:FindFirstChildOfClass("Decal"),

            Clock = self:GetClock(),
            StartTime = self:GetTime(),
            TotalKeyFrames = math.max(1, data.TotalKeyFrames),
            CurrentStep = 0,
            AccumulatedDT = 0,
            LifeTime = Time,
            PartLife = data.PartLife,
            CurrentPosition = visualPart.Position,
            LocalCF = localCF,

            BaseDirection = baseDirection,
            EmissionDirection = data.EmissionDirection,
            SpreadRotation = spreadRotation,
            Acceleration = data.ParticleData.Acceleration,
            Drag = data.ParticleData.Drag,
            VelocityVectored = data.VelocityVectored,

            InvertMotion = invertMotion,
            SimLocalCFrames = simLocalCFrames,

            RotMode = data.RotMode or "OverLife",
            AccRotX = 0,
            AccRotY = 0,
            AccRotZ = 0,

            -- Optimization flags (pre-computed at emit, never re-checked)
            NeedsFullIteration = data.VelocityVectored,
            NeedsRotAccum = (data.RotMode == "Speed") and not data.VelocityVectored,
            HasDrag = data.ParticleData.Drag ~= 0,
            HasAccel = data.ParticleData.Acceleration.Magnitude > 0,
            HasDecal = visualPart:FindFirstChildOfClass("Decal") ~= nil,

            Graphs = {
                SizeX = data.SizeX,
                SizeY = data.SizeY,
                SizeZ = data.SizeZ,
                RotSpeedX = data.RotSpeedX,
                RotSpeedY = data.RotSpeedY,
                RotSpeedZ = data.RotSpeedZ,
                Speed = data.Speed,
                Brightness = data.Brightness,
                Transparency = data.Transparency,
                Color = data.Color
            },

            Seeds = seeds
        }

        -- 1-Frame Pop Prevention: apply initial values before parenting
        local startSize = Vector3.new(
            GraphMod.QueryPointsWithTime(0, pData.Graphs.SizeX, pData.Seeds.SizeX),
            GraphMod.QueryPointsWithTime(0, pData.Graphs.SizeY, pData.Seeds.SizeY),
            GraphMod.QueryPointsWithTime(0, pData.Graphs.SizeZ, pData.Seeds.SizeZ)
        )
        local startTrans = GraphMod.QueryPointsWithTime(0, pData.Graphs.Transparency, pData.Seeds.Transparency)
        local startColor = GraphMod.QueryColorPointWithTime(0, pData.Graphs.Color)
        local startBright = GraphMod.QueryPointsWithTime(0, pData.Graphs.Brightness, pData.Seeds.Brightness)

        if pData.SpecialMesh then
            pData.SpecialMesh.Scale = startSize
        else
            pData.VisualPart.Size = startSize
        end

        if pData.Decal then
            pData.Decal.Transparency = startTrans
            pData.Decal.Color3 = Color3.fromRGB(
                startColor.R * 255 * startBright,
                startColor.G * 255 * startBright,
                startColor.B * 255 * startBright
            )
        else
            pData.VisualPart.Transparency = startTrans
            pData.VisualPart.Color = startColor
        end

        -- Parent to EmitParent or default folder
        visualPart.Parent = data.EmitParent or self:GetFolder()

        for _, desc in visualPart:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                desc.Enabled = false
            end
        end
        for _, child in visualPart:GetChildren() do
            if child:IsA("Attachment") then
                ParticlesMod.EnableEmitChildrenAndRepeatForAttachments(child, pData.Clock)
            end
            ParticlesMod.EnableEmitSingle(child, pData.Clock)
        end

        self:Register(pData)

        -- Flipbook (uses pre-sorted textures)
        if pData.Decal and data.CachedMeshTextures and #data.CachedMeshTextures > 0 then
            MeshFlipMod.Flip(data.ParticleData, data.CachedMeshTextures, pData.Decal, Time, pData.Clock)
        end

        -- Nested Part-Icles
        for _, child in visualPart:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualPart)
            end
        end
    end

    function Particle:EmitAttachment(attachment, link)
        local data = self:GetData(attachment)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end

        -- Emission CFrame in local space (relative to parent BasePart)
        local localCF = attachment.CFrame
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local baseDirection = CFrame.new(Vector3.new(), localCF[dirInfo.vector] * dirInfo.multiplier).LookVector

        -- Initial rotation
        local RX = RangeMod.RandomValueFromRange(data.RotX)
        local RY = RangeMod.RandomValueFromRange(data.RotY)
        local RZ = RangeMod.RandomValueFromRange(data.RotZ)
        localCF = localCF * CFrame.Angles(math.rad(RX), math.rad(RY), math.rad(RZ))

        -- Spread
        local randomX, randomY = 0, 0
        if data.ParticleData.SpreadAngle.X > 0 or data.ParticleData.SpreadAngle.Y > 0 then
            randomX = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.X
            randomY = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.Y
        end
        local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)

        local cf = CFrame.lookAt(Vector3.new(), baseDirection)
        cf = cf * spreadRotation
        baseDirection = cf.LookVector

        -- Seeds
        local seeds = {
            Speed = GraphMod.GenerateSeed(data.Speed),
            RotSpeedX = GraphMod.GenerateSeed(data.RotSpeedX),
            RotSpeedY = GraphMod.GenerateSeed(data.RotSpeedY),
            RotSpeedZ = GraphMod.GenerateSeed(data.RotSpeedZ)
        }

        -- InvertMotion pre-simulation (local space)
        local invertMotion = data.InvertMotion
        local simLocalCFrames = nil

        if invertMotion then
            simLocalCFrames =
                self:PreSimulateAttachmentForward(data, seeds, localCF, baseDirection, spreadRotation, Time)
        end

        -- Spawn visual
        local visualAttachment = data.RenderTemplate:Clone()

        if invertMotion and simLocalCFrames then
            local endLocalCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
            localCF = endLocalCF
        end

        -- Determine actual parent and convert CFrame if EmitParent differs
        local actualParent = data.EmitParent or link or attachment.Parent
        local originalParent = attachment.Parent
        if actualParent and actualParent ~= originalParent then
            -- localCF is in originalParent's local space; convert to actualParent's space
            local worldCF = originalParent:IsA("BasePart") and (originalParent.CFrame * localCF) or localCF
            localCF = actualParent:IsA("BasePart") and actualParent.CFrame:ToObjectSpace(worldCF) or worldCF
        end

        visualAttachment.CFrame = localCF
        visualAttachment.Parent = actualParent

        local pData = {
            Type = "Attachment",
            VisualPart = visualAttachment,
            Link = link,
            LinkMode = data.LinkMode,

            Clock = self:GetClock(),
            StartTime = self:GetTime(),
            TotalKeyFrames = math.max(1, data.TotalKeyFrames),
            CurrentStep = 0,
            AccumulatedDT = 0,
            LifeTime = Time,
            PartLife = data.PartLife,
            LocalCF = localCF,

            BaseDirection = baseDirection,
            EmissionDirection = data.EmissionDirection,
            SpreadRotation = spreadRotation,
            Acceleration = data.ParticleData.Acceleration,
            Drag = data.ParticleData.Drag,
            VelocityVectored = data.VelocityVectored,

            InvertMotion = invertMotion,
            SimLocalCFrames = simLocalCFrames,

            RotMode = data.RotMode or "OverLife",
            AccRotX = 0,
            AccRotY = 0,
            AccRotZ = 0,

            -- Optimization flags
            NeedsFullIteration = data.VelocityVectored,
            NeedsRotAccum = (data.RotMode == "Speed") and not data.VelocityVectored,
            HasDrag = data.ParticleData.Drag ~= 0,
            HasAccel = data.ParticleData.Acceleration.Magnitude > 0,

            Graphs = {
                Speed = data.Speed,
                RotSpeedX = data.RotSpeedX,
                RotSpeedY = data.RotSpeedY,
                RotSpeedZ = data.RotSpeedZ
            },
            Seeds = seeds
        }

        self:Register(pData)

        -- Enable nested Part-Icles on children
        for _, child in visualAttachment:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualAttachment.Parent)
            end
        end
    end

    function Particle:EmitBeam(beam, link)
        local data = self:GetData(beam)
        if not data or not data.RenderTemplate then
            return
        end

        local visualBeam = data.RenderTemplate:Clone()
        visualBeam.Enabled = true
        visualBeam.Parent = data.EmitParent or self:GetFolder()

        -- Static vs animated beam properties
        local animatedProps = {}
        for name, sequence in pairs(data.BeamProps) do
            if sequence then
                if GraphMod.IsStatic(sequence) then
                    visualBeam[name] = GraphMod.GetStaticValue(sequence, visualBeam[name])
                else
                    animatedProps[name] = { Sequence = sequence, Seed = GraphMod.GenerateSeed(sequence) }
                end
            end
        end

        -- Collect graph blender states (new Time-based system)
        local transStates, colorStates = GraphMod.CollectGraphStates(data.GraphBlender)

        -- Pre-compute merged keypoint times for each adjacent pair (avoids per-frame
        -- allocation)
        local transMergedTimes = {}
        for idx = 1, #transStates - 1 do
            transMergedTimes[idx] = GraphMod.PrecomputeMergedTimes(transStates[idx].Graph, transStates[idx + 1].Graph)
        end
        local colorMergedTimes = {}
        for idx = 1, #colorStates - 1 do
            colorMergedTimes[idx] =
                GraphMod.PrecomputeMergedColorTimes(colorStates[idx].Graph, colorStates[idx + 1].Graph)
        end

        local safeLifeTime = RangeMod.RandomValueFromRange(data.Lifetime)
        if safeLifeTime <= 0 then
            safeLifeTime = 0.001
        end

        local pData = {
            Type = "Beam",
            VisualPart = visualBeam,
            Link = link,
            Clock = self:GetClock(),
            StartTime = self:GetTime(),
            TotalKeyFrames = math.max(1, data.TotalKeyFrames),
            CurrentStep = 0,
            LifeTime = safeLifeTime,
            PartLife = 0,

            AnimatedProps = animatedProps,

            -- New graph blender state
            TransStates = transStates,
            ColorStates = colorStates,
            TransMergedTimes = transMergedTimes,
            ColorMergedTimes = colorMergedTimes
        }

        self:Register(pData)

        -- Flipbook (uses pre-sorted textures)
        if data.CachedBeamTextures and #data.CachedBeamTextures > 0 and data.FlipbookParticle then
            MeshFlipMod.FlipBeam(data.FlipbookParticle, data.CachedBeamTextures, visualBeam, safeLifeTime, pData.Clock)
        end
    end
end
