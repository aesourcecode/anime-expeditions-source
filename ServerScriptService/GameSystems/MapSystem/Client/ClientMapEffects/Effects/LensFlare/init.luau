local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Maid = require("@packages/Maid")

local Configuration = require(script.Configuration)
local LensFlare = require(script.LensFlare)
local Camera = workspace.CurrentCamera

local SUN_DISTANCE = 5000
local SUN_EXPOSURE_ADJUST = Configuration.SUN_EXPOSURE_ADJUSTMENT
local SUN_EXPOSURE_SMOOTH_TIME = Configuration.SUN_EXPOSURE_TIME
local SUN_BRIGHTNESS_THRESHOLD = Configuration.SUN_BRIGHTNESS_THRESHOLD
local SUN_ANGLE_THRESHOLD = Configuration.SUN_ANGLE_THRESHOLD

local function makeSunPart(): BasePart
    local part = Instance.new("Part")
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.Transparency = 0.5
    part.Size = Vector3.one
    part.Name = "SunFlareTestPart"
    part:SetAttribute("LensFlareStrength", 1)
    return part
end

local function getSunStrength(): number
    local sunAngle = Lighting:GetSunDirection().Y * 90
    local sunAlpha = math.clamp(sunAngle / SUN_ANGLE_THRESHOLD, 0, 1)
    local brightnessAlpha = math.clamp(Lighting.Brightness / SUN_BRIGHTNESS_THRESHOLD, 0, 1)
    return sunAlpha * brightnessAlpha
end

local Effect = {}
Effect.__index = Effect

function Effect.new(params: {}?)
    local params = params or {}
    local self = setmetatable({
        Parameters = params,
        Maid = Maid.new(),

        Active = false,
        SunFlare = nil,
        SunPart = nil,
        TrackedParts = {}
    }, Effect)

    self:Start()

    return self
end

function Effect:Start()
    if self.Active then
        return
    end
    self.Active = true

    local sunPart = makeSunPart()
    sunPart.Color = Lighting.ColorShift_Top
    sunPart.Parent = workspace
    self.SunPart = sunPart
    self.Maid:Add(self.SunPart)

    local sunFlare = LensFlare.new(Camera, "Default", sunPart)
    self.SunFlare = sunFlare
    self.Maid:GiveTask(self.SunFlare)

    self.Maid:GiveTask(Lighting:GetPropertyChangedSignal("ColorShift_Top"):Connect(function()
        if not sunPart or not sunPart.Parent then
            return
        end
        sunPart.Color = Lighting.ColorShift_Top
    end))

    local function refreshStrength()
        local totalAlpha = getSunStrength()
        sunFlare.Enabled = totalAlpha > 0
        sunPart:SetAttribute("LensFlareStrength", totalAlpha)
    end
    refreshStrength()

    self.Maid:GiveTask(Lighting:GetPropertyChangedSignal("Brightness"):Connect(refreshStrength))
    self.Maid:GiveTask(Lighting:GetPropertyChangedSignal("ClockTime"):Connect(refreshStrength))

    RunService:BindToRenderStep("Effect_UpdateSunPart", Enum.RenderPriority.Camera.Value + 9, function()
        sunPart.Position = Camera.CFrame.Position + Lighting:GetSunDirection() * SUN_DISTANCE
    end)
    self.Maid:GiveTask(function()
        RunService:UnbindFromRenderStep("Effect_UpdateSunPart")
    end)

    local alpha, vel = 0, 0
    RunService:BindToRenderStep("Effect_UpdateExposure", Enum.RenderPriority.Camera.Value + 11, function(delta: number)
        Lighting.ExposureCompensation -= alpha * SUN_EXPOSURE_ADJUST
        alpha, vel = TweenService:SmoothDamp(alpha, sunFlare.Alpha ^ 2, vel, SUN_EXPOSURE_SMOOTH_TIME, nil, delta)
        Lighting.ExposureCompensation += alpha * SUN_EXPOSURE_ADJUST
    end)
    self.Maid:GiveTask(function()
        RunService:UnbindFromRenderStep("Effect_UpdateExposure")
    end)

    self:LoadTaggedParts()

    self.Maid:GiveTask(CollectionService:GetInstanceAddedSignal("LensFlare"):Connect(function(obj)
        self:OnPartAdded(obj)
    end))

    self.Maid:GiveTask(CollectionService:GetInstanceRemovedSignal("LensFlare"):Connect(function(obj)
        self:OnPartRemoved(obj)
    end))
end

function Effect:IsValidFlareTarget(obj: Instance): boolean
    return (obj:IsA("BasePart") or obj:IsA("Attachment")) and not self.TrackedParts[obj]
end

function Effect:OnPartAdded(obj: Instance)
    if not self:IsValidFlareTarget(obj) then
        return
    end
    local camera = workspace.CurrentCamera
    local flare = LensFlare.new(camera, obj:GetAttribute("LensFlareStyle"), obj)
    self.TrackedParts[obj] = flare
end

function Effect:OnPartRemoved(obj: Instance)
    local flare = self.TrackedParts[obj]
    if not flare then
        return
    end
    flare:Destroy()
    self.TrackedParts[obj] = nil
end

function Effect:LoadTaggedParts()
    for _, obj in CollectionService:GetTagged("LensFlare") do
        self:OnPartAdded(obj)
    end
end

function Effect:UnloadTaggedParts()
    for obj, flare in self.TrackedParts do
        flare:Destroy()
    end
    table.clear(self.TrackedParts)
end

function Effect:Destroy()
    self:UnloadTaggedParts()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
