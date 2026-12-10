local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local FusionActions = require(FusionPackage:WaitForChild("Actions"))
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const QuickZone = require("@packages/QuickZone")
local Zone, Group, Observer = QuickZone.Zone, QuickZone.Group, QuickZone.Observer

type Observer = QuickZone.Observer<QuickZone.Group<Player>>
const ZONE_TAG = "ZoneSystem"
const DEFAULT_PRIORITY = 67

local localGroup = Group.localPlayer()
local zoneObservers, activeZones = {}, {}

local function onZoneEntered(zone: QuickZone.Zone)
    local metaData = zone:getMetadata() or {}
    local reference = zone:getReference()
    local system = metaData.System

    if reference then
        Nodes.CURRENT_ZONE:Set(reference.Name)
    end

    if metaData.Teleporter then
        if Information.Areas.List[system] then
            Nodes.TELEPORT_TO_AREA:FireServer(system)
        else
            Nodes.ZONE_HANDLE:FireServer(system)
        end
    end

    if metaData.ShopKey or metaData.ShopDataKey then
        Nodes.VIEW_SHOP:InvokeSelf({
            DataKey = metaData.ShopDataKey,
            ShopKey = metaData.ShopKey
        })
    end

    if metaData.Gamemode then
        FusionActions.ViewGamemode(metaData.Gamemode)
    end

    if metaData.Music then
        Nodes.SET_MUSIC:FireSelf("Zone", metaData.Music)
    end

    if metaData.MusicPool then
        Nodes.SET_MUSIC_POOL:FireSelf(metaData.MusicPool)
    end

    if metaData.LobbyLighting and not Nodes.IS_IN_GAME:InvokeSelf() then
        local lobby = game.Workspace:WaitForChild("Lobby", 999)
        Nodes.MAP_LOAD_SETTINGS:FireSelf("Lobby", lobby)
    end

    if Nodes.IS_MENU:InvokeSelf(system) then
        Nodes.TOGGLE_MENU:FireSelf(system, true)
    end
end

local function onZoneLeft(zone: QuickZone.Zone)
    local metaData = zone:getMetadata() or {}
    local reference = zone:getReference()
    local system = metaData.System

    if reference and Nodes.CURRENT_ZONE:Get() == reference then
        Nodes.CURRENT_ZONE:Set(nil)
    end

    if metaData.Music or metaData.MusicPool then
        Nodes.SET_MUSIC_POOL:FireSelf(nil)
        Nodes.RESET_MUSIC:FireSelf()
    end

    if metaData.ShopKey or metaData.ShopDataKey then
        Nodes.CLOSE_SHOP:InvokeSelf()
    end

    if Nodes.IS_MENU:InvokeSelf(system) then
        Nodes.CLOSE_ALL_MENUS:FireSelf()
    end
end

local function createZoneObserver(priority: number): Observer
    local zoneObserver = Observer.new({ priority = priority })
    local currentZone: QuickZone.Zone?

    zoneObserver:onLocalPlayerEnter(function(zone: QuickZone.Zone)
        currentZone = zone
        onZoneEntered(zone)
    end)
    zoneObserver:onLocalPlayerExit(function(zone)
        currentZone = nil
        onZoneLeft(zone)
    end)
    zoneObserver:onLocalPlayerTransition(function(zone)
        if currentZone then
            onZoneLeft(currentZone)
        end
        currentZone = zone
        onZoneEntered(zone)
    end)

    zoneObserver:subscribe(localGroup)
    return zoneObserver
end

local function getZoneObserver(priority: number?): Observer
    local priority = priority or DEFAULT_PRIORITY

    if not zoneObservers[priority] then
        zoneObservers[priority] = createZoneObserver(priority)
    end
    return zoneObservers[priority]
end

-- Init
local function createZone(zonePart: BasePart, system: string?, priority: number?)
    local metaData = zonePart:GetAttributes()
    metaData.System = system or metaData.System
    metaData.Priority = priority or metaData.Priority
    metaData.Teleporter = zonePart:HasTag("Teleporter")

    local observer = getZoneObserver(metaData.Priority)
    local newZone = Zone.fromPart(zonePart, { metadata = metaData })
    activeZones[zonePart] = newZone

    observer:attach(newZone)
    newZone:onDestroy(function()
        activeZones[zonePart] = nil
    end)
    return newZone
end

local function removeZone(zonePart: BasePart)
    local zone = activeZones[zonePart]
    if zone then
        zone:destroy()
    end
end

Nodes.CREATE_ZONE:Connect(createZone)
CollectionService:GetInstanceAddedSignal(ZONE_TAG):Connect(createZone)
CollectionService:GetInstanceRemovedSignal(ZONE_TAG):Connect(removeZone)

for _, part in CollectionService:GetTagged(ZONE_TAG) do
    createZone(part)
end
