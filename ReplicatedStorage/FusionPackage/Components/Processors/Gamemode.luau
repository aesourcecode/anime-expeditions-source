local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    EventId: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local eventId = props.EventId or ""
    local gamemodeInfo = scope:KeyOf(Dependencies.Information.Gamemodes, props.Gamemode)

    local gamemodeMaps = scope:Computed(function(use, scope: typeof(scope))
        local Maps = use(Dependencies.Information.Maps) or {}
        local gamemode = use(props.Gamemode)

        if Maps.GetOrderedMaps then
            return Maps:GetOrderedMaps(gamemode)
        end
    end)
    local mapCount = scope:Computed(function(use, scope: typeof(scope))
        local gamemodeMaps = use(gamemodeMaps) or {}
        return #gamemodeMaps
    end)

    local completedMaps = scope:KeyOf(Dependencies.PlayerData, "CompletedMaps", props.Gamemode)
    local currentMap = scope:Computed(function(use, scope: typeof(scope))
        local maps = Dependencies.Information.Maps
        local gamemodeMaps = use(gamemodeMaps)

        if #gamemodeMaps > 0 then
            local completedMaps = use(completedMaps) or {}
            local gamemode = use(props.Gamemode)
            for mapIndex, mapName in gamemodeMaps do
                local completedActs = completedMaps[mapName]
                if not completedActs then
                    return mapName
                end

                local mapData = maps.MapData[gamemode][mapName]
                local actProgression = mapData.ActProgression or {}

                for actIndex, actName in actProgression do
                    if not completedActs[actName] then
                        return mapName
                    end
                end
            end
            return gamemodeMaps[#gamemodeMaps]
        end
    end)

    local completedMapCount = scope:Computed(function(use, scope: typeof(scope))
        local maps = Dependencies.Information.Maps
        local gamemodeMaps = use(gamemodeMaps) or {}
        local completedMapsData = use(completedMaps) or {}
        local gamemode = use(props.Gamemode)

        local count = 0

        for _, mapName in gamemodeMaps do
            local completedActs = completedMapsData[mapName]
            if not completedActs then
                break
            end

            local mapData = maps.MapData[gamemode][mapName]
            local actProgression = mapData.ActProgression or {}
            local mapFullyDone = true

            for _, actName in actProgression do
                if completedActs[actName] then
                    continue
                end

                mapFullyDone = false
                break
            end

            if not mapFullyDone then
                break
            end

            count += 1
        end

        return count
    end)

    local gamemodeCompletion = scope:Computed(function(use, scope: typeof(scope))
        local completedMapsData = use(completedMaps) or {}
        local gamemodeMaps = use(gamemodeMaps) or {}
        local gamemode = use(props.Gamemode)
        local totalClearedActs, totalActs = 0, 0

        for _, mapName in gamemodeMaps do
            local mapData = Dependencies.Information.Maps:GetMapData(gamemode, mapName)
            local actProgression = mapData.ActProgression or {}
            local completedActs = completedMapsData[mapName]

            if #actProgression <= 0 then
                totalActs += 1
                if completedActs then
                    totalClearedActs += 1
                end
                continue
            end

            totalActs += #actProgression

            if not completedActs then
                continue
            end

            for _, actName in actProgression do
                if not completedActs[actName] then
                    continue
                end
                totalClearedActs += 1
            end
        end
        return totalClearedActs / math.max(totalActs, 1)
    end)

    return {
        DisplayName = scope:Switch(props.Gamemode)(Constants.GamemodeDisplayNames, props.Gamemode),
        Label = scope:Switch(props.Gamemode)({
            Story = "Progressive",
            Raid = "Difficult",
            Challenge = "Reward",
            Tournament = "Competitive",
            GlobalTournament = "Competitive Infinite",
            -- Expedition = "Special",
            Sandbox = "Testing",
            CthulhuEvent = "Event",
            Default = "Special"
        }),
        Gradient = scope:Switch(props.Gamemode)(Constants.GamemodeGradients),
        RequiredLevel = scope:KeyOf(gamemodeInfo, "RequiredLevel"),
        RequiredRole = scope:KeyOf(gamemodeInfo, "RequiredRole"),

        Maps = gamemodeMaps,
        MapCount = mapCount,
        CurrentMap = currentMap,
        Completion = gamemodeCompletion,
        MapLocked = scope:KeyOf(gamemodeInfo, "MapLocked"),
        NextAllowed = scope:KeyOf(gamemodeInfo, "NextAllowed"),
        MaxPlayers = scope:Fallback(
            scope:KeyOf(Dependencies.Information.Events, eventId, "MaxPlayers"),
            scope:KeyOf(gamemodeInfo, "MaxPlayers"),
            scope:KeyOf(Dependencies.Information.Maps, "DefaultMaxPlayers")
        ),

        Rewards = scope:Switch(props.Gamemode)({
            Story = {
                "Gem",
                "Gold",
                "SpriteGrey"
            },
            Raid = {
                "RaidToken",
                "Gem"
            },
            Challenge = {
                "TraitReroll",
                "SpriteRainbow",
                "StatReroll"
            },
            Expedition = {
                "ExpeditionCoin",
                "EquipmentScrap"
            },
            Tournament = {
                "TraitReroll",
                "Crown"
            },
            GlobalTournament = {
                "TraitReroll",
                "Crown"
            },
            CthulhuEvent = {
                "CthulhuMount"
            }
        })
    }
end
