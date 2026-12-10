--[[
written and planned by @QwinkleTee

]]

local GraphMod = require(script.Graph)
local RangeMod = require(script.Range)
local ParticlesMod = require(script.Particles)
local MeshFlipMod = require(script.Flipbook)
local pluginscript = script.Parent.Parent
local RunService = game:GetService("RunService")
local Particle = {}
Particle.Beam = {} -- uh dont mind me! teehee fr
Particle.EnabledParts = {}
local Beam = Particle.Beam

local DirectionVectors = {
    [Enum.NormalId.Top] = { vector = "UpVector", multiplier = 1 },
    [Enum.NormalId.Bottom] = { vector = "UpVector", multiplier = -1 },
    [Enum.NormalId.Front] = { vector = "LookVector", multiplier = 1 },
    [Enum.NormalId.Back] = { vector = "LookVector", multiplier = -1 },
    [Enum.NormalId.Left] = { vector = "RightVector", multiplier = -1 },
    [Enum.NormalId.Right] = { vector = "RightVector", multiplier = 1 }
}

local WorldDirections = {
    [Enum.NormalId.Top] = Vector3.new(0, 1, 0),
    [Enum.NormalId.Bottom] = Vector3.new(0, -1, 0),
    [Enum.NormalId.Front] = Vector3.new(0, 0, -1),
    [Enum.NormalId.Back] = Vector3.new(0, 0, 1),
    [Enum.NormalId.Left] = Vector3.new(-1, 0, 0),
    [Enum.NormalId.Right] = Vector3.new(1, 0, 0)
}

function Particle:GetFolder()
    local emissionfolder
    if workspace.Terrain:FindFirstChild("EmittedPartsUsingPart_icle") then
        emissionfolder = workspace.Terrain["EmittedPartsUsingPart_icle"]
    else
        emissionfolder = Instance.new("Folder")
        emissionfolder.Name = "EmittedPartsUsingPart_icle"
        emissionfolder.Parent = workspace.Terrain
    end
    return emissionfolder
end

function Beam:Emit(beam: Instance)
    if beam:IsA("Beam") and beam:GetAttribute("Transformed") then
        local Factors = beam:FindFirstChild("Factors") :: Folder
        if not Factors then
            return
        end

        -- Helper function to check if a NumberSequence is a static value or a graph
        local function isStatic(sequence)
            return not sequence or #sequence.Keypoints <= 1
        end

        -- Helper function to get the value from a static NumberSequence
        local function getStaticValue(sequence, defaultValue)
            if not sequence or #sequence.Keypoints == 0 then
                return defaultValue
            else
                return sequence.Keypoints[1].Value
            end
        end

        -- Setup Folders and Main Properties
        local emissionfolder
        if workspace.Terrain:FindFirstChild("EmittedPartsUsingPart_icle") then
            emissionfolder = workspace.Terrain["EmittedPartsUsingPart_icle"]
        else
            emissionfolder = Instance.new("Folder")
            emissionfolder.Name = "EmittedPartsUsingPart_icle"
            emissionfolder.Parent = workspace.Terrain
        end

        local Properties = Factors:FindFirstChild("Properties") :: Folder
        local GraphBlender = Factors:FindFirstChild("GraphBlender") :: Folder
        local KeyFrames = Factors:FindFirstChild("TotalKeyFrames") :: NumberValue
        local LifeTime = Factors:FindFirstChild("LifeTime") :: ParticleEmitter

        beam = beam:Clone()

        -- =================================================================
        -- NEW: Property Analysis and Separation Stage
        -- =================================================================

        -- Table of all NumberSequence-based properties to check
        local propertyObjects = {
            Brightness = Properties:FindFirstChild("Brightness"),
            CurveSize0 = Properties:FindFirstChild("CurveSize0"),
            CurveSize1 = Properties:FindFirstChild("CurveSize1"),
            Width0 = Properties:FindFirstChild("Width0"),
            Width1 = Properties:FindFirstChild("Width1"),
            LightEmission = Properties:FindFirstChild("LightEmission"),
            Segments = Properties:FindFirstChild("Segments"),
            TextureLength = Properties:FindFirstChild("TextureLength"),
            TextureSpeed = Properties:FindFirstChild("TextureSpeed")
        }

        local animatedProperties = {} -- Will hold graphs that need animating

        -- print("--- Analyzing Beam Properties ---")

        for name, object in pairs(propertyObjects) do
            if object then
                --  check the .Size property as that's what's typically used
                local sequence = object.Size

                if isStatic(sequence) then
                    -- This is a STATIC property, set it once and forget it.
                    local value = getStaticValue(sequence, beam[name]) -- Use beam's current value as default
                    -- print(name .. " is static. Setting value to: " .. tostring(value))
                    beam[name] = value
                    print(name, ": is now", beam[name], "or", value)
                else
                    -- This is an ANIMATED property, prepare it for the loop. print(name
                    -- .. " is a graph. Preparing for animation.")
                    local seeds = GraphMod.GenerateSeeds(sequence, 20)
                    animatedProperties[name] = {
                        Sequence = sequence,
                        Seed = seeds[math.random(1, 20)]
                    }
                end
            end
        end

        -- print("--- Analysis Complete ---")

        -- The Color and Transparency blending is always considered animated.
        local ColorGraphs = GraphBlender:FindFirstChild("ColorGraphs") :: Folder
        local TransparencyGraphs = GraphBlender:FindFirstChild("TransparencyGraphs") :: Folder

        local Time = RangeMod.RandomValueFromRange(LifeTime.Lifetime)

        -- (Your existing logic for handling graph durations remains the same)
        local ColorKgs, TransparencyKgs = {}, {}
        for _, v in pairs(TransparencyGraphs:GetChildren()) do
            table.insert(TransparencyKgs, v)
        end
        for _, v in pairs(ColorGraphs:GetChildren()) do
            table.insert(ColorKgs, v)
        end
        table.sort(TransparencyKgs, function(a, b)
            return a.Name < b.Name
        end)
        table.sort(ColorKgs, function(a, b)
            return a.Name < b.Name
        end)
        -- (Duration scaling logic would go here if needed)

        local currentcolorindex = 1
        local currentcolorgraph = ColorKgs[currentcolorindex]
        local currentTransparencyIndex = 1
        local currentTransparencygraph = TransparencyKgs[currentTransparencyIndex]

        beam.Enabled = true
        beam.Parent = emissionfolder

        -- =================================================================
        -- NEW: Optimized Animation Loop
        -- =================================================================

        task.spawn(function()
            local startTime = tick()
            local currentStep = 0
            local totalSteps = 100

            local colorBlendStartTime = 0
            local transparencyBlendStartTime = 0

            if KeyFrames and KeyFrames.Value > 0 then
                totalSteps = KeyFrames.Value
            end

            local connection
            connection = RunService.Heartbeat:Connect(function()
                local elapsedTime = tick() - startTime
                local i = elapsedTime / Time

                if i > 1 or not beam.Parent then
                    connection:Disconnect()
                    if beam and beam.Parent then
                        beam:Destroy()
                    end
                    return
                end

                local targetStep = math.floor(i * totalSteps)
                if targetStep > currentStep then
                    currentStep = targetStep
                    i = currentStep / totalSteps

                    -- Update Color and Transparency (always animated)
                    if currentTransparencygraph and currentTransparencygraph.DurationOfBlend then
                        local durationTransparency = currentTransparencygraph.DurationOfBlend.Value
                        if elapsedTime > transparencyBlendStartTime + durationTransparency then
                            if TransparencyKgs[currentTransparencyIndex + 1] then
                                transparencyBlendStartTime += durationTransparency
                                currentTransparencyIndex += 1
                                currentTransparencygraph = TransparencyKgs[currentTransparencyIndex]
                            end
                        end

                        local durationColor = currentcolorgraph.DurationOfBlend.Value
                        if elapsedTime > colorBlendStartTime + durationColor then
                            if ColorKgs[currentcolorindex + 1] then
                                colorBlendStartTime += durationColor
                                currentcolorindex += 1
                                currentcolorgraph = ColorKgs[currentcolorindex]
                            end
                        end

                        local TransparencyBlendGraph = currentTransparencygraph.Transparency.Transparency
                        local TransparencySpeedGraph = currentTransparencygraph.BlendSpeed.Transparency
                        beam.Transparency = GraphMod.BlendGraphWithTime(
                            beam.Transparency,
                            TransparencyBlendGraph,
                            TransparencySpeedGraph,
                            i
                        )

                        local colorBlendGraph = currentcolorgraph.Color.Color
                        local colorSpeedGraph = currentcolorgraph.BlendSpeed.Transparency
                        beam.Color = GraphMod.BlendColorGraphWithTime(beam.Color, colorBlendGraph, colorSpeedGraph, i)
                    end

                    -- NEW: Only update the animated properties inside the loop
                    for name, data in pairs(animatedProperties) do
                        local value = GraphMod.QueryPointsWithTime(i, data.Sequence, data.Seed)
                        beam[name] = value
                    end
                end
            end)
        end)
    end
end
-- use graphs in beam to play the thing within it

function Particle:Transform(part: Instance)
    if part:IsA("Beam") then
        local PartLayout = pluginscript.Layouts.Beam.Factors:Clone()
        PartLayout.Parent = part
        part:SetAttribute("Transformed", true)
        part:SetAttribute("EmitCount", 1)
        part:SetAttribute("EmitDuration", 0)
        part:SetAttribute("EmitDelay", 0)
        part:SetAttribute("IsEmitter", true)
    elseif part:IsA("Part") or part:IsA("MeshPart") then
        local PartLayout = pluginscript.Layouts.Part.Factors:Clone()
        PartLayout.Parent = part
        part:SetAttribute("Transformed", true)
        part:SetAttribute("EmitCount", 0)
        part:SetAttribute("EmitDuration", 0)
        part:SetAttribute("EmitDelay", 0)
        part:SetAttribute("IsEmitter", true)
    end
end
function Particle:Emit(part: Part) -- assume the part has the layout in it, IT DOES NOT CLONE THE PART ANYMORE! YOU HAVE TO USE ENABLE EMIT FOR THAT
    if part:FindFirstChild("Factors") then
        if part:FindFirstChildOfClass("SpecialMesh") and part:FindFirstChildOfClass("Decal") then
            -- local emissionfolder if
            -- workspace.Terrain:FindFirstChild('EmittedPartsUsingPart_icle') then
            -- emissionfolder = workspace.Terrain["EmittedPartsUsingPart_icle"] else
            -- emissionfolder = Instance.new('Folder') emissionfolder.Name =
            -- "EmittedPartsUsingPart_icle" emissionfolder.Parent = workspace.Terrain end

            local Factors = part:FindFirstChild("Factors") :: Folder
            local KeyFrames = Factors:FindFirstChild("TotalKeyFrames")
            local FlipbookFolder = Factors:FindFirstChild("MeshFlipbooks")
            local particle = Factors:FindFirstChild("Main") :: ParticleEmitter
            local VelocityVectored = Factors:FindFirstChild("VelocityVectored") :: BoolValue

            local Brightness = Factors:FindFirstChild("Main") :: ParticleEmitter

            local Size = Factors:FindFirstChild("Size") :: Folder
            local SizeX = Size:FindFirstChild("X") :: ParticleEmitter
            local SizeY = Size:FindFirstChild("Y") :: ParticleEmitter
            local SizeZ = Size:FindFirstChild("Z") :: ParticleEmitter

            local Rotation = Factors:FindFirstChild("Rotation") :: Folder
            local RotationX = Rotation:FindFirstChild("X") :: ParticleEmitter
            local RotationY = Rotation:FindFirstChild("Y") :: ParticleEmitter
            local RotationZ = Rotation:FindFirstChild("Z") :: ParticleEmitter

            local RotationSpeed = Factors:FindFirstChild("RotationSpeed") :: Folder
            local RotationSpeedX = RotationSpeed:FindFirstChild("X") :: ParticleEmitter
            local RotationSpeedY = RotationSpeed:FindFirstChild("Y") :: ParticleEmitter
            local RotationSpeedZ = RotationSpeed:FindFirstChild("Z") :: ParticleEmitter

            local Speed = Factors:FindFirstChild("Main") :: ParticleEmitter

            local BrightnessSeeds = GraphMod.GenerateSeeds(Brightness.Size, 20)

            local SizeXSeeds = GraphMod.GenerateSeeds(SizeX.Size, 20)
            local SizeYSeeds = GraphMod.GenerateSeeds(SizeY.Size, 20)
            local SizeZSeeds = GraphMod.GenerateSeeds(SizeZ.Size, 20)

            local RotationSpeedXSeeds = GraphMod.GenerateSeeds(RotationSpeedX.Squash, 20)
            local RotationSpeedYSeeds = GraphMod.GenerateSeeds(RotationSpeedY.Squash, 20)
            local RotationSpeedZSeeds = GraphMod.GenerateSeeds(RotationSpeedZ.Squash, 20)

            local SpeedSeeds = GraphMod.GenerateSeeds(Speed.Squash, 20)

            local transparencySeeds = GraphMod.GenerateSeeds(particle.Transparency, 20)

            local seedIndex = math.random(1, 20)

            local chosenBrightnessSeed = BrightnessSeeds[seedIndex]

            local chosenSizeXSeed = SizeXSeeds[seedIndex]
            local chosenSizeYSeed = SizeYSeeds[seedIndex]
            local chosenSizeZSeed = SizeZSeeds[seedIndex]

            local chosenRotSpeedXSeed = RotationSpeedXSeeds[seedIndex]
            local chosenRotSpeedYSeed = RotationSpeedYSeeds[seedIndex]
            local chosenRotSpeedZSeed = RotationSpeedZSeeds[seedIndex]

            local chosenSpeedSeed = SpeedSeeds[seedIndex]

            local chosenTransparencySeed = transparencySeeds[seedIndex]

            local Time = RangeMod.RandomValueFromRange(particle.Lifetime)
            local RX = RangeMod.RandomValueFromRange(RotationX.Rotation)
            local RY = RangeMod.RandomValueFromRange(RotationY.Rotation)
            local RZ = RangeMod.RandomValueFromRange(RotationZ.Rotation)
            -- if Isparent == true then part = part:Clone() :: Part part.Parent =
            -- emissionfolder end
            part.Locked = true
            part:SetAttribute("IsEmitter", false)
            for i, v in part:GetDescendants() do
                if v:IsA("ParticleEmitter") then
                    v.Enabled = false
                end
            end
            for i, v in part:GetChildren() do
                if v:IsA("Attachment") then
                    ParticlesMod.EnableEmitChildrenAndRepeatForAttachments(v)
                end
                if v:IsA("ParticleEmitter") then
                    ParticlesMod.EnableEmitSingle(v)
                end
            end
            local Decal = part:FindFirstChildOfClass("Decal") :: Decal

            -- Emits Flipbook if any
            MeshFlipMod.Flip(particle, FlipbookFolder, Decal, Time)

            local SpecialMesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh

            part.CFrame = part.CFrame * CFrame.Angles(math.rad(RX), math.rad(RY), math.rad(RZ))

            local currentPosition = part.Position
            local emissionDirection = particle.EmissionDirection
            -- Convert EmissionDirection enum to Vector3
            local baseDirection
            if VelocityVectored.Value == false then
                baseDirection = WorldDirections[emissionDirection]
            else
                local dirinfo = DirectionVectors[emissionDirection] or DirectionVectors[Enum.NormalId.Top]
                baseDirection = part.CFrame[dirinfo.vector] * dirinfo.multiplier
            end

            local spreadAngle = particle.SpreadAngle
            local randomX = 0
            local randomY = 0
            if spreadAngle.X > 0 or spreadAngle.Y > 0 then
                randomX = (math.random() * 2 - 1) * spreadAngle.X
                randomY = (math.random() * 2 - 1) * spreadAngle.Y
                local cf = CFrame.lookAt(Vector3.new(), baseDirection)
                cf = cf * CFrame.Angles(randomX, randomY, 0)
                baseDirection = cf.LookVector
            end
            local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)

            local initialSpeed = GraphMod.QueryPointsWithTime(0.1, Speed.Squash, chosenSpeedSeed)
            local velocity = baseDirection * initialSpeed -- Initial velocity
            local accelerationVector = particle.Acceleration -- Vector3 from the layout

            task.spawn(function()
                local startTime = tick()
                local currentStep = 0
                local totalSteps = 100
                if KeyFrames and KeyFrames.Value then
                    if KeyFrames.Value > 0 then
                        totalSteps = KeyFrames.Value
                    end
                end
                local connection
                connection = RunService.Heartbeat:Connect(function(dt)
                    local elapsedTime = tick() - startTime
                    local i = elapsedTime / Time -- This gives  the 0-1 progress value

                    if i >= 1 or currentStep >= totalSteps then
                        local partlife = Factors:FindFirstChild("PartLife")
                        if partlife ~= nil then
                            task.delay(Factors.PartLife.Value or 0, function()
                                part:Destroy()
                            end)
                        else
                            part:Destroy()
                        end
                        connection:Disconnect()
                        return
                    end

                    local targetStep = math.floor(i * totalSteps)
                    if targetStep > currentStep then
                        currentStep = targetStep
                        task.spawn(function()
                            local brightness = GraphMod.QueryPointsWithTime(i, Brightness.Size, chosenBrightnessSeed)
                            local sizex = GraphMod.QueryPointsWithTime(i, SizeX.Size, chosenSizeXSeed)
                            local sizey = GraphMod.QueryPointsWithTime(i, SizeY.Size, chosenSizeYSeed)
                            local sizez = GraphMod.QueryPointsWithTime(i, SizeZ.Size, chosenSizeZSeed)
                            local RotSpeedx =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedX.Squash, chosenRotSpeedXSeed)
                            local RotSpeedy =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedY.Squash, chosenRotSpeedYSeed)
                            local RotSpeedz =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedZ.Squash, chosenRotSpeedZSeed)
                            local MeshSpeed = GraphMod.QueryPointsWithTime(i, Speed.Squash, chosenSpeedSeed)
                            local transparency =
                                GraphMod.QueryPointsWithTime(i, particle.Transparency, chosenTransparencySeed)
                            local color = GraphMod.QueryColorPointWithTime(i, particle.Color) :: Color3

                            local currentTime = i * Time
                            -- Calculate time since last frame
                            local deltaTime = Time / totalSteps

                            -- Calculate base velocity from speed curve and emission
                            -- direction
                            local baseVelocity = baseDirection * MeshSpeed

                            -- Add acceleration effect (accumulates over time)
                            local accelerationOffset = accelerationVector * currentTime

                            -- Apply drag to the speed component
                            local draggedSpeed = MeshSpeed * math.exp(-particle.Drag * currentTime)

                            -- Final position calculation
                            local newPosition = currentPosition
                                + (baseDirection * draggedSpeed * Time / 10)
                                + (accelerationOffset * Time / 10)

                            SpecialMesh.Scale = Vector3.new(sizex, sizey, sizez)
                            part.Position = newPosition
                            currentPosition = part.Position
                            local rotationCFrame = CFrame.Angles(
                                math.rad(RotSpeedx * 2 * math.pi * dt),
                                math.rad(RotSpeedy * 2 * math.pi * dt),
                                math.rad(RotSpeedz * 2 * math.pi * dt)
                            )
                            part.CFrame = part.CFrame * rotationCFrame
                            Decal.Transparency = transparency
                            Decal.Color3 = Color3.fromRGB(
                                color.R * 255 * brightness,
                                color.G * 255 * brightness,
                                color.B * 255 * brightness
                            )
                            if VelocityVectored.Value == true then
                                local rotatedCF = part.CFrame * spreadRotation
                                local dirInfo = DirectionVectors[emissionDirection]
                                    or DirectionVectors[Enum.NormalId.Top]
                                baseDirection = rotatedCF[dirInfo.vector] * dirInfo.multiplier
                            end
                        end)
                    end
                end)
            end)
        else
            -- local emissionfolder if
            -- workspace.Terrain:FindFirstChild('EmittedPartsUsingPart_icle') then
            -- emissionfolder = workspace.Terrain["EmittedPartsUsingPart_icle"] else
            -- emissionfolder = Instance.new('Folder') emissionfolder.Name =
            -- "EmittedPartsUsingPart_icle" emissionfolder.Parent = workspace.Terrain end

            local Factors = part:FindFirstChild("Factors") :: Folder
            local KeyFrames = Factors:FindFirstChild("TotalKeyFrames")
            local particle = Factors:FindFirstChild("Main") :: ParticleEmitter
            local Decal = part:FindFirstChildOfClass("Decal") :: Decal
            local SpecialMesh = part:FindFirstChildOfClass("SpecialMesh") :: SpecialMesh
            local VelocityVectored = Factors:FindFirstChild("VelocityVectored") :: BoolValue

            local Size = Factors:FindFirstChild("Size") :: Folder
            local SizeX = Size:FindFirstChild("X") :: ParticleEmitter
            local SizeY = Size:FindFirstChild("Y") :: ParticleEmitter
            local SizeZ = Size:FindFirstChild("Z") :: ParticleEmitter

            local Rotation = Factors:FindFirstChild("Rotation") :: Folder
            local RotationX = Rotation:FindFirstChild("X") :: ParticleEmitter
            local RotationY = Rotation:FindFirstChild("Y") :: ParticleEmitter
            local RotationZ = Rotation:FindFirstChild("Z") :: ParticleEmitter

            local RotationSpeed = Factors:FindFirstChild("RotationSpeed") :: Folder
            local RotationSpeedX = RotationSpeed:FindFirstChild("X") :: ParticleEmitter
            local RotationSpeedY = RotationSpeed:FindFirstChild("Y") :: ParticleEmitter
            local RotationSpeedZ = RotationSpeed:FindFirstChild("Z") :: ParticleEmitter

            local Speed = Factors:FindFirstChild("Main") :: ParticleEmitter

            local SizeXSeeds = GraphMod.GenerateSeeds(SizeX.Size, 20)
            local SizeYSeeds = GraphMod.GenerateSeeds(SizeY.Size, 20)
            local SizeZSeeds = GraphMod.GenerateSeeds(SizeZ.Size, 20)

            local RotationSpeedXSeeds = GraphMod.GenerateSeeds(RotationSpeedX.Squash, 20)
            local RotationSpeedYSeeds = GraphMod.GenerateSeeds(RotationSpeedY.Squash, 20)
            local RotationSpeedZSeeds = GraphMod.GenerateSeeds(RotationSpeedZ.Squash, 20)

            local SpeedSeeds = GraphMod.GenerateSeeds(Speed.Squash, 20)

            local transparencySeeds = GraphMod.GenerateSeeds(particle.Transparency, 20)

            local seedIndex = math.random(1, 20)
            local chosenSizeXSeed = SizeXSeeds[seedIndex]
            local chosenSizeYSeed = SizeYSeeds[seedIndex]
            local chosenSizeZSeed = SizeZSeeds[seedIndex]

            local chosenRotSpeedXSeed = RotationSpeedXSeeds[seedIndex]
            local chosenRotSpeedYSeed = RotationSpeedYSeeds[seedIndex]
            local chosenRotSpeedZSeed = RotationSpeedZSeeds[seedIndex]

            local chosenSpeedSeed = SpeedSeeds[seedIndex]

            local chosenTransparencySeed = transparencySeeds[seedIndex]

            local Time = RangeMod.RandomValueFromRange(particle.Lifetime)
            local RX = RangeMod.RandomValueFromRange(RotationX.Rotation)
            local RY = RangeMod.RandomValueFromRange(RotationY.Rotation)
            local RZ = RangeMod.RandomValueFromRange(RotationZ.Rotation)
            -- if Isparent == true then part = part:Clone() :: Part part.Parent =
            -- emissionfolder

            -- end
            part.Locked = true

            part:SetAttribute("IsEmitter", false)
            part.Anchored = true
            for i, v in part:GetDescendants() do
                if v:IsA("ParticleEmitter") then
                    v.Enabled = false
                end
            end
            for i, v in part:GetChildren() do
                if v:IsA("Attachment") then
                    ParticlesMod.EnableEmitChildrenAndRepeatForAttachments(v)
                end
                if v:IsA("ParticleEmitter") then
                    ParticlesMod.EnableEmitSingle(v)
                end
            end
            part.CFrame = part.CFrame * CFrame.Angles(math.rad(RX), math.rad(RY), math.rad(RZ))
            local currentPosition = part.Position
            local emissionDirection = particle.EmissionDirection
            -- Convert EmissionDirection enum to Vector3
            local baseDirection
            if VelocityVectored.Value == false then
                baseDirection = WorldDirections[emissionDirection]
            else
                local dirInfo = DirectionVectors[emissionDirection] or DirectionVectors[Enum.NormalId.Top]
                baseDirection = part.CFrame[dirInfo.vector] * dirInfo.multiplier
            end

            local spreadAngle = particle.SpreadAngle
            local randomX = 0
            local randomY = 0
            if spreadAngle.X > 0 or spreadAngle.Y > 0 then
                randomX = (math.random() * 2 - 1) * spreadAngle.X
                randomY = (math.random() * 2 - 1) * spreadAngle.Y
                local cf = CFrame.lookAt(Vector3.new(), baseDirection)
                cf = cf * CFrame.Angles(randomX, randomY, 0)
                baseDirection = cf.LookVector
            end
            local spreadRotation = CFrame.Angles(math.rad(randomX), math.rad(randomY), 0)

            local initialSpeed = GraphMod.QueryPointsWithTime(0, Speed.Squash, chosenSpeedSeed)
            local velocity = baseDirection * initialSpeed -- Initial velocity
            local accelerationVector = particle.Acceleration -- Vector3 from the layout

            task.spawn(function()
                local startTime = tick()
                local currentStep = 0
                local totalSteps = 100 -- Since using 0.05 increments (1/0.05 = 20)
                if KeyFrames and KeyFrames.Value then
                    if KeyFrames.Value > 0 then
                        totalSteps = KeyFrames.Value
                    end
                end
                local connection
                connection = RunService.Heartbeat:Connect(function(dt)
                    local elapsedTime = tick() - startTime
                    local i = elapsedTime / Time -- This gives the 0-1 progress value

                    if i >= 1 or currentStep >= totalSteps then
                        local partlife = Factors:FindFirstChild("PartLife")
                        if partlife then
                            task.delay(Factors.PartLife.Value or 0, function()
                                part:Destroy()
                            end)
                        else
                            part:Destroy()
                        end
                        connection:Disconnect()
                        return
                    end

                    -- Only update every Time/20 seconds to match 0.05 step timing
                    local targetStep = math.floor(i * totalSteps)
                    if targetStep > currentStep then
                        currentStep = targetStep
                        i = currentStep / totalSteps -- Convert back to 0-1 range in 0.05 increments

                        task.spawn(function()
                            local sizex = GraphMod.QueryPointsWithTime(i, SizeX.Size, chosenSizeXSeed)
                            local sizey = GraphMod.QueryPointsWithTime(i, SizeY.Size, chosenSizeYSeed)
                            local sizez = GraphMod.QueryPointsWithTime(i, SizeZ.Size, chosenSizeZSeed)
                            local RotSpeedx =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedX.Squash, chosenRotSpeedXSeed)
                            local RotSpeedy =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedY.Squash, chosenRotSpeedYSeed)
                            local RotSpeedz =
                                GraphMod.QueryPointsWithTime(i, RotationSpeedZ.Squash, chosenRotSpeedZSeed)
                            local MeshSpeed = GraphMod.QueryPointsWithTime(i, Speed.Squash, chosenSpeedSeed)
                            local transparency =
                                GraphMod.QueryPointsWithTime(i, particle.Transparency, chosenTransparencySeed)
                            local color = GraphMod.QueryColorPointWithTime(i, particle.Color)

                            local currentTime = i * Time
                            -- Calculate time since last frame
                            local deltaTime = Time / totalSteps

                            -- Update velocity with acceleration (gravity/wind effect)
                            -- Calculate base velocity from speed curve and emission
                            -- direction
                            local baseVelocity = baseDirection * MeshSpeed

                            -- Add acceleration effect (accumulates over time)
                            local accelerationOffset = accelerationVector * currentTime

                            -- Apply drag to the speed component
                            local draggedSpeed = MeshSpeed * math.exp(-particle.Drag * currentTime)

                            -- Final position calculation
                            local newPosition = currentPosition
                                + (baseDirection * draggedSpeed * Time / 10)
                                + (accelerationOffset * Time / 10)

                            part.Size = Vector3.new(sizex, sizey, sizez)
                            part.Position = newPosition
                            currentPosition = part.Position
                            local rotationCFrame = CFrame.Angles(
                                math.rad(RotSpeedx * 2 * math.pi * dt),
                                math.rad(RotSpeedy * 2 * math.pi * dt),
                                math.rad(RotSpeedz * 2 * math.pi * dt)
                            )
                            part.CFrame = part.CFrame * rotationCFrame
                            part.Transparency = transparency
                            part.Color = color
                            if VelocityVectored.Value == true then
                                local rotatedCF = part.CFrame * spreadRotation
                                local dirInfo = DirectionVectors[emissionDirection]
                                    or DirectionVectors[Enum.NormalId.Top]
                                baseDirection = rotatedCF[dirInfo.vector] * dirInfo.multiplier
                            end
                        end)
                    end
                end)
            end)
        end
    end
end
function Particle:Enable(part: Part)
    if part:FindFirstChild("Factors") then
        local Factors = part:FindFirstChild("Factors") :: Folder
        local particle = Factors:FindFirstChild("Main") :: ParticleEmitter
        local Enabled = Factors:FindFirstChild("Enabled") :: BoolValue
        local EWRTE = Factors:FindFirstChild("EnableWithRespectToEnable") :: BoolValue

        local Folder = Particle:GetFolder()
        if self.EnabledParts[part] then
            task.cancel(self.EnabledParts[part])
            self.EnabledParts[part] = nil
        end
        self.EnabledParts[part] = task.spawn(function()
            if EWRTE and EWRTE.Value == true then
                while Enabled.Value == true do
                    part = part:Clone()
                    part.Parent = Folder
                    self:Emit(part)
                    task.wait(1 / particle.Rate)
                end
            else
                while Enabled.Value == true do
                    local clone = part:Clone()
                    clone.Parent = Folder
                    self:Emit(clone)
                    task.wait(1 / particle.Rate)
                end
            end
        end)
    else
        warn(part.Name .. "- is not Transformed")
    end
end

function Particle:EnableEmit(part) -- does a proper emission, based on emit count, delay and duration. part will be cloned within it
    local Factors = part:FindFirstChild("Factors")
    if Factors then
        local noOFemits = part:GetAttribute("EmitCount") or 0
        local emitDelay = part:GetAttribute("EmitDelay") or 0
        local emitDuration = part:GetAttribute("EmitDuration") or 0
        local EnabledProperty = Factors:FindFirstChild("Enabled")
        local Folder = self:GetFolder()
        local Cloned = {}
        for i = 1, noOFemits do
            local p = part:Clone()
            p.Parent = Folder
            Cloned[i] = p
        end
        task.delay(emitDelay, function()
            for i, v in Cloned do
                self:Emit(v)
            end
            if emitDuration > 0 then
                EnabledProperty.Value = true
                self:Enable(part)
                task.wait(emitDuration)
                EnabledProperty.Value = false
            end
        end)
    end
end

function Particle:_emitAny(obj: Instance)
    if not obj:GetAttribute("Transformed") then
        return
    end
    if obj:IsA("Beam") then
        if obj:GetAttribute("EmitDelay") then
            task.delay(obj:GetAttribute("EmitDelay"), function()
                Beam:Emit(obj)
            end)
        end
    else
        self:EnableEmit(obj)
    end
end

function Particle:AbsoluteEmit(Object: Instance)
    -- handle the object itself
    self:_emitAny(Object)

    -- handle all transformed descendants
    for _, descendant in Object:GetDescendants() do
        self:_emitAny(descendant)
    end
    for _, children in Object:GetChildren() do
        if not children:GetAttribute("Transformed") then
            ParticlesMod.EnableEmit(children)
        end
    end
end

return Particle
