-- Part-Icles Update Mixin: UpdatePart, UpdateBeam, UpdateAttachment
local GraphMod = require(script.Parent.Graph)
local Constants = require(script.Parent.PartConstants)
local DirectionVectors = Constants.DirectionVectors

local function getLinkCF(pData)
    local lk = pData.Link
    if not (lk and lk.Parent) then
        return CFrame.new(), false
    end
    if pData.LinkMode == "Follow" then
        return CFrame.new(lk.Position), false
    end
    return lk.CFrame, pData.LinkMode == "Weld"
end

return function(Particle)
    function Particle:UpdatePart(pData, dt, currentTime)
        local elapsedTime = currentTime - pData.StartTime
        local i = elapsedTime / pData.LifeTime

        -- Safety: EmitParent or folder may have been destroyed
        if i >= 1 or not pData.VisualPart or not pData.VisualPart.Parent then
            return true
        end
        if pData.TotalKeyFrames <= 0 then
            return true
        end

        pData.AccumulatedDT += dt
        local targetStep = math.floor(i * pData.TotalKeyFrames)

        if targetStep > pData.CurrentStep then
            local prevStep = pData.CurrentStep
            local stepsToProcess = targetStep - prevStep
            local perStepDT = pData.AccumulatedDT / stepsToProcess
            pData.AccumulatedDT = 0

            -- ---- POSITION: Inverted ----
            if pData.InvertMotion then
                pData.CurrentStep = targetStep
                local reverseStep = pData.TotalKeyFrames - targetStep
                local localCF = pData.SimLocalCFrames[reverseStep] or pData.SimLocalCFrames[0]
                local parentCF_now = getLinkCF(pData)
                pData.VisualPart.CFrame = parentCF_now * localCF
                pData.CurrentPosition = pData.VisualPart.Position

            -- ---- POSITION: Forward, FULL iteration (VelocityVectored — needs per-step
            -- CFrame for direction feedback) ----
            elseif pData.NeedsFullIteration then
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime

                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    local draggedSpeed = hasDrag and (speed * math.exp(-pData.Drag * elapsedSec)) or speed

                    local displacement
                    if hasAccel then
                        displacement = (pData.BaseDirection * draggedSpeed + pData.Acceleration * elapsedSec)
                            * perStepDT
                    else
                        displacement = pData.BaseDirection * (draggedSpeed * perStepDT)
                    end

                    local parentCF_now, useVOS = getLinkCF(pData)
                    local parentLocalDelta = useVOS and parentCF_now:VectorToObjectSpace(displacement) or displacement
                    pData.LocalCF = CFrame.new(parentLocalDelta) * pData.LocalCF

                    -- Rotation (VelocityVectored always uses OverLife since
                    -- NeedsFullIteration excludes Speed+noVV)
                    local rotSpeedX = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                    local rotSpeedY = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                    local rotSpeedZ = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)

                    local rotationCFrame
                    if pData.RotMode == "Speed" then
                        pData.AccRotX = pData.AccRotX + rotSpeedX * perStepDT
                        pData.AccRotY = pData.AccRotY + rotSpeedY * perStepDT
                        pData.AccRotZ = pData.AccRotZ + rotSpeedZ * perStepDT
                        rotationCFrame =
                            CFrame.Angles(math.rad(pData.AccRotX), math.rad(pData.AccRotY), math.rad(pData.AccRotZ))
                    else
                        rotationCFrame = CFrame.Angles(math.rad(rotSpeedX), math.rad(rotSpeedY), math.rad(rotSpeedZ))
                    end

                    pData.VisualPart.CFrame = (parentCF_now * pData.LocalCF) * rotationCFrame
                    pData.CurrentPosition = pData.VisualPart.Position

                    local rotatedCF = pData.VisualPart.CFrame * pData.SpreadRotation
                    local dirInfo = DirectionVectors[pData.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
                    pData.BaseDirection = rotatedCF[dirInfo.vector] * dirInfo.multiplier
                end
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, SPEED ROTATION path (constant direction,
            -- accumulated rotation, one CFrame) ----
            elseif pData.NeedsRotAccum then
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                local totalScalarDisp = 0
                local totalAccelTimeSum = 0

                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime
                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    if hasDrag then
                        speed = speed * math.exp(-pData.Drag * elapsedSec)
                    end
                    totalScalarDisp = totalScalarDisp + speed * perStepDT
                    if hasAccel then
                        totalAccelTimeSum = totalAccelTimeSum + elapsedSec * perStepDT
                    end

                    -- Accumulate rotation
                    local rotSpeedX = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                    local rotSpeedY = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                    local rotSpeedZ = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
                    pData.AccRotX = pData.AccRotX + rotSpeedX * perStepDT
                    pData.AccRotY = pData.AccRotY + rotSpeedY * perStepDT
                    pData.AccRotZ = pData.AccRotZ + rotSpeedZ * perStepDT
                end

                -- Single displacement vector
                local totalDisplacement = pData.BaseDirection * totalScalarDisp
                if hasAccel then
                    totalDisplacement = totalDisplacement + pData.Acceleration * totalAccelTimeSum
                end

                -- Single CFrame update with accumulated rotation
                local parentCF_now, useVOS = getLinkCF(pData)
                local parentLocalDelta = useVOS and parentCF_now:VectorToObjectSpace(totalDisplacement)
                    or totalDisplacement
                pData.LocalCF = CFrame.new(parentLocalDelta) * pData.LocalCF
                local rotationCFrame =
                    CFrame.Angles(math.rad(pData.AccRotX), math.rad(pData.AccRotY), math.rad(pData.AccRotZ))

                pData.VisualPart.CFrame = (parentCF_now * pData.LocalCF) * rotationCFrame
                pData.CurrentPosition = pData.VisualPart.Position
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, FAST path (constant direction, absolute rotation) ----
            else
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                local totalScalarDisp = 0
                local totalAccelTimeSum = 0

                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime
                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    if hasDrag then
                        speed = speed * math.exp(-pData.Drag * elapsedSec)
                    end
                    totalScalarDisp = totalScalarDisp + speed * perStepDT
                    if hasAccel then
                        totalAccelTimeSum = totalAccelTimeSum + elapsedSec * perStepDT
                    end
                end

                -- Single displacement vector
                local totalDisplacement = pData.BaseDirection * totalScalarDisp
                if hasAccel then
                    totalDisplacement = totalDisplacement + pData.Acceleration * totalAccelTimeSum
                end

                -- Single CFrame update
                local parentCF_now, useVOS = getLinkCF(pData)
                local parentLocalDelta = useVOS and parentCF_now:VectorToObjectSpace(totalDisplacement)
                    or totalDisplacement
                pData.LocalCF = CFrame.new(parentLocalDelta) * pData.LocalCF

                -- Rotation at final step only (absolute, not accumulated)
                local steppedI = targetStep / pData.TotalKeyFrames
                local rotX = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                local rotY = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                local rotZ = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
                local rotationCFrame = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))

                pData.VisualPart.CFrame = (parentCF_now * pData.LocalCF) * rotationCFrame
                pData.CurrentPosition = pData.VisualPart.Position
                pData.CurrentStep = targetStep
            end

            -- ---- SIZE (forward or inverted) ----
            local steppedI = targetStep / pData.TotalKeyFrames
            local sizex = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.SizeX, pData.Seeds.SizeX)
            local sizey = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.SizeY, pData.Seeds.SizeY)
            local sizez = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.SizeZ, pData.Seeds.SizeZ)
            if pData.SpecialMesh then
                pData.SpecialMesh.Scale = Vector3.new(sizex, sizey, sizez)
            else
                pData.VisualPart.Size = Vector3.new(sizex, sizey, sizez)
            end

            -- ---- VISUAL PROPERTIES ----
            local transparency =
                GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.Transparency, pData.Seeds.Transparency)

            if pData.HasDecal then
                local brightness =
                    GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.Brightness, pData.Seeds.Brightness)
                local color = GraphMod.QueryColorPointWithTime(steppedI, pData.Graphs.Color)
                pData.Decal.Transparency = transparency
                pData.Decal.Color3 =
                    Color3.fromRGB(color.R * 255 * brightness, color.G * 255 * brightness, color.B * 255 * brightness)
            else
                pData.VisualPart.Transparency = transparency
                pData.VisualPart.Color = GraphMod.QueryColorPointWithTime(steppedI, pData.Graphs.Color)
            end
        end

        return false
    end
    function Particle:UpdateBeam(pData, dt, currentTime)
        local elapsedTime = currentTime - pData.StartTime
        local i = elapsedTime / pData.LifeTime

        if i >= 1 or not pData.VisualPart.Parent then
            return true
        end
        if pData.TotalKeyFrames <= 0 then
            return true
        end

        local targetStep = math.floor(i * pData.TotalKeyFrames)

        if targetStep > pData.CurrentStep then
            pData.CurrentStep = targetStep
            local steppedI = pData.CurrentStep / pData.TotalKeyFrames

            -- ---- NEW TIME-BASED GRAPH BLENDER (fast path: pre-computed merged times) ----
            local transStates = pData.TransStates
            local colorStates = pData.ColorStates

            if transStates and #transStates >= 2 then
                -- Temporal coherence: start search from cached index (particles advance
                -- monotonically)
                local lastTrans = pData._lastTransIdx or 1
                local pairIdx = #transStates - 1
                for idx = lastTrans, #transStates - 1 do
                    if steppedI >= transStates[idx].Time and steppedI <= transStates[idx + 1].Time then
                        pairIdx = idx
                        break
                    end
                end
                pData._lastTransIdx = pairIdx
                local lower = transStates[pairIdx]
                local upper = transStates[pairIdx + 1] or transStates[#transStates]
                local range = upper.Time - lower.Time
                local segmentAlpha = range > 0 and ((steppedI - lower.Time) / range) or 0
                local mergedTimes = pData.TransMergedTimes[pairIdx]
                if mergedTimes then
                    pData.VisualPart.Transparency =
                        GraphMod.LerpGraphFast(lower.Graph, upper.Graph, segmentAlpha, mergedTimes)
                else
                    pData.VisualPart.Transparency = GraphMod.LerpGraph(lower.Graph, upper.Graph, segmentAlpha)
                end
            elseif transStates and #transStates == 1 then
                pData.VisualPart.Transparency = transStates[1].Graph
            end

            if colorStates and #colorStates >= 2 then
                -- Temporal coherence: start search from cached index
                local lastColor = pData._lastColorIdx or 1
                local pairIdx = #colorStates - 1
                for idx = lastColor, #colorStates - 1 do
                    if steppedI >= colorStates[idx].Time and steppedI <= colorStates[idx + 1].Time then
                        pairIdx = idx
                        break
                    end
                end
                pData._lastColorIdx = pairIdx
                local lower = colorStates[pairIdx]
                local upper = colorStates[pairIdx + 1] or colorStates[#colorStates]
                local range = upper.Time - lower.Time
                local segmentAlpha = range > 0 and ((steppedI - lower.Time) / range) or 0
                local mergedTimes = pData.ColorMergedTimes[pairIdx]
                if mergedTimes then
                    pData.VisualPart.Color =
                        GraphMod.LerpColorGraphFast(lower.Graph, upper.Graph, segmentAlpha, mergedTimes)
                else
                    pData.VisualPart.Color = GraphMod.LerpColorGraph(lower.Graph, upper.Graph, segmentAlpha)
                end
            elseif colorStates and #colorStates == 1 then
                pData.VisualPart.Color = colorStates[1].Graph
            end

            -- Animated beam properties
            for name, animData in pairs(pData.AnimatedProps) do
                pData.VisualPart[name] = GraphMod.QueryPointsWithTime(steppedI, animData.Sequence, animData.Seed)
            end
        end

        return false
    end

    function Particle:UpdateAttachment(pData, dt, currentTime)
        local elapsedTime = currentTime - pData.StartTime
        local i = elapsedTime / pData.LifeTime
        if i >= 1 or not pData.VisualPart or not pData.VisualPart.Parent then
            return true
        end
        if pData.TotalKeyFrames <= 0 then
            return true
        end
        pData.AccumulatedDT += dt
        local targetStep = math.floor(i * pData.TotalKeyFrames)

        if targetStep > pData.CurrentStep then
            local prevStep = pData.CurrentStep
            local stepsToProcess = targetStep - prevStep
            local perStepDT = pData.AccumulatedDT / stepsToProcess
            pData.AccumulatedDT = 0

            -- ---- POSITION: Inverted ----
            if pData.InvertMotion then
                pData.CurrentStep = targetStep
                local reverseStep = pData.TotalKeyFrames - targetStep
                local localCF = pData.SimLocalCFrames[reverseStep] or pData.SimLocalCFrames[0]
                pData.VisualPart.CFrame = localCF
                pData.LocalCF = localCF

            -- ---- POSITION: Forward, FULL iteration (VelocityVectored — per-step
            -- direction feedback) ----
            elseif pData.NeedsFullIteration then
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime

                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    local draggedSpeed = hasDrag and (speed * math.exp(-pData.Drag * elapsedSec)) or speed

                    local displacement
                    if hasAccel then
                        displacement = (pData.BaseDirection * draggedSpeed + pData.Acceleration * elapsedSec)
                            * perStepDT
                    else
                        displacement = pData.BaseDirection * (draggedSpeed * perStepDT)
                    end

                    pData.LocalCF = CFrame.new(displacement) * pData.LocalCF

                    -- Rotation
                    local rotSpeedX = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                    local rotSpeedY = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                    local rotSpeedZ = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)

                    local rotationCFrame
                    if pData.RotMode == "Speed" then
                        pData.AccRotX = pData.AccRotX + rotSpeedX * perStepDT
                        pData.AccRotY = pData.AccRotY + rotSpeedY * perStepDT
                        pData.AccRotZ = pData.AccRotZ + rotSpeedZ * perStepDT
                        rotationCFrame =
                            CFrame.Angles(math.rad(pData.AccRotX), math.rad(pData.AccRotY), math.rad(pData.AccRotZ))
                    else
                        rotationCFrame = CFrame.Angles(math.rad(rotSpeedX), math.rad(rotSpeedY), math.rad(rotSpeedZ))
                    end

                    pData.VisualPart.CFrame = pData.LocalCF * rotationCFrame

                    local rotatedCF = pData.VisualPart.CFrame * pData.SpreadRotation
                    local dirInfo = DirectionVectors[pData.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
                    pData.BaseDirection = rotatedCF[dirInfo.vector] * dirInfo.multiplier
                end
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, SPEED ROTATION path (constant direction,
            -- accumulated rotation) ----
            elseif pData.NeedsRotAccum then
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                local totalScalarDisp = 0
                local totalAccelTimeSum = 0

                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime
                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    if hasDrag then
                        speed = speed * math.exp(-pData.Drag * elapsedSec)
                    end
                    totalScalarDisp = totalScalarDisp + speed * perStepDT
                    if hasAccel then
                        totalAccelTimeSum = totalAccelTimeSum + elapsedSec * perStepDT
                    end

                    -- Accumulate rotation
                    local rotSpeedX = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                    local rotSpeedY = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                    local rotSpeedZ = GraphMod.QueryPointsWithTime(si, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
                    pData.AccRotX = pData.AccRotX + rotSpeedX * perStepDT
                    pData.AccRotY = pData.AccRotY + rotSpeedY * perStepDT
                    pData.AccRotZ = pData.AccRotZ + rotSpeedZ * perStepDT
                end

                local totalDisplacement = pData.BaseDirection * totalScalarDisp
                if hasAccel then
                    totalDisplacement = totalDisplacement + pData.Acceleration * totalAccelTimeSum
                end

                pData.LocalCF = CFrame.new(totalDisplacement) * pData.LocalCF
                local rotationCFrame =
                    CFrame.Angles(math.rad(pData.AccRotX), math.rad(pData.AccRotY), math.rad(pData.AccRotZ))

                pData.VisualPart.CFrame = pData.LocalCF * rotationCFrame
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, FAST path (constant direction, absolute rotation) ----
            else
                local hasDrag = pData.HasDrag
                local hasAccel = pData.HasAccel
                local totalScalarDisp = 0
                local totalAccelTimeSum = 0

                for step = prevStep + 1, targetStep do
                    local si = step / pData.TotalKeyFrames
                    local elapsedSec = si * pData.LifeTime
                    local speed = GraphMod.QueryPointsWithTime(si, pData.Graphs.Speed, pData.Seeds.Speed)
                    if hasDrag then
                        speed = speed * math.exp(-pData.Drag * elapsedSec)
                    end
                    totalScalarDisp = totalScalarDisp + speed * perStepDT
                    if hasAccel then
                        totalAccelTimeSum = totalAccelTimeSum + elapsedSec * perStepDT
                    end
                end

                local totalDisplacement = pData.BaseDirection * totalScalarDisp
                if hasAccel then
                    totalDisplacement = totalDisplacement + pData.Acceleration * totalAccelTimeSum
                end

                pData.LocalCF = CFrame.new(totalDisplacement) * pData.LocalCF

                -- Rotation at final step only (absolute)
                local steppedI = targetStep / pData.TotalKeyFrames
                local rotX = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                local rotY = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                local rotZ = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
                local rotationCFrame = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))

                pData.VisualPart.CFrame = pData.LocalCF * rotationCFrame
                pData.CurrentStep = targetStep
            end
        end

        return false
    end
end
