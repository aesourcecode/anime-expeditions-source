local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local LightingFX = require(Shared:WaitForChild("SaveL"))
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local ReplicaUtils = require(Shared:WaitForChild("ReplicaUtils"))

local VisualEffects = Assets:WaitForChild("VisualEffects")
local MapStormVFX = VisualEffects:WaitForChild("OtherVFX"):WaitForChild("MapStorm") :: Model
local StormLighting = Assets:WaitForChild("Lighting"):FindFirstChild("Storm")

local LightingTweenIn = 1.5
local LightingTweenOut = 1.5

-- BACKUP LIGHTING FOR WHEN ASSETS.LIGHTING.STORM DOESN'T EXIST
local StormLightingFallback = {
    Lighting = {
        ClockTime = 17.73,
        Brightness = 1,
        FogColor = Color3.fromRGB(120, 130, 140),
        OutdoorAmbient = Color3.fromRGB(70, 80, 95),
        ColorShift_Top = Color3.fromRGB(80, 90, 110),
        ColorShift_Bottom = Color3.fromRGB(50, 55, 65)
    },
    Atmosphere = {
        Density = 0.45,
        Offset = 0.2,
        Haze = 1.5,
        Color = Color3.fromRGB(170, 180, 195),
        Decay = Color3.fromRGB(90, 100, 115),
        Glare = 0.1
    },
    Effects = {}
}

return function(replica: ReplicaClient.Replica)
    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    local stormSessionMaid = Maid.new()
    local stormSessionActive = false

    local function stopStorm()
        if not stormSessionActive then
            return
        end

        stormSessionActive = false
        stormSessionMaid:Destroy()
        stormSessionMaid = Maid.new()
    end

    local function startStorm()
        if stormSessionActive then
            return
        end
        stormSessionActive = true

        local lightingSnapshot = LightingFX.Snapshot()
        local stormPreset = StormLighting or StormLightingFallback
        LightingFX.Apply(stormPreset, LightingTweenIn)

        local currentMapStorm: Model? = nil
        local map = workspace:FindFirstChild("Map")
        local stormPart = map and map:FindFirstChild("StormPart")

        if stormPart then
            local mapStorm = MapStormVFX:Clone()
            mapStorm.Parent = map
            mapStorm:PivotTo(stormPart:GetPivot())
            for i, v in mapStorm:GetDescendants() do
                if v:IsA("BasePart") then
                    v.Anchored = true
                    v.CanQuery = false
                    v.CanCollide = false
                    v.CanTouch = false
                end
            end
            -- Utils:Toggle(mapStorm, true)

            -- Utils:LockObject(mapStorm) -- will make it transparency 1 btw
            currentMapStorm = mapStorm
        end

        -- if you want to spawn a storm over the map, you can use this:
        --[[
                local map = workspace:WaitForChild("Map")
                local spawnPart = map:WaitForChild("StormPart")
                -- there is no attachment in it,
                local att = Instance.new("Attachment")
                att.Parent = spawnPart

        ]]

        -- don't NEED follow camera, can just use the code above local currentCameraStorm:
        -- Instance? = nil local cameraStorm = CameraStormVFX:Clone() cameraStorm.Parent =
        -- workspace.CurrentCamera currentCameraStorm = cameraStorm

        -- Utils:Toggle(cameraStorm, true) Utils:LockObject(cameraStorm)

        -- stormSessionMaid:GiveTask(RunService.RenderStepped:Connect(function() if
        -- currentCameraStorm and currentCameraStorm.Parent then
        -- currentCameraStorm:PivotTo(CFrame.new(workspace.CurrentCamera.CFrame.Position))
        -- end end))

        stormSessionMaid:GiveTask(function()
            LightingFX.Restore(lightingSnapshot, LightingTweenOut)

            if currentCameraStorm then
                currentCameraStorm:Destroy()
                currentCameraStorm = nil
            end

            if currentMapStorm then
                currentMapStorm:Destroy()
                currentMapStorm = nil
            end
        end)
    end

    local function updateStormVfx()
        local isActive = replica.Data.StormActive or replica.Data.TempestHordeActive
        if isActive then
            startStorm()
        else
            stopStorm()
        end
    end

    replica:OnSet({ "StormActive" }, updateStormVfx)
    replica:OnSet({ "TempestHordeActive" }, updateStormVfx)
    updateStormVfx()
end
