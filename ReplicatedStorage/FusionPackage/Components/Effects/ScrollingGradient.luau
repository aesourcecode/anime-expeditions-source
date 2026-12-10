local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)

type Properties = {
    ColorSequence: Fusion.UsedAs<ColorSequence>,
    Keypoints: number?,
    StepTime: number?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

local DEFAULT_STEP_TIME = 1 / 16
local checkThread = false

local gradients = {} :: {
    [ColorSequence]: {
        [number]: {
            Scope: Fusion.Scope,
            State: Fusion.Computed<ColorSequence>,
            DepedentCount: number
        }
    }
}

local function getScrollingGradient(
    externalScope: Fusion.Scope,
    colorSequence: ColorSequence,
    keypointsToCreate: number?,
    stepTime: number?
)
    local stepTime = stepTime or DEFAULT_STEP_TIME

    if not gradients[colorSequence] then
        gradients[colorSequence] = {}
    end
    if not gradients[colorSequence][keypointsToCreate or true] then
        gradients[colorSequence][keypointsToCreate or true] = {}
    end

    if not gradients[colorSequence][keypointsToCreate or true][stepTime] then
        local scope = Fusion.scoped(Fusion, State)

        local osClock = scope:OsClock(stepTime)

        local keypoints = colorSequence.Keypoints
        local numKeypoints = keypointsToCreate or math.max(math.floor((#keypoints / 3)) + 2, 6)

        local keypointCount = #keypoints
        local distance = 1 / (numKeypoints - 2)

        local animatedSequence = scope:Computed(function(use, scope: typeof(scope))
            local now = use(osClock)
            local timeIndex = math.floor(now)
            local phase = now % 1
            local output = table.create(numKeypoints)

            for index = 1, numKeypoints do
                local time
                local color
                if index == 1 then
                    local keypointIndex = (-timeIndex + 1) % keypointCount + 1
                    local nextIndex = -timeIndex % keypointCount + 1
                    time = 0
                    color = keypoints[keypointIndex].Value:Lerp(keypoints[nextIndex].Value, phase)
                elseif index == numKeypoints then
                    local keypointIndex = (-timeIndex + numKeypoints - 1) % keypointCount + 1
                    local nextIndex = (-timeIndex + numKeypoints - 2) % keypointCount + 1
                    time = 1
                    color = keypoints[keypointIndex].Value:Lerp(keypoints[nextIndex].Value, phase)
                else
                    local keypointIndex = (-timeIndex + index - 1) % keypointCount + 1
                    time = math.clamp((index - 2) * distance + phase * distance, 0.001, 0.999)
                    color = keypoints[keypointIndex].Value
                end
                output[index] = ColorSequenceKeypoint.new(time, color)
            end

            return ColorSequence.new(output)
        end)

        gradients[colorSequence][keypointsToCreate or true][stepTime] = {
            Scope = scope,
            State = animatedSequence,
            DepedentCount = 0
        }
    end

    gradients[colorSequence][keypointsToCreate or true][stepTime].DepedentCount += 1

    table.insert(externalScope, function()
        gradients[colorSequence][keypointsToCreate or true][stepTime].DepedentCount -= 1

        if gradients[colorSequence][keypointsToCreate or true][stepTime].DepedentCount <= 0 then
            gradients[colorSequence][keypointsToCreate or true][stepTime].Scope:doCleanup()
            gradients[colorSequence][keypointsToCreate or true][stepTime] = nil

            if not next(gradients[colorSequence][keypointsToCreate or true]) then
                gradients[colorSequence][keypointsToCreate or true] = nil
            end
            if not next(gradients[colorSequence]) then
                gradients[colorSequence] = nil
            end
        end
    end)

    if checkThread == true then
        checkThread = task.spawn(function()
            while next(gradients) do
                local i = 0
                for _, gradientSteps in gradients do
                    for _ in gradientSteps do
                        i += 1
                    end
                end
                print(i)
                task.wait(1)
            end
            checkThread = true
        end)
    end

    return gradients[colorSequence][keypointsToCreate or true][stepTime].State
end

return function(scope: Fusion.Scope, props: Properties)
    local context = RenderContext.get(scope)
    local heldGradient = Colors.Gradients.SolidWhite
    local gradient = scope:Computed(function(use, scope: typeof(scope))
        if context ~= nil and not use(context.Active) then
            return nil
        end
        local gradient = use(props.ColorSequence)

        if typeof(gradient) == "ColorSequence" then
            local isDisabled = use(props.Disabled)
            if isDisabled then
                return gradient or Colors.Gradients.SolidWhite
            end
            return getScrollingGradient(scope, gradient, props.Keypoints, props.StepTime)
        end
        return Colors.Gradients.SolidWhite
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local activeGradient = use(gradient)
        if activeGradient ~= nil then
            heldGradient = use(activeGradient)
        end
        return heldGradient
    end)
end
