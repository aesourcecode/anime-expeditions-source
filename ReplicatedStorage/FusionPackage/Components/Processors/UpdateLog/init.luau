local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek
local getUpdateEvents = require(script.Events)

local Components = {
    EventInfoProcessor = require(Package.Components.Processors.Event.EventInfo)
}

local function processor(scope: Fusion.Scope, update: Fusion.UsedAs<number>)
    local scope = innerScope(scope, Fusion, State, Components)

    local logInfo = scope:KeyOf(Dependencies.Information.UpdateLog, update)
    local updateSchedule = scope:KeyOf(Dependencies.UpdateSchedule, "Updates", scope:ToString(update))
    local _startTime = scope:KeyOf(updateSchedule, "StartTime")
    local _endTime = scope:KeyOf(updateSchedule, "EndTime")

    -- Events Only metadata processors are created here. The virtual scroller constructs
    -- full event cards for the visible rows.
    local eventInfos = {}
    for eventId, eventInfo in Dependencies.Information.Events do
        if eventInfo.DataKey then
            eventInfos[eventId] = scope:EventInfoProcessor(eventId)
        end
    end
    local events = scope:Computed(function(use, scope: typeof(scope))
        local resolvedInfos = {}
        for eventId, eventInfo in eventInfos do
            resolvedInfos[eventId] = use(eventInfo)
        end

        local schedule = use(Dependencies.UpdateSchedule) or {}
        return getUpdateEvents(
            resolvedInfos,
            use(update),
            Dependencies.Information.Update,
            peek(Shared.ServerTime),
            schedule.Updates or {},
            peek(Dependencies.PlayerData)
        )
    end)

    -- Assets
    local sheetAssets = {}
    local sheetStates = {
        Unit = Dependencies.Assets,
        Equipment = Dependencies.Assets
    }
    local staticAssets = scope:Computed(function(use, scope: typeof(scope))
        local update = use(update)
        local output = {
            Emote = {},
            Mount = {},
            Skin = {},
            Accessory = {},
            Portal = {}
        }

        for assetName, assetInfo in Dependencies.Information.Assets do
            local assetType = assetInfo.Type
            if not output[assetType] then
                continue
            end
            if assetInfo.Hidden then
                continue
            end
            if assetInfo.Update ~= update then
                continue
            end
            if update == 0 and assetType == "Accessory" then
                continue
            end

            output[assetType][assetName] = assetInfo
        end
        return output
    end)
    for assetType, sheetState in sheetStates do
        local ignoreLowRarity = assetType == "Unit" or assetType == "Equipment"
        local checkEvolution = assetType == "Unit"

        sheetAssets[assetType] = scope:Computed(function(use, scope: typeof(scope))
            local sheetState = use(sheetState)
            local update = use(update)
            local output, unitArray = {}, {}

            for assetName, assetInfo in sheetState do
                local assetInfo = use(assetInfo) or {}
                if assetInfo.Type ~= assetType then
                    continue
                end
                if assetInfo.Hidden or assetInfo.Update ~= update then
                    continue
                end
                if update == 0 and ignoreLowRarity then
                    local rarityOrder = Constants.OrderedRarities[assetInfo.Rarity] or 0
                    local minimumRarity = Constants.OrderedRarities.Mythic
                    if rarityOrder < minimumRarity then
                        continue
                    end
                end
                if checkEvolution then
                    local evolvedUnit = Dependencies.Information.Evolutions:GetFirstEvolvedUnit(assetName)
                    if evolvedUnit then
                        continue
                    end
                end

                output[assetName] = assetInfo
            end
            return output
        end)
    end

    local updateAssets = {
        Unit = sheetAssets.Unit,
        Equipment = sheetAssets.Equipment,
        Portal = scope:KeyOf(staticAssets, "Portal"),
        Emote = scope:KeyOf(staticAssets, "Emote"),
        Mount = scope:KeyOf(staticAssets, "Mount"),
        Skin = scope:KeyOf(staticAssets, "Skin"),
        Accessory = scope:KeyOf(staticAssets, "Accessory")
    }
    local sortedAssets = {
        Unit = scope:AssetSorter({
            Assets = updateAssets.Unit
        }),
        Portal = scope:AssetSorter({
            Assets = updateAssets.Portal
        }),
        Equipment = scope:AssetSorter({
            Assets = updateAssets.Equipment
        }),
        Emote = scope:AssetSorter({
            Assets = updateAssets.Emote
        }),
        Mount = scope:AssetSorter({
            Assets = updateAssets.Mount
        }),
        Skin = scope:AssetSorter({
            Assets = updateAssets.Skin
        }),
        Accessory = scope:AssetSorter({
            Assets = updateAssets.Accessory
        })
    }

    -- Features
    local baseFeatures = scope:KeyOf(logInfo, "Features")
    local orderedAssets = {
        { Type = "Unit%s", Assets = sortedAssets.Unit },
        { Type = "Portal%s", Assets = sortedAssets.Portal },
        { Type = "Equipment", Assets = sortedAssets.Equipment },
        { Type = "Skin%s", Assets = sortedAssets.Skin },
        { Type = "Mount%s", Assets = sortedAssets.Mount },
        { Type = "Emote%s", Assets = sortedAssets.Emote },
        { Type = "Accessory", Assets = sortedAssets.Accessory }
    }

    local features = scope:Computed(function(use, scope: typeof(scope))
        local baseFeatures = use(baseFeatures) or {}
        local output = table.clone(baseFeatures)

        -- Assets
        for index, info in orderedAssets do
            local assetType, assets = info.Type, use(info.Assets)
            if #assets == 0 then
                continue
            end

            local assets = use(assets)
            local suffix = if #assets == 1 then "" else "s"
            local displayType = if assetType == "Accessory" and #assets ~= 1 then "Accessories" else assetType
            local formattedType = string.format(displayType, suffix)
            local description = {}

            for _, assetName in assets do
                local assetInfo = Actions.GetAssetInfo(assetName) or {}
                local displayName = assetInfo.DisplayName or assetName
                table.insert(description, displayName)
            end

            local assetCount = #assets
            local hasPlural = if assetCount == 1 then "has" else "have"
            local featureInfo = {
                Title = `{assetCount} New {formattedType}`,
                Subtitle = `{assetCount} new {string.lower(formattedType)} {hasPlural} been added this update!`,
                Description = description
            }
            if index == 1 then
                table.insert(output, 1, featureInfo)
            else
                table.insert(output, featureInfo)
            end
        end
        return output
    end)

    -- Summary
    local baseSummary = scope:KeyOf(logInfo, "Summary")
    local summary = scope:Computed(function(use, scope: typeof(scope))
        local baseSummary = use(baseSummary) or {}
        local features = use(features)
        local output = {}

        for _, featureInfo in features do
            if not table.find(baseSummary, featureInfo.Title) then
                table.insert(output, featureInfo.Title)
            end
        end
        return Utils.extend(output, baseSummary)
    end)

    return {
        Update = update,
        Events = events,
        DisplayName = scope:KeyOf(logInfo, "DisplayName"),

        Gradient = scope:Fallback(scope:KeyOf(logInfo, "Gradient"), Colors.Gradients.White),
        BackgroundImage = scope:Fallback(scope:KeyOf(logInfo, "BackgroundImage"), ""),

        Summary = summary,
        Features = features,

        -- Assets
        Units = updateAssets.Unit,
        Skins = updateAssets.Skin,
        Emotes = updateAssets.Emote,
        Mounts = updateAssets.Mount,
        Portals = updateAssets.Portal,
        Equipment = updateAssets.Equipment,

        SortedUnits = sortedAssets.Unit,
        SortedSkins = sortedAssets.Skin,
        SortedEmotes = sortedAssets.Emote,
        SortedMounts = sortedAssets.Mount,
        SortedPortals = sortedAssets.Portal,
        SortedEquipment = sortedAssets.Equipment,
        SortedAccessory = sortedAssets.Accessory,
        OrderedAssets = orderedAssets,

        Gamemodes = scope:Fallback(scope:KeyOf(logInfo, "Gamemodes"), {})
    }
end

export type State = typeof(processor())
return processor
