--!optimize 2
--!nonstrict
-- Mauw's VFX module (rewritten & fixed)

local emit = {}

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local RNG = Random.new()

-- ========== helpers ==========

local function clamp01(x: number): number
    return math.clamp(x, 0, 1)
end

local function nextNumber(min: number, max: number): number
    return RNG:NextNumber(min, max)
end

local function nextInteger(min: number, max: number): number
    return RNG:NextInteger(math.floor(min), math.floor(max))
end

local function heartbeatWait()
    RunService.Heartbeat:Wait()
end

local function ensureMeshCache(): Folder
    local cam = workspace.CurrentCamera or workspace:FindFirstChildOfClass("Camera") or workspace
    local cache = cam:FindFirstChild("MeshCache")
    if not cache then
        cache = Instance.new("Folder")
        cache.Name = "MeshCache"
        cache.Parent = cam
    end
    return cache
end

local function getSimilarColor(base: Color3, offset: number?)
    local offset = offset or 0.1
    local function vary(v: number)
        return clamp01(v + nextNumber(-offset, offset))
    end
    return Color3.new(vary(base.R), vary(base.G), vary(base.B))
end

local function jitterColorSequence(seq: ColorSequence, offset: number?): ColorSequence
    local kps = seq.Keypoints
    local out = table.create(#kps)
    for i, kp in ipairs(kps) do
        out[i] = ColorSequenceKeypoint.new(kp.Time, getSimilarColor(kp.Value, offset))
    end
    return ColorSequence.new(out)
end

local function averageColor(seq: ColorSequence): Color3
    local r, g, b = 0, 0, 0
    local kps = seq.Keypoints
    for _, kp in ipairs(kps) do
        r += kp.Value.R
        g += kp.Value.G
        b += kp.Value.B
    end
    local n = math.max(1, #kps)
    return Color3.new(r / n, g / n, b / n)
end

local function safeNumberAttribute(inst: Instance, name: string, default: number): number
    local v = inst:GetAttribute(name)
    return (typeof(v) == "number") and v or default
end

local function safeBoolAttribute(inst: Instance, name: string, default: boolean): boolean
    local v = inst:GetAttribute(name)
    return (typeof(v) == "boolean") and v or default
end

-- Quadratic Bezier between p0->p1->p2 (fixed bad scalar*vector order & Vector3.Position
-- mistakes)
local function Bezier(t: number, p0: Vector3, p1: Vector3, p2: Vector3): Vector3
    local u = 1 - t
    return (p0 * (u * u)) + (p1 * (2 * u * t)) + (p2 * (t * t))
end

local function propertyFormulas(obj: Instance, input: number?, totalLength: number?, extra: any, prop: string)
    if prop == "Lifetime" then
        local lifetimeGoal = input or 0.25
        local len = totalLength or 0
        local variance = nextNumber(0.7, 0.9) * len
        local newLife = math.max(0.01, lifetimeGoal - variance)

        if obj:IsA("Trail") then
            local tr = obj :: Trail
            tr.Lifetime = newLife
            if extra then
                tr.MaxLength = math.max(1, 1.5 + (lifetimeGoal / 25) * len)
            end
        elseif obj:IsA("ParticleEmitter") then
            local pe = obj :: ParticleEmitter
            pe.Lifetime = NumberRange.new(newLife)
        elseif obj:IsA("Beam") then
            -- no lifetime on Beam
        end
    elseif prop == "Emission" then
        local goal = input or 1
        local adjusted = clamp01(goal * nextNumber(0.85, 1.1))

        if obj:IsA("Trail") then
            -- Trail doesn’t always expose LightEmission; guard via any + pcall
            pcall(function()
                (obj :: any).LightEmission = adjusted
            end)
        elseif obj:IsA("Beam") then
            local b = obj :: Beam
            pcall(function()
                (b :: any).LightEmission = adjusted
            end)
        elseif obj:IsA("ParticleEmitter") then
            local pe = obj :: ParticleEmitter
            pcall(function()
                (pe :: any).LightEmission = adjusted
            end)
        end
    elseif prop == "Brightness" then
        local goal = input or 1
        local adjusted = math.clamp(goal * nextNumber(0.85, 1.1), 0, 100)

        if obj:IsA("Trail") then
            pcall(function()
                (obj :: any).Brightness = adjusted
            end)
        elseif obj:IsA("Beam") then
            local b = obj :: Beam
            pcall(function()
                (b :: any).Brightness = adjusted
            end)
        elseif obj:IsA("ParticleEmitter") then
            local pe = obj :: ParticleEmitter
            pcall(function()
                (pe :: any).Brightness = adjusted
            end)
        end
    elseif prop == "Size" then
        if obj:IsA("Trail") then
            local tr = obj :: Trail
            local scale = input or 1
            local old = tr.WidthScale
            local kps = old.Keypoints
            local out = table.create(#kps)
            for i, k in ipairs(kps) do
                out[i] = NumberSequenceKeypoint.new(k.Time, k.Value * scale, (k.Envelope or 0) * scale)
            end
            tr.WidthScale = NumberSequence.new(out)
        end
    elseif prop == "Color" then
        -- keep timings, jitter colors slightly per type
        if obj:IsA("Trail") then
            local tr = obj :: Trail
            tr.Color = jitterColorSequence(tr.Color)
        elseif obj:IsA("Beam") then
            local b = obj :: Beam
            b.Color = jitterColorSequence(b.Color)
        elseif obj:IsA("ParticleEmitter") then
            local pe = obj :: ParticleEmitter
            pe.Color = jitterColorSequence(pe.Color)
        end
    end
end

emit.PropertyFormulas = propertyFormulas -- optional compatibility export

-- ========== public API (kept original names) ==========

-- NOTE: kept colon call-style for BeamTween to match your original module.
function emit:BeamTween(
    object: Instance,
    property: string,
    startColor: Color3,
    endColor: Color3,
    duration: number?,
    steps: number?
)
    duration = duration or 1
    local steps = math.max(1, steps or math.floor((duration :: number) * 60))

    task.spawn(function()
        for i = 0, steps do
            local alpha = i / steps
            local c = startColor:Lerp(endColor, alpha)
            -- set a single-color ColorSequence on the target property
            pcall(function()
                (object :: any)[property] = ColorSequence.new(c)
            end)
            heartbeatWait()
        end
    end)
end

function emit.setmeshpartstuff(cf: CFrame, transparency: number, part: BasePart): BasePart?
    if not part then
        return nil
    end

    local cache = ensureMeshCache()
    local visual = part:Clone()
    visual.Name = "MeshFX"
    visual.Transparency = transparency or 0
    visual.Anchored = true
    visual.CanCollide = false
    visual.CanQuery = false
    visual.CanTouch = false
    visual.Locked = true
    visual.CFrame = cf -- (drop the odd rotation matrix that broke orientation)
    visual.Parent = cache

    return visual
end

function emit.emitvfx(root: Instance)
    for _, v in ipairs(root:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Beam") then
            task.spawn(function()
                local delaySec = safeNumberAttribute(v, "EmitDelay", 0)
                local emitCount = math.max(0, math.floor(safeNumberAttribute(v, "EmitCount", 0)))
                local emitDur = safeNumberAttribute(v, "EmitDuration", 0)
                if delaySec > 0 then
                    task.wait(delaySec)
                end

                if v:IsA("ParticleEmitter") then
                    if emitCount > 0 then
                        pcall(function()
                            v:Emit(emitCount)
                        end)
                    end
                end

                if emitDur > 0 then
                    v.Enabled = true
                    task.delay(emitDur, function()
                        if v and v.Parent then
                            v.Enabled = false
                        end
                    end)
                end
            end)
        end
    end
end

function emit.enablevfx(root: Instance, yes: boolean)
    for _, v in ipairs(root:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") or v:IsA("PointLight") then
            pcall(function()
                v.Enabled = yes
            end)
        end
    end
end

function emit.trailonoff(root: Instance, yes: boolean)
    for _, v in ipairs(root:GetDescendants()) do
        if v:IsA("Trail") then
            v.Enabled = yes
        end
    end
end

function emit.emitbeam(root: Instance, timeIn: number, midTime: number, timeOut: number)
    timeIn = timeIn or 0.2
    midTime = midTime or 0
    timeOut = timeOut or 0.2

    task.spawn(function()
        for _, b in ipairs(root:GetDescendants()) do
            if b:IsA("Beam") then
                local old0, old1 = b.Width0, b.Width1
                b.Enabled = true
                b.Width0, b.Width1 = 0, 0

                local t1a =
                    TweenService:Create(b, TweenInfo.new(timeIn, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Width0 = old0
                    })
                local t1b =
                    TweenService:Create(b, TweenInfo.new(timeIn, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Width1 = old1
                    })
                t1a:Play()
                t1b:Play()

                if midTime > 0 then
                    task.wait(midTime)
                end

                local t2a =
                    TweenService:Create(b, TweenInfo.new(timeOut, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width0 = 0
                    })
                local t2b =
                    TweenService:Create(b, TweenInfo.new(timeOut, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                t2a:Play()
                t2b:Play()

                -- optionally disable after fade-out
                task.delay(timeOut, function()
                    if b and b.Parent then
                        b.Enabled = false
                    end
                end)
            end
        end
    end)
end

-- Quadratic Bezier trail burst (fixed Vector3.Position misuse, randoms, property tuning)
function emit.bezier(
    PointA: Vector3,
    Colorcode: ColorSequence,
    Waittime: number?,
    Speedmultiplier: number?,
    ShortorLong: string?,
    changeemission: boolean?,
    brightnesss: number?,
    lightem: number?,
    DistanceMultiplier: number?,
    Goallifetime: number?,
    TotalLength: number?,
    Maxlifetime: boolean?,
    SizeMultiplier: number?
)
    Waittime = Waittime or 0.03
    Speedmultiplier = Speedmultiplier or 1
    SizeMultiplier = SizeMultiplier or 1

    local function move(model: Instance)
        -- tune trails
        for _, v in ipairs(model:GetDescendants()) do
            if v:IsA("Trail") then
                v.Color = Colorcode
                if changeemission then
                    propertyFormulas(v, lightem or 1, 2, Maxlifetime, "Emission")
                    propertyFormulas(v, brightnesss or 1, 2, Maxlifetime, "Brightness")
                end
                propertyFormulas(v, Goallifetime or 0.25, TotalLength or 0, Maxlifetime, "Lifetime")
                propertyFormulas(v, nil, nil, nil, "Color")
                propertyFormulas(v, SizeMultiplier, nil, nil, "Size")
            end
        end

        local P0 = PointA
        local P1: Vector3
        local P2: Vector3

        if not DistanceMultiplier then
            P1 = PointA + Vector3.new(nextNumber(-2, 2), nextNumber(-2, 2), nextNumber(-2, 2))
            P2 = PointA + Vector3.new(nextNumber(-4, 4), nextNumber(-4, 4), nextNumber(-4, 4))
        else
            P1 = PointA
                + Vector3.new(
                    nextNumber(-2, 2) * DistanceMultiplier,
                    nextNumber(-2, 2) * DistanceMultiplier,
                    nextNumber(-2, 2) * DistanceMultiplier
                )
            P2 = PointA
                + Vector3.new(
                    nextNumber(-4, 4) * DistanceMultiplier,
                    nextNumber(-4, 4) * DistanceMultiplier,
                    nextNumber(-4, 4) * DistanceMultiplier
                )
        end
        local Waittime = Waittime or 0.03

        task.spawn(function()
            for t = 0, 1, 0.1 do
                local pos = Bezier(t, P2, P1, P0) -- keep original control order
                local part = model :: any -- assume model root is a BasePart
                if (part :: any).CFrame then
                    (part :: any).CFrame = CFrame.new(pos)
                end
                task.wait(Waittime * (Speedmultiplier :: number))
            end
        end)
    end

    local container = script:FindFirstChild(ShortorLong or "Long")
    if not container then
        return
    end

    local inst = container:Clone()
    inst.Parent = (workspace.CurrentCamera or workspace)
    Debris:AddItem(inst, 3)

    move(inst)

    for _, v in ipairs(inst:GetDescendants()) do
        if v:IsA("Trail") then
            v.Lifetime = (Speedmultiplier :: number) / 100 + 0.15
        end
    end
end

function emit.Rain(
    PointA: Vector3,
    Colorcode: ColorSequence,
    Waittime: number?,
    Speedmultiplier: number?,
    ShortorLong: string?,
    changeemission: boolean?,
    brightnesss: number?,
    lightem: number?,
    DistanceMultiplier: number?,
    Top1: number?,
    Top2: number?,
    Top3: number?,
    Top4: number?,
    pluslifetime: number?,
    Goallifetime: number?,
    TotalLength: number?,
    Maxlifetime: boolean?,
    SizeMultiplier: number?
)
    Waittime = Waittime or 0.03
    Speedmultiplier = Speedmultiplier or 1
    pluslifetime = pluslifetime or 0
    SizeMultiplier = SizeMultiplier or 1

    local function move(model: Instance)
        for _, tr in ipairs(model:GetDescendants()) do
            if tr:IsA("Trail") then
                tr.Color = Colorcode
                if changeemission then
                    propertyFormulas(tr, lightem or 1, 2, Maxlifetime, "Emission")
                    propertyFormulas(tr, brightnesss or 1, 2, Maxlifetime, "Brightness")
                end
                propertyFormulas(tr, Goallifetime or 0.25, TotalLength or 0, Maxlifetime, "Lifetime")
                propertyFormulas(tr, SizeMultiplier, nil, nil, "Size")
            end
        end
        local Waittime = Waittime or 0.03

        local P0 = PointA
        local P1: Vector3
        local P2: Vector3

        if not DistanceMultiplier then
            P2 = PointA + Vector3.new(nextNumber(-4, 4), nextNumber(Top1 or 4, Top2 or 8), nextNumber(-4, 4))
            P1 = PointA + Vector3.new(nextNumber(-2, 2), nextNumber(-2, 2), nextNumber(-2, 2))
        else
            P1 = PointA
                + Vector3.new(
                    nextNumber(-5, 5) * DistanceMultiplier,
                    nextNumber((Top1 or 4), (Top2 or 8)) * DistanceMultiplier,
                    nextNumber(-5, 5) * DistanceMultiplier
                )
            P2 = PointA
                + Vector3.new(
                    nextNumber(-5, 5) * DistanceMultiplier,
                    nextNumber((Top3 or 6), (Top4 or 10)) * DistanceMultiplier,
                    nextNumber(-5, 5) * DistanceMultiplier
                )
        end

        task.spawn(function()
            for t = 0, 1, 0.1 do
                local pos = Bezier(t, P2, P1, P0)
                local part = model :: any
                if (part :: any).CFrame then
                    (part :: any).CFrame = CFrame.new(pos)
                end
                task.wait(Waittime * (Speedmultiplier :: number))
            end
        end)
    end

    local container = script:FindFirstChild(ShortorLong or "Long")
    if not container then
        return
    end

    local inst = container:Clone()
    inst.Parent = (workspace.CurrentCamera or workspace)
    move(inst)
    Debris:AddItem(inst, 5)

    for _, tr in ipairs(inst:GetDescendants()) do
        if tr:IsA("Trail") then
            tr.Lifetime = (Speedmultiplier :: number) / 100 + 0.15 + (pluslifetime :: number)
        end
    end
end

function emit.Scatter(
    PointA: Vector3,
    Colorcode: ColorSequence,
    Waittime: number?,
    Speedmultiplier: number?,
    ShortorLong: string?,
    changeemission: boolean?,
    brightnesss: number?,
    lightem: number?,
    DistanceMultiplier: number?,
    Top1: number?,
    Top2: number?,
    Top3: number?,
    Top4: number?,
    pluslifetime: number?,
    abctime: number?,
    Goallifetime: number?,
    TotalLength: number?,
    Maxlifetime: boolean?,
    SizeMultiplier: number?
)
    Waittime = Waittime or 0.03
    Speedmultiplier = Speedmultiplier or 1
    pluslifetime = pluslifetime or 0
    abctime = abctime or 0.1
    SizeMultiplier = SizeMultiplier or 1

    local function move(model: Instance)
        for _, v in ipairs(model:GetDescendants()) do
            if v:IsA("Trail") then
                v.Color = Colorcode
                v.WidthScale = NumberSequence.new(0.5)
                if changeemission then
                    propertyFormulas(v, lightem or 1, 2, Maxlifetime, "Emission")
                    propertyFormulas(v, brightnesss or 1, 2, Maxlifetime, "Brightness")
                end
                propertyFormulas(v, Goallifetime or 0.25, TotalLength or 0, Maxlifetime, "Lifetime")
                propertyFormulas(v, nil, nil, nil, "Color")
                propertyFormulas(v, SizeMultiplier, nil, nil, "Size")
            end
        end
        local Waittime = Waittime or 0.03
        Speedmultiplier = Speedmultiplier or 1
        pluslifetime = pluslifetime or 0
        local abctime = abctime or 0.1
        SizeMultiplier = SizeMultiplier or 1

        local P0 = PointA
        local P1 = PointA + Vector3.new(nextNumber(-5, 5), nextNumber(Top1 or 4, Top2 or 8), nextNumber(-5, 5))
        local P2 = PointA + Vector3.new(nextNumber(-5, 5), nextNumber(Top3 or 6, Top4 or 10), nextNumber(-5, 5))

        task.spawn(function()
            for t = 0, 1, abctime do
                local pos = Bezier(t, P0, P1, P2) -- forward scatter
                local part = model :: any
                if (part :: any).CFrame then
                    (part :: any).CFrame = CFrame.new(pos)
                end
                task.wait(Waittime * (Speedmultiplier :: number))
            end
            task.delay(2.5, function()
                if model and model.Parent then
                    model:Destroy()
                end
            end)
        end)
    end

    local container = script:FindFirstChild(ShortorLong or "Long")
    if not container then
        return
    end

    local inst = container:Clone()
    inst.Parent = (workspace.CurrentCamera or workspace)
    move(inst)
    Debris:AddItem(inst, 3)

    for _, v in ipairs(inst:GetDescendants()) do
        if v:IsA("Trail") then
            v.Lifetime = (Speedmultiplier :: number) / 100 + 0.15 + (pluslifetime :: number)
        end
    end
end

function emit.Trailgoup(
    trailpart: BasePart,
    rotationspeed: number,
    endposit: Vector3,
    timee: number,
    repeatcount: number
)
    if not trailpart then
        return
    end
    rotationspeed = rotationspeed or 1
    timee = timee or 1
    repeatcount = repeatcount or 0

    local moveInfo = TweenInfo.new(timee, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
    local spinInfo = TweenInfo.new(rotationspeed, Enum.EasingStyle.Linear, Enum.EasingDirection.In, repeatcount, false)

    TweenService:Create(trailpart, moveInfo, { Position = endposit }):Play()
    TweenService:Create(trailpart, spinInfo, { Orientation = trailpart.Orientation + Vector3.new(0, 180, 0) }):Play()

    task.delay(timee + 0.6, function()
        if trailpart and trailpart.Parent then
            trailpart:Destroy()
        end
    end)
end

-- ========= Spin-up/orbiting cubes with trails (advanced opts) ========= Usage (defaults
-- shown): emit.SpinCubes(pivot, cubeTemplate, { count = 2, -- number of cubes mode =
-- "up", -- "up" or "circle" duration = 1, -- total animation time (s) outFrac = 0.65, --
-- fraction of time spent spiraling out before returning radius = 8, -- base orbit radius
-- (11 if mode="circle" and not set) radiusRange = 0, -- +/- random radius per cube size =
-- Vector3.new(0.8,0.8,0.8), randomSize = false, -- if true, sizeRange is used to
-- randomize per cube sizeRange = Vector3.new(0.2,0.2,0.2), -- +/- per-axis size jitter
-- when randomSize=true heightScale = 0.5, -- only for mode="up": vertical lift factor
-- (multiplies r) heightRange = 0, -- +/- random extra vertical lift per cube yOffsetRange =
-- 3, -- random base Y offset per cube (± range) speedJitter = 0.15, -- per-cube speed
-- scale jitter (±fraction) spinRevs = 2, -- total spiral revolutions while going out axis =
-- "y", -- orbit axis: "y" (default), "x", or "z" wobble = 0, -- small additional
-- sinusoidal wobble amplitude wobbleFreq = 3, -- wobble frequency (Hz) parent =
-- workspace, -- where the cubes live trail = { -- optional trail behavior enable = true,
-- lifetime = 0.1, taper = true, -- taper to zero width on return colorJitter = false --
-- jitter InnerTrail color a bit (uses InnerTrail2 as base) }, keepParts = false, -- don't
-- destroy at end if true removeDelay = 0 -- delay before cleanup (s) })

function emit.SpinCubes(pivotPart: BasePart, cubeTemplate: BasePart, opts: any?)
    if not (pivotPart and cubeTemplate) then
        return
    end

    -- Safe option getters
    local options = (type(opts) == "table") and opts or {}
    local function num(v, d)
        return (typeof(v) == "number") and v or d
    end
    local function vec3(v, d)
        return (typeof(v) == "Vector3") and v or d
    end
    local function inst(v, d)
        return (typeof(v) == "Instance") and v or d
    end
    local function str(v, d)
        return (typeof(v) == "string") and v or d
    end
    local function bool(v, d)
        return (typeof(v) == "boolean") and v or d
    end

    local MODE = (str(options.mode, "up") == "circle") and "circle" or "up"
    local COUNT = math.max(1, math.floor(num(options.count, 2)))
    local DUR = math.max(1 / 120, num(options.duration, 1))
    local OUTFRAC = math.clamp(num(options.outFrac, 0.65), 0.1, 0.95)
    local RADIUS0 = num(options.radius, (MODE == "circle") and 11 or 8)
    local RADRNG = math.max(0, num(options.radiusRange, 0))
    local SIZE0 = vec3(options.size, Vector3.new(0.8, 0.8, 0.8))
    local RANDSZ = bool(options.randomSize, false)
    local SZRNG = vec3(options.sizeRange, Vector3.new(0.2, 0.2, 0.2))
    local H = num(options.heightScale, 0.5)
    local HRNG = math.max(0, num(options.heightRange, 0))
    local YRNG = math.max(0, num(options.yOffsetRange, 3))
    local SPDJIT = math.max(0, num(options.speedJitter, 0.15))
    local REVS = math.max(0, num(options.spinRevs, 2))
    local AXIS = string.lower(str(options.axis, "y"))
    local WOBBLE = math.max(0, num(options.wobble, 0))
    local WFRQ = math.max(0, num(options.wobbleFreq, 3))
    local PARENT = inst(options.parent, workspace)

    local trailOpt = type(options.trail) == "table" and options.trail or {}
    local TR_ENABLE = bool(trailOpt.enable, true)
    local TR_LIFE = num(trailOpt.lifetime, 0.1)
    local TR_TAPER = bool(trailOpt.taper, true)
    local TR_JITCOL = bool(trailOpt.colorJitter, false)

    local KEEP = bool(options.keepParts, false)
    local RMDLY = math.max(0, num(options.removeDelay, 0))

    -- Per-cube state
    local orbs = table.create(COUNT)
    for i = 1, COUNT do
        local orb = cubeTemplate:Clone()
        orb.Name = "SpinCube"
        orb.Parent = PARENT
        orb.Anchored, orb.CanCollide, orb.CanQuery, orb.CanTouch = true, false, false, false
        -- random size if enabled
        if RANDSZ then
            local sx = math.max(0.05, SIZE0.X + nextNumber(-SZRNG.X, SZRNG.X))
            local sy = math.max(0.05, SIZE0.Y + nextNumber(-SZRNG.Y, SZRNG.Y))
            local sz = math.max(0.05, SIZE0.Z + nextNumber(-SZRNG.Z, SZRNG.Z))
            orb.Size = Vector3.new(sx, sy, sz)
        else
            orb.Size = SIZE0
        end
        orb.CFrame = pivotPart.CFrame

        -- trails if present
        local t1 = orb:FindFirstChild("InnerTrail")
        local t2 = orb:FindFirstChild("InnerTrail2")
        if TR_ENABLE and t1 and t2 and t1:IsA("Trail") and t2:IsA("Trail") then
            t1.Enabled = true
            t1.Lifetime = TR_LIFE
            t1.WidthScale = t2.WidthScale
            if TR_JITCOL and t2.Color then
                t1.Color = jitterColorSequence(t2.Color, 0.06)
            end
        end

        orbs[i] = {
            p = orb,
            angle = (math.pi * 2 / COUNT) * (i - 1),
            yBase = nextNumber(-YRNG, YRNG),
            height = H + nextNumber(-HRNG, HRNG),
            radius = math.max(0, RADIUS0 + nextNumber(-RADRNG, RADRNG)),
            speed = 1 + nextNumber(-SPDJIT, SPDJIT),
            phase = nextNumber(0, math.pi * 2),
            t = 0
        }
    end

    -- Axis helper
    local function axisAngles(theta: number): CFrame
        if AXIS == "x" then
            return CFrame.Angles(theta, 0, 0)
        elseif AXIS == "z" then
            return CFrame.Angles(0, 0, theta)
        else
            return CFrame.Angles(0, theta, 0)
        end
    end

    -- Animate
    local conn
    conn = RunService.RenderStepped:Connect(function(dt)
        local alive = false
        for _, o in ipairs(orbs) do
            local part = o.p
            if part and part.Parent then
                o.t += dt * o.speed
                local tt = math.clamp(o.t / DUR, 0, 1)

                if tt <= OUTFRAC then
                    local k = tt / OUTFRAC
                    local r = math.sin(k * math.pi * 0.5) * o.radius
                    local theta = k * (math.pi * 2) * REVS
                    local swirl = axisAngles(theta)

                    local baseOffset
                    if MODE == "circle" then
                        if AXIS == "x" then
                            baseOffset = Vector3.new(0, math.cos(o.angle) * r, math.sin(o.angle) * r)
                        elseif AXIS == "z" then
                            baseOffset = Vector3.new(math.cos(o.angle) * r, math.sin(o.angle) * r, 0)
                        else -- y
                            baseOffset = Vector3.new(math.cos(o.angle) * r, o.yBase, math.sin(o.angle) * r)
                        end
                    else -- "up" spiral
                        local yLift = o.yBase + r * o.height
                        if AXIS == "x" then
                            baseOffset = Vector3.new(0, math.cos(o.angle) * r, math.sin(o.angle) * r + 0)
                                + Vector3.new(0, 0, 0)
                            baseOffset = Vector3.new(baseOffset.X, baseOffset.Y, baseOffset.Z)
                            -- X-axis spiral: add lift perpendicular to orbit plane -> X
                            -- doesn't affect Y; add to Z or Y
                            baseOffset = Vector3.new(baseOffset.X, baseOffset.Y + yLift, baseOffset.Z)
                        elseif AXIS == "z" then
                            baseOffset = Vector3.new(math.cos(o.angle) * r, math.sin(o.angle) * r, 0)
                            baseOffset = Vector3.new(baseOffset.X, baseOffset.Y + yLift, baseOffset.Z)
                        else -- y
                            baseOffset = Vector3.new(math.cos(o.angle) * r, yLift, math.sin(o.angle) * r)
                        end
                    end

                    -- optional wobble
                    if WOBBLE > 0 then
                        local w = math.sin(o.phase + o.t * WFRQ * 2 * math.pi) * WOBBLE
                        baseOffset += Vector3.new(w * 0.3, w, w * 0.3)
                    end

                    part.CFrame = pivotPart.CFrame * swirl * CFrame.new(baseOffset)
                else
                    -- return to pivot + taper trail
                    local k = (tt - OUTFRAC) / (1 - OUTFRAC)
                    part.CFrame = CFrame.new(part.Position:Lerp(pivotPart.Position, k))

                    if TR_TAPER then
                        local t1 = part:FindFirstChild("InnerTrail")
                        local t2 = part:FindFirstChild("InnerTrail2")
                        if t1 and t2 and t1:IsA("Trail") and t2:IsA("Trail") then
                            t1.Color = t2.Color
                            t1.WidthScale = NumberSequence.new(0.1, 0)
                        end
                    end
                end

                -- inside the animate loop (replace the cleanup section)
                if tt < 1 then
                    alive = true
                else
                    if not KEEP then
                        -- fade transparency instead of immediate destroy
                        local tween = TweenService:Create(
                            part,
                            TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                            { Transparency = 1 }
                        )
                        tween:Play()
                        -- keep the trail alive for a bit, then clean up
                        task.delay(TR_LIFE + RMDLY, function()
                            if part and part.Parent then
                                part:Destroy()
                            end
                        end)
                    end
                end
            end
        end

        if not alive then
            conn:Disconnect()
        end
    end)
end

return emit
