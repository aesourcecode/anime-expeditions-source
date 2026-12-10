local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    ImageData: Fusion.UsedAs<ImageData>,
    Framerate: Fusion.UsedAs<number>?,
    Looped: Fusion.UsedAs<boolean>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    StartTime: Fusion.UsedAs<number>?,
    Delay: number?,
    Cleanup: boolean?,
    Parent: Fusion.Child?,
    [any]: any
}

type ImageData = {
    Width: number,
    Height: number,
    Id: string,
    CellSize: Vector2,
    CellCount: number,
    CellStart: number?
}

-- Share one scheduler across playing flipbooks and release it when idle.
local active = {} :: { [(number) -> ()]: boolean }
local connection: RBXScriptConnection?

local function remove(update: (number) -> ())
    active[update] = nil
    if connection and next(active) == nil then
        connection:Disconnect()
        connection = nil
    end
end

local function add(update: (number) -> ())
    active[update] = true
    if connection then
        return
    end

    connection = RunService.Heartbeat:Connect(function()
        local now = os.clock()
        for callback in active do
            callback(now)
        end
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- States
    local image = scope:KeyOf(props.ImageData, "Id")
    local cellSize = scope:KeyOf(props.ImageData, "CellSize")
    local configuration = scope:Computed(function(use)
        return {
            Data = use(props.ImageData),
            FrameTime = use(props.Framerate) or 1 / 15,
            Looped = use(props.Looped)
        }
    end)

    local startedAt = 0
    local nextUpdate = 0
    local lastIndex: number? = nil
    local playing = false

    -- Styling
    local component = scope:New "ImageLabel" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = image,
        ImageTransparency = props.ImageTransparency,
        ImageColor3 = props.ImageColor3,
        ImageRectSize = cellSize,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIGradient" {
                Color = props.Gradient,
                Rotation = props.GradientRotation
            }
        }
    }

    -- Playback
    local function update(now: number)
        if not playing or now < nextUpdate then
            return
        end

        local config = peek(configuration)
        local data = config.Data
        local frameTime = math.max(config.FrameTime, 1e-6)
        local cellCount = math.max(math.floor(data.CellCount), 1)
        local elapsed = math.max(now - startedAt, 0)
        local frame = math.floor(elapsed / frameTime)

        -- An elapsed-time bound still finishes when a hitch skips the last frame.
        if not config.Looped and frame >= cellCount then
            playing = false
            remove(update)
            component.Visible = false
            if props.Cleanup ~= false then
                scope:doCleanup()
            end
            return
        end

        local index = frame % cellCount
        if index ~= lastIndex then
            local size = data.CellSize
            local columns = math.max(math.floor(data.Width / size.X), 1)
            component.ImageRectOffset = Vector2.new(size.X * (index % columns), size.Y * math.floor(index / columns))
            lastIndex = index
        end

        component.Visible = true
        nextUpdate = startedAt + (frame + 1) * frameTime
    end

    local function startFlipbook(startTime: number?)
        remove(update)
        playing = startTime ~= nil
        component.Visible = false
        lastIndex = nil
        if not playing then
            return
        end

        -- StartTime remains a replay signal, as in existing callers.
        startedAt = os.clock() + math.max(peek(props.Delay) or 0, 0)
        nextUpdate = startedAt
        add(update)
    end

    table.insert(scope, function()
        playing = false
        remove(update)
    end)

    scope:Observer(configuration):onChange(function()
        lastIndex = nil
        nextUpdate = startedAt
    end)

    if props.StartTime then
        scope:Observer(props.StartTime):onBind(function()
            startFlipbook(peek(props.StartTime))
        end)
    else
        startFlipbook(os.clock())
    end

    return component
end
