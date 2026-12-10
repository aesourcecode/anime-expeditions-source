-- A cinder flies to a lantern each time someone fuels it. The local player's leaves from
-- the cinder counter's icon at the same screen position and size; other players' leave
-- from their character.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Maid = require("@packages/Maid")
local Rules = require("@game/ReplicatedStorage/Shared/WinterRules")

const COUNTER_NAME = "WinterCinders"
const FLIGHT_TIME = 0.6
const START_DEPTH = 6
const ARC_HEIGHT = 0.35
const FLARE_TIME = 0.5

local CinderSpend = {}

type Lantern = { Position: Vector3, FuelCount: number?, LastFueledBy: number? }

-- The counter's icon: the largest image inside the HUD's cinder label.
local function findCounterIcon(): ImageLabel?
    local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local label = playerGui and playerGui:FindFirstChild(COUNTER_NAME, true)
    if not label then
        return nil
    end
    local best, bestArea = nil, 0
    for _, descendant in label:GetDescendants() do
        if descendant:IsA("ImageLabel") and descendant.Image ~= "" and descendant.Visible then
            local area = descendant.AbsoluteSize.X * descendant.AbsoluteSize.Y
            if area > bestArea then
                best, bestArea = descendant, area
            end
        end
    end
    return best
end

local lanternFolder: Instance? = nil

local function findLanternModel(id: string): Model?
    if not (lanternFolder and lanternFolder:IsDescendantOf(workspace)) then
        lanternFolder = nil
        for _, folder in workspace:GetDescendants() do
            if folder.Name == Rules.Lanterns.Folder and folder.Parent and folder.Parent.Name == Rules.MarkerFolder then
                lanternFolder = folder
                break
            end
        end
    end
    local model = lanternFolder and lanternFolder:FindFirstChild(id)
    return if model and model:IsA("Model") then model else nil
end

-- Where the lantern's flame burns, the height WinterRules.Fire places it at.
local function getFlamePosition(id: string, lantern: Lantern): Vector3
    local model = findLanternModel(id)
    if not model then
        return lantern.Position + Vector3.yAxis * Rules.Fire.Lantern.ReferenceHeight * Rules.Fire.Lantern.Height
    end
    local cframe, size = model:GetBoundingBox()
    return cframe.Position + Vector3.yAxis * (size.Y * (Rules.Fire.Lantern.Height - 0.5))
end

local function makeEmbers(parent: Instance, rate: number): ParticleEmitter
    local emitter = Instance.new("ParticleEmitter")
    for property, value in Rules.Fire.Lantern.Embers do
        (emitter :: any)[property] = value
    end
    emitter.Rate = rate
    emitter.Parent = parent
    return emitter
end

local function makeAnchor(name: string, position: Vector3): Part
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Transparency = 1
    part.Size = Vector3.one * 0.2
    part.Position = position
    return part
end

-- Start point and starting size in studs. From the counter, the billboard covers exactly
-- the icon's pixels at START_DEPTH in front of the camera.
local function getStart(lantern: Lantern): (Vector3?, number, ImageLabel?)
    local camera = workspace.CurrentCamera
    if lantern.LastFueledBy == Players.LocalPlayer.UserId then
        local icon = findCounterIcon()
        if icon and camera then
            local center = icon.AbsolutePosition + icon.AbsoluteSize / 2
            local screenGui = icon:FindFirstAncestorOfClass("ScreenGui")
            local ignoresInset = screenGui ~= nil
                and (screenGui.IgnoreGuiInset or screenGui.ScreenInsets == Enum.ScreenInsets.None)
            local ray = if ignoresInset
                then camera:ViewportPointToRay(center.X, center.Y)
                else camera:ScreenPointToRay(center.X, center.Y)
            local position = ray.Origin + ray.Direction * START_DEPTH
            -- Billboards scale by depth along the view axis, not along the ray
            local depth = (position - camera.CFrame.Position):Dot(camera.CFrame.LookVector)
            local studsPerPixel = 2 * depth * math.tan(math.rad(camera.FieldOfView) / 2) / camera.ViewportSize.Y
            return position, icon.AbsoluteSize.Y * studsPerPixel, icon
        end
    end

    local player = lantern.LastFueledBy and Players:GetPlayerByUserId(lantern.LastFueledBy)
    local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position, 1.2, findCounterIcon()
    end
    return nil, 0, nil
end

local function flare(maid: Maid.Class, position: Vector3)
    local anchor = makeAnchor("WinterCinderFlare", position)
    local light = Instance.new("PointLight")
    light.Color = Rules.Lanterns.Color
    light.Range = 18
    light.Brightness = 0
    light.Shadows = false
    light.Parent = anchor
    local embers = makeEmbers(anchor, 0)
    embers.Speed = NumberRange.new(4, 8)
    embers.SpreadAngle = Vector2.new(60, 60)
    anchor.Parent = workspace
    maid:Add(anchor)

    embers:Emit(14)
    local rise = TweenService:Create(light, TweenInfo.new(FLARE_TIME * 0.3, Enum.EasingStyle.Quad), { Brightness = 8 })
    local fall = TweenService:Create(light, TweenInfo.new(FLARE_TIME * 0.7, Enum.EasingStyle.Quad), { Brightness = 0 })
    maid:Add(rise)
    maid:Add(fall)
    rise.Completed:Once(function()
        fall:Play()
    end)
    rise:Play()
end

local flightCount = 0

local function fly(parentMaid: Maid.Class, id: string, lantern: Lantern)
    local start, startSize, icon = getStart(lantern)
    if not start then
        return
    end
    local target = getFlamePosition(id, lantern)

    flightCount += 1
    local key = `CinderFlight{flightCount}`
    local maid = Maid.new()
    parentMaid[key] = maid

    local cinder = makeAnchor("WinterCinder", start)
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.fromScale(startSize, startSize)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.Adornee = cinder
    billboard.Parent = cinder
    local image = Instance.new("ImageLabel")
    image.Size = UDim2.fromScale(1, 1)
    image.BackgroundTransparency = 1
    if icon then
        image.Image = icon.Image
        image.ImageRectOffset = icon.ImageRectOffset
        image.ImageRectSize = icon.ImageRectSize
        image.ScaleType = icon.ScaleType
    end
    image.Parent = billboard
    local attachment = Instance.new("Attachment")
    attachment.Parent = cinder
    local trail = makeEmbers(attachment, 40)
    cinder.Parent = workspace
    maid:Add(cinder)

    -- Quadratic arc, lifted at the middle. The cinder shrinks to an ember on the way in.
    local control = (start + target) / 2 + Vector3.yAxis * (start - target).Magnitude * ARC_HEIGHT
    local endSize = math.min(startSize, 0.8)
    local elapsed = 0
    local isFirstFrame = true
    maid.Flight = RunService.RenderStepped:Connect(function(deltaTime: number)
        -- Hold the first frame so the cinder is drawn on the counter icon before it moves
        if isFirstFrame then
            isFirstFrame = false
            return
        end
        elapsed += deltaTime
        local t = math.min(elapsed / FLIGHT_TIME, 1)
        local eased = 1 - (1 - t) ^ 2
        local a = start:Lerp(control, eased)
        local b = control:Lerp(target, eased)
        cinder.Position = a:Lerp(b, eased)
        local size = startSize + (endSize - startSize) * eased
        billboard.Size = UDim2.fromScale(size, size)
        if t < 1 then
            return
        end

        maid.Flight = nil
        cinder.Transparency = 1
        billboard.Enabled = false
        trail.Enabled = false
        flare(maid, target)
        task.delay(FLARE_TIME + 1.5, function()
            parentMaid[key] = nil
        end)
    end)
end

-- Watches every lantern's fuel count on the game replica and starts a flight for each new
-- fueling.
function CinderSpend.Start(gameReplica: any): Maid.Class
    local maid = Maid.new()
    local seen: { [string]: number } = {}
    for id, lantern in gameReplica.Data.Lanterns or {} do
        seen[id] = lantern.FuelCount or 0
    end

    maid:Add(gameReplica:OnChange(function(_, path: { any })
        if path[1] ~= "Lanterns" then
            return
        end
        for id, lantern in gameReplica.Data.Lanterns or {} do
            local count = lantern.FuelCount or 0
            local last = seen[id]
            seen[id] = count
            if last and count > last then
                fly(maid, id, lantern)
            end
        end
    end))

    return maid
end

return CinderSpend
