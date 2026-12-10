--[[
    Part-Icles EmitModel Mixin
    Injects EmitModel, EmitModelAnimate onto Particle.
    Models are cloned as whole units, positioned via :PivotTo(), scaled via :ScaleTo().
    Child PE sizes are snapshot at emit time and scaled per-frame.
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local ParticlesMod = require(script.Parent.Particles)
local Constants = require(script.Parent.PartConstants)
local DirectionVectors = Constants.DirectionVectors

return function(Particle)
    function Particle:EmitModel(model, link)
        local data = self:GetData(model)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end

        -- STEP 1: Pivot CFrame (no shape offset for Models)
        local unrotatedCF = model:GetPivot()
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local rawWorldDirection = unrotatedCF[dirInfo.vector] * dirInfo.multiplier

        local initialCF = unrotatedCF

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

        -- STEP 5: Generate seeds
        local seeds = {
            RotSpeedX = GraphMod.GenerateSeed(data.RotSpeedX),
            RotSpeedY = GraphMod.GenerateSeed(data.RotSpeedY),
            RotSpeedZ = GraphMod.GenerateSeed(data.RotSpeedZ),
            Speed = GraphMod.GenerateSeed(data.Speed),
            Scale = GraphMod.GenerateSeed(data.Scale)
        }

        -- STEP 6: InvertMotion pre-simulation (reuse PreSimulateForward — works with
        -- CFrames generically)
        local invertMotion = data.InvertMotion
        local simLocalCFrames = nil

        if invertMotion then
            simLocalCFrames = self:PreSimulateForward(data, seeds, initialCF, baseDirection, spreadRotation, link, Time)
        end

        -- STEP 7: Spawn visual
        local visualModel = data.RenderTemplate:Clone()
        local parentCF_now = link and (data.LinkMode == "Follow" and CFrame.new(link.Position) or link.CFrame)
            or CFrame.new()
        local localCF

        if invertMotion and simLocalCFrames then
            local endLocalCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
            localCF = endLocalCF
            visualModel:PivotTo(parentCF_now * localCF)
        else
            localCF = link and parentCF_now:ToObjectSpace(initialCF) or initialCF
            visualModel:PivotTo(parentCF_now * localCF)
        end

        -- PE snapshot: capture original sizes of all child ParticleEmitters
        local peSnapshots = {}
        for _, desc in visualModel:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                peSnapshots[desc] = desc.Size
            end
        end

        local pData = {
            Type = "Model",
            VisualPart = visualModel,
            Link = link,
            LinkMode = data.LinkMode,

            Clock = self:GetClock(),
            StartTime = self:GetTime(),
            TotalKeyFrames = math.max(1, data.TotalKeyFrames),
            CurrentStep = 0,
            AccumulatedDT = 0,
            LifeTime = Time,
            PartLife = data.PartLife,
            CurrentPosition = visualModel:GetPivot().Position,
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

            PESnapshots = peSnapshots,

            Graphs = {
                RotSpeedX = data.RotSpeedX,
                RotSpeedY = data.RotSpeedY,
                RotSpeedZ = data.RotSpeedZ,
                Speed = data.Speed,
                Scale = data.Scale
            },
            Seeds = seeds
        }

        -- 1-Frame Pop Prevention: apply initial Scale
        local startScale = GraphMod.QueryPointsWithTime(0, pData.Graphs.Scale, pData.Seeds.Scale)
        visualModel:ScaleTo(startScale)
        for pe, origSize in pairs(peSnapshots) do
            if pe.Parent then
                pe.Size = GraphMod.ScaleSequence(origSize, startScale)
            end
        end

        -- Parent to EmitParent or default folder
        visualModel.Parent = data.EmitParent or self:GetFolder()

        -- Disable child PEs, then enable layered emission
        for _, desc in visualModel:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                desc.Enabled = false
            end
        end
        for _, child in visualModel:GetChildren() do
            if child:IsA("Attachment") then
                ParticlesMod.EnableEmitChildrenAndRepeatForAttachments(child, pData.Clock)
            end
            ParticlesMod.EnableEmitSingle(child, pData.Clock)
        end

        self:Register(pData)

        -- Nested Part-Icles
        for _, child in visualModel:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualModel.PrimaryPart or visualModel)
            end
        end
    end

    function Particle:EmitModelAnimate(model, link)
        local data = self:GetData(model)
        if not data or not data.RenderTemplate then
            return
        end
        link = link or data.Link

        local Time = RangeMod.RandomValueFromRange(data.Lifetime)
        if Time <= 0 then
            Time = 0.001
        end
        local animateLoop = model:GetAttribute("AnimateLoop") or false

        local visualModel = data.RenderTemplate -- NOT a clone
        local initialWorldCF = visualModel:GetPivot()

        -- STEP 1: Pivot CFrame (no shape offset)
        local unrotatedCF = model:GetPivot()
        local dirInfo = DirectionVectors[data.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local rawWorldDirection = unrotatedCF[dirInfo.vector] * dirInfo.multiplier

        local initialCF = unrotatedCF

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
            RotSpeedX = GraphMod.GenerateSeed(data.RotSpeedX),
            RotSpeedY = GraphMod.GenerateSeed(data.RotSpeedY),
            RotSpeedZ = GraphMod.GenerateSeed(data.RotSpeedZ),
            Speed = GraphMod.GenerateSeed(data.Speed),
            Scale = GraphMod.GenerateSeed(data.Scale)
        }

        -- STEP 6: InvertMotion pre-simulation
        local invertMotion = data.InvertMotion
        local simLocalCFrames = nil
        if invertMotion then
            simLocalCFrames = self:PreSimulateForward(data, seeds, initialCF, baseDirection, spreadRotation, link, Time)
        end

        -- STEP 7: Position
        local parentCF_now = link and (data.LinkMode == "Follow" and CFrame.new(link.Position) or link.CFrame)
            or CFrame.new()
        local localCF
        if invertMotion and simLocalCFrames then
            local endLocalCF = simLocalCFrames[data.TotalKeyFrames] or simLocalCFrames[0]
            localCF = endLocalCF
        else
            localCF = link and parentCF_now:ToObjectSpace(initialCF) or initialCF
        end
        visualModel:PivotTo(parentCF_now * localCF)

        -- PE snapshot
        local peSnapshots = {}
        for _, desc in visualModel:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                peSnapshots[desc] = desc.Size
            end
        end

        local pData = {
            Type = "Model",
            VisualPart = visualModel,
            Link = link,
            LinkMode = data.LinkMode,

            Clock = self:GetClock(),
            StartTime = self:GetTime(),
            TotalKeyFrames = math.max(1, data.TotalKeyFrames),
            CurrentStep = 0,
            AccumulatedDT = 0,
            LifeTime = Time,
            PartLife = 0,
            CurrentPosition = visualModel:GetPivot().Position,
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

            PESnapshots = peSnapshots,

            Graphs = {
                RotSpeedX = data.RotSpeedX,
                RotSpeedY = data.RotSpeedY,
                RotSpeedZ = data.RotSpeedZ,
                Speed = data.Speed,
                Scale = data.Scale
            },
            Seeds = seeds,

            -- Animate-specific
            IsAnimate = true,
            AnimateLoop = animateLoop,
            AnimateItem = model,
            InitialWorldCF = initialWorldCF,
            InitialLocalCF = localCF
        }

        -- 1-Frame Pop Prevention
        local startScale = GraphMod.QueryPointsWithTime(0, pData.Graphs.Scale, pData.Seeds.Scale)
        visualModel:ScaleTo(startScale)
        for pe, origSize in pairs(peSnapshots) do
            if pe.Parent then
                pe.Size = GraphMod.ScaleSequence(origSize, startScale)
            end
        end

        -- Enable child PEs/Trails
        for _, desc in visualModel:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                desc.Enabled = false
            end
        end
        for _, child in visualModel:GetChildren() do
            if child:IsA("Attachment") then
                ParticlesMod.EnableEmitChildrenAndRepeatForAttachments(child, pData.Clock)
            end
            ParticlesMod.EnableEmitSingle(child, pData.Clock)
        end

        self:Register(pData)
        self.ActiveAnimates[model] = pData

        -- Nested Part-Icles
        for _, child in visualModel:GetChildren() do
            if child:GetAttribute("Transformed") then
                self:EnableEmit(child, visualModel.PrimaryPart or visualModel)
            end
        end
    end
end
