--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeClock  -  the theme's moving parts on one clock: an image layer's animation (a sprite sheet
    or a list of image ids) and a gradient's shimmer.
      ThemeClock.image(label, spec)   plays an animation on a skin-owned ImageLabel after its image,
                                      tint and opacity are set. spec: { source = "Sheet" | "List",
                                      image, frames, cols, rows, count, fps, loop }. The first frame
                                      shows at once, the rest once the engine has the images.
      ThemeClock.shimmer(gradient, speed, rotation)   sways a UIGradient along its angle; speed 0 holds it
      ThemeClock.stop(inst)           an image stops and its sheet goes; a gradient holds still
      ThemeClock.watch(screenGui)     plays only while that UI is shown and Studio is in use
      ThemeClock.advance(now)         lays every playing image's frame for clock time `now` (once a frame)
      ThemeClock.reset()              a new build: nothing plays
    A sheet is a uniform grid read row by row: the whole sheet is scaled to cols x rows widgets inside
    a CanvasGroup and moved a cell a frame. That needs no pixel size (a plugin can measure only images
    the viewer owns), and the CanvasGroup takes the widget's corner (ClipsDescendants ignores UICorner).
    Images with the same animation share it and show the same frame. On a frame change only images
    on screen take it: one found off screen keeps the hidden ancestor that kept it off (its gate) and
    costs one read of the gate per change until the gate shows, then catches up. Reduced motion (the
    theme's or GuiService.ReducedMotionEnabled) shows first frames, still.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent.Motion)
local Preload = require(script.Parent.Parent.Part.Preload)

local ThemeClock = {}

-- Clicking another Studio pane also drops the viewport's focus, so the clock stops only
-- after this long.
local IDLE_AFTER = 30
-- A shimmer sways a quarter of the widget each way; its period runs SLOWEST to FASTEST on
-- a log scale.
local SHIMMER_REACH = 0.25
local SLOWEST, FASTEST = 12, 0.8

local EPOCH = os.clock()
-- An animation and its images: { key, fps, count, pingPong, loadKey, frames or positions,
-- index, members = { [label] = { cells, shown, gate } } }. Strong tables, swept of dead
-- widgets as met.
local animations = {}
local playing = {}
local swaying = {}
local loaded = {}
local loading = {}
local clockConnection = nil
local watchConnections = {}
local shown = true
local outOfUse = false
local focusChanges = 0

-- The frame an animation of `count` frames shows at clock time `now`.
local function frameAt(animation, now)
    local count = animation.count
    if count <= 1 or not loaded[animation.loadKey] then
        return 0
    end
    local step = math.floor((now - EPOCH) * animation.fps)
    if animation.pingPong then
        local period = 2 * count - 2
        local phase = step % period
        return phase < count and phase or period - phase
    end
    return step % count
end

local function showFrame(animation, label, member, index)
    member.shown = index
    if member.cells then
        member.cells.Position = animation.positions[index + 1]
    else
        label.Image = animation.frames[index + 1]
    end
end

-- The nearest of `inst` and its ancestors that keeps it from being drawn, or false;
-- `seen` caches answers for one pass.
local function hiddenAt(inst, seen)
    local known = seen[inst]
    if known ~= nil then
        return known
    end
    local gate
    if not inst:IsA("GuiObject") then
        gate = false
    elseif inst.Visible == false or inst.Parent == nil then
        gate = inst
    else
        gate = hiddenAt(inst.Parent, seen)
    end
    seen[inst] = gate
    return gate
end

-- One image's turn at a frame change: it takes the frame if on screen, unless its gate is
-- still shut.
local function catchUp(animation, label, member, index, seen, gates)
    if member.shown == index then
        return
    end
    local gate = member.gate
    if gate then
        local shut = gates[gate]
        if shut == nil then
            shut = gate.Visible == false
            gates[gate] = shut
        end
        if shut then
            return
        end
    end
    member.gate = hiddenAt(label, seen) or nil
    if not member.gate then
        showFrame(animation, label, member, index)
    end
end

local refresh

function ThemeClock.advance(now)
    local seen, gates = nil, nil
    local dropped = false
    for key, animation in pairs(animations) do
        local index = frameAt(animation, now)
        if index ~= animation.index then
            animation.index = index
            seen = seen or {}
            gates = gates or {}
            for label, member in pairs(animation.members) do
                if label.Parent then
                    catchUp(animation, label, member, index, seen, gates)
                else
                    animation.members[label] = nil
                    playing[label] = nil
                    dropped = true
                end
            end
            if next(animation.members) == nil then
                animations[key] = nil
            end
        end
    end
    if dropped then
        refresh()
    end
end

local function tick()
    ThemeClock.advance(os.clock())
end

-- Starts or stops the clock and the shimmers for what plays now and whether it may.
function refresh()
    local running = shown and not outOfUse and not Motion.reduced()
    local anyImage = next(playing) ~= nil
    if running and anyImage and not clockConnection then
        clockConnection = RunService.RenderStepped:Connect(tick)
    elseif not (running and anyImage) and clockConnection then
        clockConnection:Disconnect()
        clockConnection = nil
    end
    for gradient, tween in pairs(swaying) do
        if not gradient.Parent then
            tween:Cancel()
            swaying[gradient] = nil
        elseif running then
            tween:Play()
        else
            tween:Pause()
        end
    end
end

-- The sheet's cells in a CanvasGroup under the label, cut to the label's corner.
local function sheetCells(label, spec, cols, rows)
    local group = label:FindFirstChild("_ClockSheet")
    if not group then
        group = Instance.new("CanvasGroup")
        group.Name = "_ClockSheet"
        group.BackgroundTransparency = 1
        group.BorderSizePixel = 0
        group.Size = UDim2.fromScale(1, 1)
        group.Parent = label
    end
    local labelCorner = label:FindFirstChildOfClass("UICorner")
    local corner = group:FindFirstChild("_ClockCorner")
    if labelCorner then
        if not corner then
            corner = Instance.new("UICorner")
            corner.Name = "_ClockCorner"
            corner.Parent = group
        end
        corner.CornerRadius = labelCorner.CornerRadius
    elseif corner then
        corner:Destroy()
    end
    local cells = group:FindFirstChild("Cells")
    if not cells then
        cells = Instance.new("ImageLabel")
        cells.Name = "Cells"
        cells.BackgroundTransparency = 1
        cells.BorderSizePixel = 0
        cells.ScaleType = Enum.ScaleType.Stretch
        cells.Parent = group
    end
    cells.Image = spec.image
    cells.ImageColor3 = label.ImageColor3
    cells.ImageTransparency = label.ImageTransparency
    cells.Size = UDim2.fromScale(cols, rows)
    label.Image = ""
    return cells
end

-- Asks the engine for an animation's images once; its frames advance after the answer.
local function load(key, ids)
    if loaded[key] or loading[key] then
        return
    end
    loading[key] = true
    task.spawn(function()
        Preload.wait(ids)
        loading[key] = nil
        loaded[key] = true
    end)
end

-- The animation `spec` describes, shared by every image playing the same one; nil for
-- none.
local function animationFor(spec)
    local fps, pingPong = spec.fps or 12, spec.loop == "PingPong"
    local animation
    if spec.source == "Sheet" and (spec.image or "") ~= "" then
        local cols, rows = spec.cols or 4, spec.rows or 4
        local count = (spec.count or 0) > 0 and math.min(spec.count, cols * rows) or cols * rows
        local key = table.concat({ "Sheet", spec.image, cols, rows, count, fps, tostring(pingPong) }, "|")
        animation = animations[key]
        if not animation then
            animation = {
                key = key,
                fps = fps,
                count = count,
                pingPong = pingPong,
                loadKey = spec.image,
                cols = cols,
                rows = rows,
                positions = {},
                index = -1,
                members = {}
            }
            for index = 0, count - 1 do
                animation.positions[index + 1] = UDim2.fromScale(-(index % cols), -math.floor(index / cols))
            end
            load(spec.image, { spec.image })
        end
    elseif spec.source == "List" and spec.frames and spec.frames[1] then
        local joined = table.concat(spec.frames, ",")
        local key = table.concat({ "List", joined, fps, tostring(pingPong) }, "|")
        animation = animations[key]
        if not animation then
            animation = {
                key = key,
                fps = fps,
                count = #spec.frames,
                pingPong = pingPong,
                loadKey = joined,
                frames = spec.frames,
                index = -1,
                members = {}
            }
            load(joined, spec.frames)
        end
    end
    if animation then
        animations[animation.key] = animation
    end
    return animation
end

local function leave(label)
    local animation = playing[label]
    if animation then
        animation.members[label] = nil
        playing[label] = nil
        if next(animation.members) == nil then
            animations[animation.key] = nil
        end
    end
end

function ThemeClock.image(label, spec)
    local animation = animationFor(spec)
    if animation ~= playing[label] then
        leave(label)
    end
    if not animation then
        ThemeClock.stop(label)
        return
    end
    local member = { shown = -1 }
    if spec.source == "Sheet" then
        member.cells = sheetCells(label, spec, animation.cols, animation.rows)
    else
        local sheet = label:FindFirstChild("_ClockSheet")
        if sheet then
            sheet:Destroy()
        end
    end
    -- It joins at the frame the others show (the first while reduced or not yet playing).
    showFrame(animation, label, member, Motion.reduced() and 0 or math.max(animation.index, 0))
    animation.members[label] = member
    playing[label] = animation
    refresh()
end

function ThemeClock.stop(inst)
    if swaying[inst] then
        swaying[inst]:Cancel()
        swaying[inst] = nil
        inst.Offset = Vector2.zero
    end
    leave(inst)
    local group = inst:FindFirstChild("_ClockSheet")
    if group then
        group:Destroy()
    end
    refresh()
end

function ThemeClock.shimmer(gradient, speed, rotation)
    if swaying[gradient] then
        swaying[gradient]:Cancel()
        swaying[gradient] = nil
    end
    if (speed or 0) <= 0 then
        gradient.Offset = Vector2.zero
        refresh()
        return
    end
    local angle = math.rad(rotation or 90)
    local dx, dy = math.cos(angle) * SHIMMER_REACH, math.sin(angle) * SHIMMER_REACH
    local period = SLOWEST * (FASTEST / SLOWEST) ^ ((math.clamp(speed, 1, 100) - 1) / 99)
    gradient.Offset = Vector2.new(-dx, -dy)
    -- Sine in and out, reversing for ever: it slows into each end as a swing does.
    swaying[gradient] = TweenService:Create(
        gradient,
        TweenInfo.new(period / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Offset = Vector2.new(dx, dy) }
    )
    refresh()
end

function ThemeClock.watch(screenGui)
    for _, connection in ipairs(watchConnections) do
        connection:Disconnect()
    end
    shown = screenGui.Enabled
    watchConnections = {
        screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
            shown = screenGui.Enabled
            refresh()
        end),
        UserInputService.WindowFocusReleased:Connect(function()
            focusChanges += 1
            local release = focusChanges
            task.delay(IDLE_AFTER, function()
                if focusChanges == release then
                    outOfUse = true
                    refresh()
                end
            end)
        end),
        UserInputService.WindowFocused:Connect(function()
            focusChanges += 1
            outOfUse = false
            refresh()
        end)
    }
    refresh()
end

function ThemeClock.reset()
    for gradient, tween in pairs(swaying) do
        tween:Cancel()
        swaying[gradient] = nil
    end
    table.clear(playing)
    table.clear(animations)
    refresh()
end

return ThemeClock
