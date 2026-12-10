--[[
    Part-Icles UpdateModel Mixin
    Injects UpdateModel onto Particle.
    Models use :PivotTo() for position and :ScaleTo() for scale.
    Child PE sizes are scaled from emit-time snapshots.
]]

local GraphMod = require(script.Parent.Graph)
local Constants = require(script.Parent.PartConstants)
local DirectionVectors = Constants.DirectionVectors

-- Note: duplicated in Update.luau (4 lines, not worth a shared module)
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
    function Particle:UpdateModel(pData, dt, currentTime)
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
                pData.VisualPart:PivotTo(parentCF_now * localCF)
                pData.CurrentPosition = pData.VisualPart:GetPivot().Position

            -- ---- POSITION: Forward, FULL iteration (VelocityVectored) ----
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

                    -- Rotation (VelocityVectored)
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

                    pData.VisualPart:PivotTo((parentCF_now * pData.LocalCF) * rotationCFrame)
                    pData.CurrentPosition = pData.VisualPart:GetPivot().Position

                    local rotatedCF = pData.VisualPart:GetPivot() * pData.SpreadRotation
                    local dirInfo = DirectionVectors[pData.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
                    pData.BaseDirection = rotatedCF[dirInfo.vector] * dirInfo.multiplier
                end
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, SPEED ROTATION path (accumulated rotation) ----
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

                local parentCF_now, useVOS = getLinkCF(pData)
                local parentLocalDelta = useVOS and parentCF_now:VectorToObjectSpace(totalDisplacement)
                    or totalDisplacement
                pData.LocalCF = CFrame.new(parentLocalDelta) * pData.LocalCF
                local rotationCFrame =
                    CFrame.Angles(math.rad(pData.AccRotX), math.rad(pData.AccRotY), math.rad(pData.AccRotZ))

                pData.VisualPart:PivotTo((parentCF_now * pData.LocalCF) * rotationCFrame)
                pData.CurrentPosition = pData.VisualPart:GetPivot().Position
                pData.CurrentStep = targetStep

            -- ---- POSITION: Forward, FAST path (absolute rotation) ----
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

                local parentCF_now, useVOS = getLinkCF(pData)
                local parentLocalDelta = useVOS and parentCF_now:VectorToObjectSpace(totalDisplacement)
                    or totalDisplacement
                pData.LocalCF = CFrame.new(parentLocalDelta) * pData.LocalCF

                local steppedI = targetStep / pData.TotalKeyFrames
                local rotX = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
                local rotY = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
                local rotZ = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
                local rotationCFrame = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))

                pData.VisualPart:PivotTo((parentCF_now * pData.LocalCF) * rotationCFrame)
                pData.CurrentPosition = pData.VisualPart:GetPivot().Position
                pData.CurrentStep = targetStep
            end

            -- ---- SCALE (after position update) ----
            local steppedI = targetStep / pData.TotalKeyFrames
            local scale = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.Scale, pData.Seeds.Scale)
            pData.VisualPart:ScaleTo(scale)
            for pe, origSize in pairs(pData.PESnapshots) do
                if pe.Parent then
                    pe.Size = GraphMod.ScaleSequence(origSize, scale)
                end
            end
        end

        return false
    end
end
