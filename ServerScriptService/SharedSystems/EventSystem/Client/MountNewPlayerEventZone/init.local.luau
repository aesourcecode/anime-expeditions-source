local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local NewPlayerEventInfo = require(ReplicatedStorage.Shared.Information.Events.NewPlayerEvent)
local mountZoneVisibility = require(script.ZoneVisibility)

local scope = Fusion.scoped(Fusion)
local zoneScopes = {}
local zoneTag = "NewPlayerEventZone"
local isCompleted = scope:Computed(function(use)
    local playerData = use(Dependencies.PlayerData)
    return playerData ~= nil and NewPlayerEventInfo:IsCompleted(playerData)
end)

local function mount(zone: Instance)
    if zoneScopes[zone] then
        return
    end

    local zoneScope = Fusion.scoped(Fusion)
    zoneScopes[zone] = zoneScope
    mountZoneVisibility(zoneScope, zone, isCompleted)
end

local function unmount(zone: Instance)
    local zoneScope = zoneScopes[zone]
    if not zoneScope then
        return
    end

    zoneScopes[zone] = nil
    Fusion.doCleanup(zoneScope)
end

table.insert(scope, CollectionService:GetInstanceAddedSignal(zoneTag):Connect(mount))
table.insert(scope, CollectionService:GetInstanceRemovedSignal(zoneTag):Connect(unmount))
for _, zone in CollectionService:GetTagged(zoneTag) do
    mount(zone)
end

script.Destroying:Connect(function()
    for zone in zoneScopes do
        unmount(zone)
    end
    Fusion.doCleanup(scope)
end)
