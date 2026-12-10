local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    MapSelection = require(Package.Components.Menu.MapSelection),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local selectedMap = scope:GetState("SelectedMap")
    local hasSelectedMap = scope:IsValid(selectedMap, "string")

    local osTime = scope:ServerTime(5 * 60)

    local isEclipseVisible = scope:Computed(function(use)
        local Events = peek(Shared.Events)
        local EclipseEvent = peek(Events.EclipseEvent)
        local playerData = peek(Dependencies.PlayerData) or {}
        return EclipseEvent:IsMapTagVisible(playerData)
    end)
    local mapTags = scope:Computed(function(use)
        local playerData = peek(Dependencies.PlayerData) or {}
        local Events = peek(Shared.Events)
        local osTime = use(osTime)
        local output = {}

        -- Eclipse (Griffith)
        local EclipseEvent = peek(Events.EclipseEvent)
        local isEclipseVisible = EclipseEvent:IsMapTagVisible(playerData)
        if isEclipseVisible then
            local mapName = EclipseEvent:GetTaggedMap(osTime)
            if mapName then
                output[mapName] = output[mapName] or {}
                output[mapName].Eclipsed = true
            end
        end

        -- Infernal Cult (Sho)
        local ShoQuestlineEvent = peek(Events.ShoQuestlineEvent)
        local isShoVisible = ShoQuestlineEvent:IsMapTagVisible(playerData)
        if isShoVisible then
            local mapName = ShoQuestlineEvent:GetTaggedMap(osTime)
            if mapName then
                output[mapName] = output[mapName] or {}
                output[mapName].InfernalCult = true
            end
        end

        -- Golden Hour (Event)
        local AllEventStates = peek(Shared.AllEventStates)
        local eventStates = AllEventStates.GoldenHourEvent or {}
        local isGoldenHourActive = use(eventStates.IsActive)
        if isGoldenHourActive then
            local GoldenHourEvent = peek(Events.GoldenHourEvent)
            local mapName = GoldenHourEvent:GetBoostedMap(osTime)
            if mapName then
                output[mapName] = output[mapName] or {}
                output[mapName].GoldenHour = true
            end
        end
        return output
    end)

    return {
        scope:MapSelection(Utils.merge(props, {
            Gamemode = "Story",
            SelectedMap = selectedMap,
            MapTags = mapTags
        })),
        Menu = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = scope:Spring(
                scope:Computed(function(use, scope: typeof(scope))
                    return if use(hasSelectedMap) then 0.35 else 1
                end),
                12
            ),
            BackgroundColor3 = Colors.Black,
            ZIndex = 10000,

            [Children] = {
                scope:Computed(function(use, scope: typeof(scope))
                    if use(hasSelectedMap) then
                        return scope:EntryMenu(Utils.merge(props, {
                            Gamemode = "Story",
                            MapTags = mapTags,
                            OnClose = function() end
                        }))
                    end
                end)
            }
        }
    }
end
