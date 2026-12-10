local emit = {}

-- Mauw's vfx module, please don't use this without permission kings!!

local tween_service = game:GetService("TweenService")

local function getSimilarColor(baseColor) -- Colourstuff gra
    local offset = 0.1

    local function vary(value)
        return math.clamp(value + math.random(-offset * 100, offset * 100) / 100, 0, 1)
    end

    local r = vary(baseColor.R)
    local g = vary(baseColor.G)
    local b = vary(baseColor.B)

    return Color3.new(r, g, b)
end

local function getAverageColor(colorSequence)
    local keypoints = colorSequence.Keypoints
    local totalR, totalG, totalB = 0, 0, 0

    for _, keypoint in ipairs(keypoints) do
        totalR += keypoint.Value.R
        totalG += keypoint.Value.G
        totalB += keypoint.Value.B
    end

    local count = #keypoints
    return Color3.new(totalR / count, totalG / count, totalB / count)
end

function emit:setmeshpartstuff(CF, Transparency, Part)
    local Main_CFrame = CF

    local Cache = workspace:FindFirstChild("MeshCache") or Instance.new("Folder")
    Cache.Name = "MeshCache"
    Cache.Parent = workspace.Camera

    local Visual = Part:Clone()
    Visual.Name = "MeshFX"
    Visual.Transparency = Transparency
    Visual.Anchored = true
    Visual.CanCollide = false
    Visual.CanQuery = false
    Visual.CanTouch = false
    Visual.Locked = true
    Visual.CFrame = Main_CFrame * CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
    Visual.Parent = Cache

    return Visual
end
function PropertyFormulas(Object, input, TotalLength, Extra, Property) -- this is * MOSTLY * for Trails
    if Property == "Lifetime" then
        Object.Lifetime = input - (math.random(0.7, 0.9) * TotalLength)

        if Extra and Object:IsA("Trail") then
            Object.MaxLength = 1.5 + (input / 25 * TotalLength)
        end
    elseif Property == "Emission" then
        if Object.LightEmission ~= 1 then
            Object.LightEmission = math.random(0.85, 1.1) * input
        end
    elseif Property == "Brightness" then
        if Object.Brightness < 10 then
            Object.Brightness = math.random(0.85, 1.1) * input
        end
    elseif Property == "Size" then
        local OldSize = Object.WidthScale
        local NewSize = {}
        for _, keypoint in ipairs(OldSize.Keypoints) do
            table.insert(
                NewSize,
                NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * input, keypoint.Envelope * input)
            )
        end
        Object.WidthScale = NumberSequence.new(NewSize)
    elseif Property == "Color" then
        local avgColor = getAverageColor(Object.Color)
        local newColor = getSimilarColor(avgColor)

        Object.Color = ColorSequence.new(newColor)
    end
end

function emit.emitvfx(part)
    for i, v in pairs(part:GetDescendants()) do
        task.spawn(function()
            if v:IsA("ParticleEmitter") then
                local emitCount = v:GetAttribute("EmitCount")
                local emitDelay = v:GetAttribute("EmitDelay")

                task.wait(emitDelay)

                v:Emit(emitCount)
            end
        end)
    end
end

function emit.enablevfx(part, yes)
    for i, v in pairs(part:GetDescendants()) do
        task.spawn(function()
            if v:IsA("ParticleEmitter") then
                v.Enabled = yes
            elseif v:IsA("Beam") then
                v.Enabled = yes
            elseif v:IsA("Trail") then
                v.Enabled = yes
            elseif v:IsA("PointLight") then
                v.Enabled = yes
            end
        end)
    end
end

function emit.trailonoff(part, yes)
    for i, v in pairs(part:GetDescendants()) do
        task.spawn(function()
            if v:IsA("Trail") then
                v.Enabled = yes
            end
        end)
    end
end

function emit.emitbeam(part, time1, midtiem, time2)
    for i, v in pairs(part:GetDescendants()) do
        task.spawn(function()
            if v:IsA("Beam") then
                print(v)
                v.Enabled = true

                local oldbeamsize = v.Width0
                local oldbeamsize2 = v.Width1

                v.Width0 = 0
                v.Width1 = 0

                local TweenComplete =
                    tween_service:Create(v, TweenInfo.new(time1, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width0 = oldbeamsize
                    })
                TweenComplete:Play()
                local TweenComplete =
                    tween_service:Create(v, TweenInfo.new(time1, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width1 = oldbeamsize2
                    })
                TweenComplete:Play()

                task.wait(midtiem)

                local TweenComplete =
                    tween_service:Create(v, TweenInfo.new(time2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()
                local TweenComplete =
                    tween_service:Create(v, TweenInfo.new(time2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Width1 = 0
                    })
                TweenComplete:Play()
            end
        end)
    end
end

function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

function emit.bezier(
    PointA,
    Colorcode,
    Waittime,
    Speedmultiplier,
    ShortorLong,
    changeemission,
    brightnesss,
    lightem,
    DistanceMultiplier,
    Goallifetime,
    TotalLength,
    Maxlifetime,
    SizeMultiplier
)
    local function move(part)
        for i, v in pairs(part:GetDescendants()) do
            if v:IsA("Trail") then
                v.Color = Colorcode

                if changeemission == true then
                    v.Brightness = brightnesss
                    v.LightEmission = lightem
                    PropertyFormulas(v, lightem, lightem, Maxlifetime, "Emission")
                    PropertyFormulas(v, brightnesss, brightnesss, Maxlifetime, "Brightness")
                end
                PropertyFormulas(v, Goallifetime, TotalLength, Maxlifetime, "Lifetime")
                PropertyFormulas(v, nil, nil, nil, "Color")
                PropertyFormulas(v, SizeMultiplier, nil, nil, "Size")
            end
        end

        if DistanceMultiplier == nil then
            local PointB = PointA + Vector3.new(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2))
            local PointC = PointA + Vector3.new(math.random(-4, 4), math.random(-4, 4), math.random(-4, 4))

            task.spawn(function()
                if Speedmultiplier == nil then
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))

                        wait(Waittime)
                    end
                else
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))
                        wait((Waittime * Speedmultiplier))
                    end
                end
            end)
        else
            local anwser = math.random((-2 * DistanceMultiplier), (2 * DistanceMultiplier))
            local anwser1 = math.random((-2 * DistanceMultiplier), (2 * DistanceMultiplier))
            local anwser2 = math.random((-2 * DistanceMultiplier), (2 * DistanceMultiplier))

            local PointB = PointA + Vector3.new(anwser, anwser1, anwser2)

            local anwser3 = math.random((-4 * DistanceMultiplier), (4 * DistanceMultiplier))
            local anwser4 = math.random((-4 * DistanceMultiplier), (4 * DistanceMultiplier))
            local anwser5 = math.random((-4 * DistanceMultiplier), (4 * DistanceMultiplier))
            local PointC = PointA + Vector3.new(anwser3, anwser4, anwser5)

            task.spawn(function()
                for i = 0, 1, 0.1 do
                    part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))
                    wait((Waittime * Speedmultiplier))
                end
            end)
        end
    end

    if ShortorLong == nil then
        local part = script:FindFirstChild("Long"):Clone()
        part.Parent = workspace.Camera
        move(part)
        game:GetService("Debris"):AddItem(part, 3)

        for i, v in pairs(part:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15
                end
            end)
        end
    else
        local part = script:FindFirstChild(ShortorLong):Clone()
        part.Parent = workspace.Camera
        game:GetService("Debris"):AddItem(part, 3)
        move(part)
        for i, v in pairs(part:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15
                end
            end)
        end
    end
end

function emit.Rain(
    PointA,
    Colorcode,
    Waittime,
    Speedmultiplier,
    ShortorLong,
    changeemission,
    brightnesss,
    lightem,
    DistanceMultiplier,
    Top1,
    Top2,
    Top3,
    Top4,
    pluslifetime,
    Goallifetime,
    TotalLength,
    Maxlifetime,
    SizeMultiplier
)
    local function move(part)
        if changeemission == true then
            part:FindFirstChild("1").ja.Brightness = brightnesss
            part:FindFirstChild("1").ja.LightEmission = lightem
        end

        if DistanceMultiplier == nil then
            local PointC = PointA + Vector3.new(math.random(-4, 4), math.random(Top1, Top2), math.random(-4, 4))
            local PointB = PointA + Vector3.new(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2))

            task.spawn(function()
                if Speedmultiplier == nil then
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))

                        wait(Waittime)
                    end
                else
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))
                        wait((Waittime * Speedmultiplier))
                    end
                end
            end)
        else
            local anwser = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local anwser1 = math.random((Top1 * DistanceMultiplier), (Top2 * DistanceMultiplier))
            local anwser2 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))

            local PointB = PointA + Vector3.new(anwser, anwser1, anwser2)

            local anwser3 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local anwser4 = math.random((Top3 * DistanceMultiplier), (Top4 * DistanceMultiplier))
            local anwser5 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local PointC = PointA + Vector3.new(anwser3, anwser4, anwser5)

            task.spawn(function()
                for i = 0, 1, 0.1 do
                    part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))
                    wait((Waittime * Speedmultiplier))
                end
            end)
        end
    end

    if ShortorLong == nil then
        local part = script:FindFirstChild("Long"):Clone()
        part.Parent = workspace.Camera
        move(part)
        game:GetService("Debris"):AddItem(part, 5)

        for i, v in pairs(part:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15 + pluslifetime
                end
            end)
        end
    else
        local part = script:FindFirstChild(ShortorLong):Clone()
        part.Parent = workspace.Camera
        move(part)
        for i, v in pairs(part:GetDescendants()) do
            game:GetService("Debris"):AddItem(part, 3)

            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15 + pluslifetime
                end
            end)
        end
    end
end
function emit.Scatter(
    PointA,
    Colorcode,
    Waittime,
    Speedmultiplier,
    ShortorLong,
    changeemission,
    brightnesss,
    lightem,
    DistanceMultiplier,
    Top1,
    Top2,
    Top3,
    Top4,
    pluslifetime,
    abctime,
    Goallifetime,
    TotalLength,
    Maxlifetime,
    SizeMultiplier
)
    local function move(part)
        for i, v in pairs(part:GetDescendants()) do
            if v:IsA("Trail") then
                v.Color = Colorcode
                v.WidthScale = NumberSequence.new(0.5)
                if changeemission == true then
                    v.Brightness = brightnesss
                    v.LightEmission = lightem
                    PropertyFormulas(v, lightem, lightem, Maxlifetime, "Emission")
                    PropertyFormulas(v, brightnesss, brightnesss, Maxlifetime, "Brightness")
                end
                PropertyFormulas(v, Goallifetime, TotalLength, Maxlifetime, "Lifetime")
                PropertyFormulas(v, nil, nil, nil, "Color")
                PropertyFormulas(v, SizeMultiplier, nil, nil, "Size")
            end
        end

        if DistanceMultiplier == nil then
            local PointC = PointA + Vector3.new(math.random(-4, 4), math.random(Top1, Top2), math.random(-4, 4))
            local PointB = PointA + Vector3.new(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2))

            task.spawn(function()
                if Speedmultiplier == nil then
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))

                        wait(Waittime)
                    end
                else
                    for i = 0, 1, 0.1 do
                        part.CFrame = CFrame.new(Bezier(i, PointC.Position, PointB.Position, PointA.Position))
                        wait((Waittime * Speedmultiplier))
                    end
                end
            end)
        else
            local anwser = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local anwser1 = math.random(Top1, Top2)
            local anwser2 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))

            local PointB = PointA + Vector3.new(anwser, anwser1, anwser2)

            local anwser3 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local anwser4 = math.random(Top3, Top4)
            local anwser5 = math.random((-5 * DistanceMultiplier), (5 * DistanceMultiplier))
            local PointC = PointA + Vector3.new(anwser3, anwser4, anwser5)

            task.spawn(function()
                for i = 0, 1, abctime do
                    part.CFrame = CFrame.new(Bezier(i, PointA.Position, PointB.Position, PointC.Position))
                    wait((Waittime * Speedmultiplier))
                end
                task.spawn(function()
                    task.wait(2.5)
                    part:Destroy()
                end)
            end)
        end
    end

    if ShortorLong == nil then
        local part = script:FindFirstChild("Long"):Clone()
        part.Parent = workspace.Camera
        move(part)

        for i, v in pairs(part:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15 + pluslifetime
                end
            end)
        end
        game:GetService("Debris"):AddItem(part, 3)
    else
        local part = script:FindFirstChild(ShortorLong):Clone()
        part.Parent = workspace.Camera
        for i, v in pairs(part:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Trail") then
                    v.Lifetime = Speedmultiplier / 100 + 0.15 + pluslifetime
                end
            end)
        end
        game:GetService("Debris"):AddItem(part, 3)

        move(part)
    end
end
function emit.Trailgoup(trailpart, rotationspeed, endposit, timee, repeatcount)
    local info = TweenInfo.new(timee, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
    local tween = tween_service:Create(trailpart, info, { Position = endposit })
    tween:Play()
    local info = TweenInfo.new(rotationspeed, Enum.EasingStyle.Linear, Enum.EasingDirection.In, repeatcount)
    local tween =
        tween_service:Create(trailpart, info, { Orientation = trailpart.Orientation + Vector3.new(0, 180, 0) })
    tween:Play()
    task.wait(timee + 0.6)
    trailpart:Destroy()
end

return emit
