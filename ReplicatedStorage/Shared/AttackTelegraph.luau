-- Client-only visuals. Server geometry owns the hit; these parts never touch or query.
local Package = game:GetService("ReplicatedStorage").FusionPackage

local AttackWarning = require(Package.Components.Game.AttackWarning)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children

local Renderer = {}
Renderer.__index = Renderer

local function create(className, properties, parent)
    local instance = Instance.new(className)
    for key, value in properties do
        instance[key] = value
    end
    instance.Parent = parent
    return instance
end

local function round(frame)
    create("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
end

-- Build noninteractive warning geometry from the server descriptor.
function Renderer.new(data, parent)
    local scope = Fusion.scoped(Fusion, State)
    local self = setmetatable({
        Data = data,
        Items = {},
        Destroyed = false,
        Scope = scope
    }, Renderer)

    -- Share one set of label states across this attack's marked areas.
    self.Label = scope:Value(data.Label)
    self.Remaining = scope:Value(math.max(0, data.ImpactTime - data.StartTime))
    self.Impact = scope:Value(data.State == "Impact")
    self.Transparency = scope:Value(0)

    local deviceScale = scope:DeviceScale()
    local labelScale = scope:Computed(function(use)
        -- Ground warnings must remain readable on the smallest supported screens.
        return math.clamp(use(deviceScale), 0.85, 1)
    end)

    -- Ground geometry
    self.Root = create("Folder", { Name = "Telegraph_" .. data.Id }, parent)
    local color = data.Color or Color3.fromRGB(255, 163, 74)
    for index, area in data.Areas do
        local width = area.Width or area.Radius * 2
        local length = area.Length or area.Radius * 2
        local part = create("Part", {
            Name = "WarningArea" .. index,
            Size = Vector3.new(width, 0.05, length),
            CFrame = area.CFrame + Vector3.new(0, 0.08, 0),
            Transparency = 1,
            Anchored = true,
            CanCollide = false,
            CanTouch = false,
            CanQuery = false,
            CastShadow = false
        }, self.Root)
        local gui = create("SurfaceGui", {
            Face = Enum.NormalId.Top,
            CanvasSize = Vector2.new(512, 512),
            SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
            LightInfluence = 0,
            Brightness = 2,
            AlwaysOnTop = false
        }, part)
        local outline =
            create("Frame", { Name = "ExactBoundary", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
        local stroke = create("UIStroke", { Thickness = 5, Color = color }, outline)
        local inset = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.965, 0.965),
            BackgroundTransparency = 1
        }, gui)
        create("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.15 }, inset)
        local fill = create("Frame", {
            Name = "TimeFill",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.01, 0.01),
            BackgroundColor3 = color,
            BackgroundTransparency = 0.7,
            BorderSizePixel = 0
        }, gui)
        local ringFill
        if area.Shape ~= "Box" then
            round(outline)
            round(inset)
            round(fill)
        end
        if area.Shape == "Ring" then
            fill.BackgroundTransparency = 1
            local ratio = (area.Radius + area.InnerRadius) / (2 * area.Radius)
            fill.Size = UDim2.fromScale(ratio, ratio)
            ringFill = create("UIStroke", {
                Thickness = 512 * (area.Radius - area.InnerRadius) / (2 * area.Radius),
                Color = color,
                Transparency = 0.85
            }, fill)
            local inner = create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(area.InnerRadius / area.Radius, area.InnerRadius / area.Radius),
                BackgroundTransparency = 1
            }, gui)
            round(inner)
            create("UIStroke", { Thickness = 4, Color = color }, inner)
        end
        -- Reuse the native circular hitbox ornament; the fixed outline stays readable.
        local ornament
        if area.Shape == "Circle" then
            ornament = create("ImageLabel", {
                Size = UDim2.fromScale(0.88, 0.88),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = "rbxassetid://112410458521397",
                ImageColor3 = color,
                ImageTransparency = 0.5
            }, gui)
        end
        local billboard = scope:New "BillboardGui" {
            Name = "AttackWarning",
            Size = UDim2.fromOffset(232, 128),
            StudsOffsetWorldSpace = Vector3.new(0, 2, 0),
            AlwaysOnTop = false,
            MaxDistance = 180,
            LightInfluence = 0,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = part,

            [Children] = AttackWarning(scope, {
                Label = self.Label,
                Remaining = self.Remaining,
                Color = color,
                Impact = self.Impact,
                Transparency = self.Transparency,
                UIScale = labelScale,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5)
            })
        }
        table.insert(self.Items, {
            Fill = fill,
            Stroke = stroke,
            Ring = ringFill,
            Ornament = ornament,
            Billboard = billboard,
            Color = color,
            Area = area
        })
    end
    return self
end

-- Accept the latest authoritative state without rebuilding the shape.
function Renderer:SetData(data)
    self.Data = data
end

-- Advance warning fill and impact fade on the replicated match clock.
function Renderer:Update(now)
    if self.Destroyed then
        return
    end
    local data = self.Data
    local alpha = math.clamp((now - data.StartTime) / (data.ImpactTime - data.StartTime), 0, 1)
    local impact = data.State == "Impact"
    local fade = if impact then math.clamp((now - data.ImpactTime) / 0.45, 0, 1) else 0

    -- Quantize only the displayed countdown; warning geometry keeps the exact clock.
    self.Label:set(data.Label)
    self.Remaining:set(math.floor(math.max(0, data.ImpactTime - now) * 10 + 0.5) / 10)
    self.Impact:set(impact)
    self.Transparency:set(fade)

    for _, item in self.Items do
        local color = if impact then Color3.fromRGB(255, 246, 191) else item.Color
        item.Stroke.Color = color
        item.Stroke.Transparency = fade
        if item.Ring then
            item.Ring.Color = color
            item.Ring.Transparency = if impact then 0.2 + fade * 0.8 else 0.9 - alpha * 0.45
        else
            item.Fill.Size = UDim2.fromScale(math.max(0.01, alpha), math.max(0.01, alpha))
            item.Fill.BackgroundColor3 = color
            item.Fill.BackgroundTransparency = if impact then 0.2 + fade * 0.8 else 0.85 - alpha * 0.3
        end
        if item.Ornament then
            item.Ornament.Rotation = (now - data.StartTime) * 30
            item.Ornament.ImageTransparency = if impact then fade else 0.65 - alpha * 0.35
        end
    end
end

-- Release every warning instance owned by this renderer.
function Renderer:Destroy()
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Scope:doCleanup()
    self.Root:Destroy()
    table.clear(self.Items)
end

return Renderer
