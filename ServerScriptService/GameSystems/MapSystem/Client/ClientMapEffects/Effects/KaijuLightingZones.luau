local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
const QuickZone = require("@packages/QuickZone")

local LocalPlayer = Players.LocalPlayer
local FallbackLighting = ReplicatedStorage.Assets.Lighting.Default
local REFRESH_INTERVAL = 0.2

local Effect = {}
Effect.__index = Effect

type Parameters = {
    ZoneFolder: string,
    DefaultLighting: string,
    LightingByZone: { [string]: string }
}

type Context = {
    MapFolder: Folder | Model,
    IsCurrentMap: () -> boolean
}

type Class = typeof(setmetatable(
    {} :: {
        Parameters: Parameters,
        Maid: Maid.Class,
        Destroyed: boolean
    },
    Effect
))

function Effect.new(params: Parameters, context: Context): Class
    local self: Class = setmetatable({
        Parameters = params,
        Maid = Maid.new(),
        Destroyed = false
    }, Effect)

    local mapFolder = context.MapFolder

    self.Maid.MapDestroying = mapFolder.Destroying:Connect(function()
        self:Destroy()
    end)

    self.Maid.Initialize = task.defer(function()
        local zoneFolder = mapFolder:WaitForChild(params.ZoneFolder)
        local defaultLighting = mapFolder:WaitForChild(params.DefaultLighting)
        local lightingByZone = {}
        local ownedLighting = { [defaultLighting] = true }

        for zoneName, configName in params.LightingByZone do
            local config = mapFolder:WaitForChild(configName)
            lightingByZone[zoneName] = config
            ownedLighting[config] = true
        end

        if self.Destroyed then
            return
        end

        local group = QuickZone.Group.new({ autoClean = true })
        local observer = QuickZone.Observer.new({
            groups = { group },
            zones = {}
        })
        local zones = {}

        self.Maid.ZoneCleanup = function()
            observer:destroy()
            group:destroy()
            for _, zone in zones do
                zone:destroy()
            end
            table.clear(zones)
        end

        local function refreshLighting()
            if self.Destroyed or not context.IsCurrentMap() then
                return
            end
            if not mapFolder:IsDescendantOf(workspace) or mapFolder:GetAttribute("hidden") then
                return
            end

            local character = LocalPlayer.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            local mapId = character and character:GetAttribute("InMap")
            if not rootPart or not rootPart:IsA("BasePart") or not mapId then
                return
            end
            if Nodes.GET_MAP:TryInvokeSelf(mapId) ~= mapFolder then
                return
            end
            if Nodes.GET_LIGHTING_PRESET:TryInvokeSelf() or Nodes.GET_LIGHTING_OVERRIDE:TryInvokeSelf() then
                return
            end

            local currentLighting = Nodes.GET_LIGHTING:TryInvokeSelf()
            if not currentLighting then
                return
            end
            if not ownedLighting[currentLighting] and currentLighting ~= FallbackLighting then
                return
            end

            local desiredLighting = defaultLighting
            for _, zone in zones do
                if zone:isPointInside(rootPart.Position) then
                    desiredLighting = zone:getMetadata()
                    break
                end
            end

            if not desiredLighting.Parent then
                return
            end
            if currentLighting ~= desiredLighting then
                Nodes.CHANGE_LIGHTING:InvokeSelf(desiredLighting)
            end

            if self.Destroyed or not context.IsCurrentMap() then
                return
            end
            if Nodes.GET_LIGHTING:TryInvokeSelf() ~= desiredLighting then
                return
            end

            -- Apply the existing low-detail preference to this map's new clones.
            if Nodes.GET_SETTING_VALUE:TryInvokeSelf("LowDetailMode") then
                for _, child in Lighting:GetChildren() do
                    if child:IsA("BloomEffect") or child:IsA("BlurEffect") or child:IsA("DepthOfFieldEffect") then
                        if child:GetAttribute("Enabled") == nil then
                            child:SetAttribute("Enabled", child.Enabled)
                        end
                        child.Enabled = false
                    end
                end
            end
        end

        observer:onEnter(refreshLighting)
        observer:onTransition(refreshLighting)
        observer:onExit(refreshLighting)

        local function addZone(instance: Instance)
            if self.Destroyed or not instance:IsA("BasePart") or zones[instance] then
                return
            end
            local zoneName = instance:GetAttribute("LightingZone")
            local config = zoneName and lightingByZone[zoneName]
            if not config then
                return
            end
            local zone = QuickZone.Zone.fromPart(instance, { metadata = config })
            zones[instance] = zone
            zone:attach(observer)
        end

        local function removeZone(instance: Instance)
            if self.Destroyed then
                return
            end
            local zone = zones[instance]
            if zone then
                zones[instance] = nil
                zone:destroy()
            end
        end

        self.Maid.ZoneAdded = zoneFolder.ChildAdded:Connect(addZone)
        self.Maid.ZoneRemoved = zoneFolder.ChildRemoved:Connect(removeZone)
        for _, instance in zoneFolder:GetChildren() do
            addZone(instance)
        end

        local function onCharacterAdded(character: Model)
            if self.Destroyed then
                return
            end
            group:clear()
            group:add(character)
            refreshLighting()
        end

        self.Maid.CharacterAdded = LocalPlayer.CharacterAdded:Connect(onCharacterAdded)
        self.Maid.CharacterRemoving = LocalPlayer.CharacterRemoving:Connect(function(character)
            if not self.Destroyed then
                group:remove(character)
            end
        end)

        -- Recheck after streaming, domain restoration, or a temporary lighting override.
        local elapsed = 0
        self.Maid.Refresh = RunService.Heartbeat:Connect(function(deltaTime)
            elapsed += deltaTime
            if elapsed < REFRESH_INTERVAL then
                return
            end
            elapsed = 0
            refreshLighting()
        end)

        if LocalPlayer.Character then
            onCharacterAdded(LocalPlayer.Character)
        end
    end)

    return self
end

function Effect.Destroy(self: Class)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Maid:Destroy()
end

return Effect
