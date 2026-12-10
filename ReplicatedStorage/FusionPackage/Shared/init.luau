local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:IsLoaded() and game:GetService("RunService"):IsRunning() then
    game.Loaded:Wait()
end

local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    EventInfo = require(Package.Components.Processors.Event.EventInfo),
    EventProcessor = require(Package.Components.Processors.Event),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    GameProcessor = require(Package.Components.Processors.Game),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
}

local Shared = {}
local scope = innerScope(Dependencies.scope, Fusion, State, Components)
Shared.Scope = scope

-- // Gui
Shared.ActiveMenu = scope:Value()
Shared.IsMenuOpen = scope:IsValid(Shared.ActiveMenu)
Shared.IsCutsceneActive = scope:Value()
Shared.DisplaySize = scope:DisplaySize()
Shared.PreferredInput = scope:PreferredInput()
Shared.IsSmallDisplay = scope:IsEqual(Shared.DisplaySize, Enum.DisplaySize.Small)

Shared.FullscreenMenus = {
    AvatarEditor = true,
    Events = true,
    Fishing = true,
    Play = true
}

-- Internal
Shared.TooltipState = require(script.TooltipState)
Shared.TooltipPositionState = require(script.TooltipPositionState)

-- // Player States
local afkChamberData = scope:KeyOf(Dependencies.SessionData, "AFKChamber")
Shared.IsInAFKChamber = scope:IsValid(afkChamberData)
Shared.IsInGame = scope:IsFilled(Dependencies.GameState)
Shared.SettingsPresets = scope:TKeyOf(Dependencies.PlayerData, { "SettingsPresets" }, {})
Shared.IsGameActive = scope:KeyOf(Dependencies.GameState, "Active")
Shared.IsInParty = scope:IsValid(Dependencies.PartyData)
Shared.IsDead = scope:Value(false)
Shared.IsFreeCamEnabled = scope:Value(false)

Shared.LocalQueueData = scope:GetState("LocalPartyQueueData")
Shared.IsInLocalParty = scope:IsFilled(Shared.LocalQueueData)

-- Fishing
Shared.FishingStates = scope:FishingProcessor()
Shared.IsFishingRodEquipped = scope:Value()
Shared.IsNearWater = scope:Value()
Shared.PlayerFishingState = scope:Value()

-- // Inventory
Shared.InventorySizes = {}
for assetType, typeInfo in Information.AssetTypes do
    local limitInfo = typeInfo.InventoryLimit
    if typeInfo.Stackable or not limitInfo then
        continue
    end

    Shared.InventorySizes[assetType] = scope:Length(scope:KeyOf(Dependencies.PlayerData, typeInfo.DataKey))
end

-- // Game
Shared.GameStates = scope:GameProcessor()
Shared.GameMapStates = scope:QueueDataProcessor(Shared.GameStates.Parameters)
Shared.Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
Shared.IsUnitSpectateDisabled = scope:Value()

-- Hovering Game Unit
Shared.UnselectedHoveringInstance = scope:Computed(function(use)
    local hoveringInstance = use(Dependencies.HoveringInstance)
    if hoveringInstance ~= nil and hoveringInstance == use(Dependencies.SelectedInstance) then
        return nil
    end
    return hoveringInstance
end)
Shared.HoveringGameUnitData = scope:KeyOf(Dependencies.GameUnits, Shared.UnselectedHoveringInstance)
Shared.HoveringUnitData = scope:KeyOf(Shared.HoveringGameUnitData, "UnitData")
Shared.IsGameUnitHovered = scope:IsFilled(Shared.HoveringGameUnitData)
Shared.SettingsPreset = scope:TKeyOf(Dependencies.PlayerData, { "SettingsPresets" }, {})
Shared.HoveringGameUnitStates = Utils.merge(
    scope:GameUnitProcessor({ Data = Shared.HoveringGameUnitData }),
    scope:GameUnitStatsProcessor({ Data = Shared.HoveringGameUnitData })
)

-- Selected Game Unit
Shared.SelectedGameUnitData = scope:KeyOf(Dependencies.GameUnits, Dependencies.SelectedInstance)
Shared.SelectedUnitData = scope:KeyOf(Shared.SelectedGameUnitData, "UnitData")
Shared.IsGameUnitSelected = scope:IsFilled(Shared.SelectedGameUnitData)

Shared.SelectedGameUnitStates = Utils.merge(
    scope:GameUnitProcessor({ Data = Shared.SelectedGameUnitData }),
    scope:GameUnitStatsProcessor({ Data = Shared.SelectedGameUnitData })
)

-- Placing Unit
Shared.SelectedHotbarIndex = scope:GetState("SelectedHotbarIndex")
Shared.PlacingSlotData = scope:KeyOf(Dependencies.HotbarState, "Slots", scope:ToString(Shared.SelectedHotbarIndex))
Shared.PlacingUnitData = scope:Fallback(
    scope:KeyOf(Shared.PlacingSlotData, "Data"),
    scope:KeyOf(Dependencies.UnitData, scope:KeyOf(Shared.PlacingSlotData, "ID"))
)
Shared.PlacingUnitStates = Utils.merge(
    scope:UnitProcessor({ Data = Shared.PlacingUnitData }),
    scope:UnitStatsProcessor({ Data = Shared.PlacingUnitData })
)

-- Ability Input
Shared.AbilityInput = scope:Value()
Shared.HasAbilityInput = scope:IsFilled(Shared.AbilityInput)

-- Auto Play
Shared.AutoPlayData = scope:TKeyOf(Dependencies.PlayerData, { "AutoPlayData" }, {})
Shared.AutoPlayPresets = scope:TKeyOf(Shared.AutoPlayData, { "Presets" }, {})

Shared.SelectedAutoPlayPreset = scope:TKeyOf(Shared.AutoPlayData, { "SelectedPresetIndex" }, 1)
Shared.AutoPlayPresetData = scope:TKeyOf(Shared.AutoPlayPresets, { Shared.SelectedAutoPlayPreset }, {})
Shared.AutoPlayEnabled = scope:TKeyOf(Dependencies.GamePlayerState, { "AutoPlayEnabled" }, false)

-- // Events
Shared.ServerTime = scope:ServerTime()
Shared.EventKeys = scope:StableKeys(Dependencies.EventData)
Shared.Events = scope:ForPairs(Shared.EventKeys, function(use, scope: typeof(scope), eventId: string)
    return eventId, scope:EventInfo(eventId)
end)
Shared.AllEventStates = scope:ForPairs(Shared.EventKeys, function(use, scope: typeof(scope), eventId: string)
    return eventId, scope:EventProcessor({ EventId = eventId })
end)
Shared.OrderedEvents = scope:Computed(function(use, scope: typeof(scope))
    local playerData = peek(Dependencies.PlayerData) or {} -- using peek because updates might be too frequent
    local allEventStates = use(Shared.AllEventStates)
    local serverTime = use(Shared.ServerTime)
    local output, activeEvents = {}, {}

    for eventId, eventStates in allEventStates do
        local isHiddenFromMenu = use(eventStates.HideFromMenu)
        if isHiddenFromMenu then
            continue
        end

        local eventInfo = use(eventStates.Info)
        local isVisible = eventInfo:IsVisible(serverTime, Dependencies.Information.Update, playerData)
        if not isVisible then
            continue
        end

        table.insert(output, eventId)
    end
    table.sort(output, function(a, b)
        local statesA, statesB = allEventStates[a], allEventStates[b]
        local infoA, infoB = use(statesA.Info), use(statesB.Info)

        -- Active
        local isActiveA, scheduleA = infoA:IsActive(serverTime, Dependencies.Information.Update)
        local isActiveB, scheduleB = infoB:IsActive(serverTime, Dependencies.Information.Update)

        if isActiveA ~= isActiveB then
            return isActiveA
        end

        -- Layout Order
        local layoutOrderA = infoA.LayoutOrder or 100
        local layoutOrderB = infoB.LayoutOrder or 100

        if layoutOrderA ~= layoutOrderB then
            return layoutOrderA < layoutOrderB
        end

        -- Schedule
        if scheduleA and scheduleB then
            local startTimeA = scheduleA.StartTime
            local startTimeB = scheduleB.StartTime
            if startTimeA and startTimeB and startTimeA ~= startTimeB then
                return startTimeA > startTimeB
            end

            local startUpdateA = scheduleA.StartUpdate
            local startUpdateB = scheduleB.StartUpdate
            if startUpdateA and startUpdateB and startUpdateA ~= startUpdateB then
                return startUpdateA > startUpdateB
            end
        end
        return a < b
    end)
    return output
end)

-- // Tournaments
Shared.OrderedTournaments = scope:Computed(function(use, scope: typeof(scope))
    local tournaments = use(Dependencies.TournamentData) or {}
    local output = {}

    for tournamentId, tournamentData in tournaments do
        local tournamentData = use(tournamentData)
        if not tournamentData then
            continue
        end
        if string.find(tournamentId, "TowerOfGod") then
            continue
        end

        table.insert(output, tournamentId)
    end
    table.sort(output, function(a, b)
        local dataA, dataB = use(tournaments[a]), use(tournaments[b])
        local infoA, infoB = dataA.Info or {}, dataB.Info or {}
        local orderA = infoA.LayoutOrder or 0
        local orderB = infoB.LayoutOrder or 0
        if orderA ~= orderB then
            return orderA < orderB
        end
        return a < b
    end)
    return output
end)

-- // UI Navigation
Shared.UINavigation = scope:Value()
-- The menu the lobby tutorial is waiting for the player to reopen.
Shared.TutorialReopenMenu = scope:Value()

-- // Nodes
Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.EXPEDITION_CAMERA, Shared.IsUnitSpectateDisabled)
Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.FREECAM_ENABLED, Shared.IsFreeCamEnabled)
Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.CUTSCENE_ACTIVE, Shared.IsCutsceneActive)

Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.FISHING_ACTIVE, Shared.IsFishingRodEquipped)
Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.IS_NEAR_WATER, Shared.IsNearWater)
Nodes.HOOK_NODE_VALUE:FireSelf(Nodes.CLIENT_FISHING_STATE, Shared.PlayerFishingState)

return Shared
