--[[
    Part-Icles EmitAnimate Mixin
    Injects EmitPartAnimate, EmitAttachmentAnimate, EmitBeamAnimate onto Particle.
    Animate mode: uses the RenderTemplate directly (no clone), resets on death instead of destroying.
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local ParticlesMod = require(script.Parent.Particles)
local Constants = require(script.Parent.PartConstants)
local DirectionVectors = Constants.DirectionVectors
local shapeFunctions = Constants.shapeFunctions

return function(Particle)
    function Particle:EmitPartAnimate(part, link)
        local data = self:GetData(part)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end
        local animateLoop = part:GetAttribute("AnimateLoop") or false

        local visualPart = data.RenderTemplate -- NOT a clone
        local initialWorldCF = visualPart.CFrame

        -- STEP 1: Shape offset (same as EmitPart)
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

        -- STEP 5: Seeds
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

        -- STEP 7: Position (same math as EmitPart, but no reparent)
        local parentCF_now = link and (data.LinkMode == "Follow" and CFrame.new(link.Position) or link.CFrame)
            or CFrame.new()
        local localCF
        if invertMotion and simLocalCFrames then
            local endLocalCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
            localCF = endLocalCF
        else
            localCF = link and parentCF_now:ToObjectSpace(initialCF) or initialCF
        end
        visualPart.CFrame = parentCF_now * localCF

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
            PartLife = 0,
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
            Seeds = seeds,

            -- Animate-specific
            IsAnimate = true,
            AnimateLoop = animateLoop,
            AnimateItem = part,
            InitialWorldCF = initialWorldCF,
            InitialLocalCF = localCF
        }

        -- 1-Frame Pop Prevention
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

        -- Enable child PEs/Trails (same layering as EmitPart)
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
        self.ActiveAnimates[part] = pData

        -- Nested Part-Icles
        for _, child in visualPart:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualPart)
            end
        end
    end

    function Particle:EmitAttachmentAnimate(attachment, link)
        local data = self:GetData(attachment)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end
        local animateLoop = attachment:GetAttribute("AnimateLoop") or false

        local visualAttachment = data.RenderTemplate -- NOT a clone
        local initialWorldCF = visualAttachment.CFrame

        -- Direction + rotation + spread (same as EmitAttachment)
        local localCF = attachment.CFrame
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local baseDirection = CFrame.new(Vector3.new(), localCF[dirInfo.vector] * dirInfo.multiplier).LookVector

        local RX = RangeMod.RandomValueFromRange(data.RotX)
        local RY = RangeMod.RandomValueFromRange(data.RotY)
        local RZ = RangeMod.RandomValueFromRange(data.RotZ)
        localCF = localCF * CFrame.Angles(math.rad(RX), math.rad(RY), math.rad(RZ))

        local randomX, randomY = 0, 0
        if data.ParticleData.SpreadAngle.X > 0 or data.ParticleData.SpreadAngle.Y > 0 then
            randomX = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.X
            randomY = (math.random() * 2 - 1) * data.ParticleData.SpreadAngle.Y
        end
        local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)
        local cf = CFrame.lookAt(Vector3.new(), baseDirection)
        cf = cf * spreadRotation
        baseDirection = cf.LookVector

        local seeds = {
            Speed = GraphMod.GenerateSeed(data.Speed),
            RotSpeedX = GraphMod.GenerateSeed(data.RotSpeedX),
            RotSpeedY = GraphMod.GenerateSeed(data.RotSpeedY),
            RotSpeedZ = GraphMod.GenerateSeed(data.RotSpeedZ)
        }

        local invertMotion = data.InvertMotion
        local simLocalCFrames = nil
        if invertMotion then
            simLocalCFrames =
                self:PreSimulateAttachmentForward(data, seeds, localCF, baseDirection, spreadRotation, Time)
        end

        if invertMotion and simLocalCFrames then
            localCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
        end

        visualAttachment.CFrame = localCF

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
            PartLife = 0,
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
            Seeds = seeds,
            -- Animate-specific
            IsAnimate = true,
            AnimateLoop = animateLoop,
            AnimateItem = attachment,
            InitialWorldCF = initialWorldCF,
            InitialLocalCF = localCF
        }

        self:Register(pData)
        self.ActiveAnimates[attachment] = pData

        -- Nested Part-Icles
        for _, child in visualAttachment:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualAttachment.Parent)
            end
        end
    end

    function Particle:EmitBeamAnimate(beam, link)
        local data = self:GetData(beam)
        if not data or not data.RenderTemplate then
            return
        end

        local animateLoop = beam:GetAttribute("AnimateLoop") or false
        local visualBeam = data.RenderTemplate -- NOT a clone
        visualBeam.Enabled = true

        -- Static vs animated beam properties (same as EmitBeam)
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

        local transStates, colorStates = GraphMod.CollectGraphStates(data.GraphBlender)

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
            TransStates = transStates,
            ColorStates = colorStates,
            TransMergedTimes = transMergedTimes,
            ColorMergedTimes = colorMergedTimes,
            -- Animate-specific
            IsAnimate = true,
            AnimateLoop = animateLoop,
            AnimateItem = beam
        }

        self:Register(pData)
        self.ActiveAnimates[beam] = pData
    end
end
