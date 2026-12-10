local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    ChallengeTypeProcessor = require(Package.Components.Processors.Map.ChallengeType),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal)
}

type Properties = {
    PortalID: Fusion.UsedAs<string>,
    PortalData: Fusion.UsedAs<{}>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local portalId = scope:KeyOf(props, "PortalID")
    local portalData = scope:KeyOf(props, "PortalData")
    local portalOwnerUserId = scope:KeyOf(props, "PortalOwnerUserId")
    local isOwner = scope:Computed(function(use)
        local portalOwnerUserId = use(portalOwnerUserId)
        return not portalOwnerUserId or portalOwnerUserId == Players.LocalPlayer.UserId
    end)
    local portalStates = scope:PortalProcessor({ ID = portalId, Data = portalData, IsHost = isOwner })

    local queueData = scope:Fallback(portalStates.QueueData, props)
    local mapStates = scope:MapProcessor(scope:Merge(queueData, {
        MapInfo = scope:Computed(function(use, scope: typeof(scope))
            local portalName = use(portalStates.Asset)
            return Dependencies.Information.Maps:GetMapData("Portal", portalName)
        end)
    }))

    return Utils.merge(mapStates, {
        Label = scope:Computed(function(use, scope: typeof(scope))
            local displayName = use(portalStates.DisplayName)
            local portalRarity = use(portalStates.Rarity)
            if portalRarity == "Secret" then
                return `{displayName} - {portalRarity}`
            end

            local portalTier = use(portalStates.Tier)
            return `{displayName} - Tier {portalTier}`
        end),
        GamemodeDisplayName = "Portal",
        GamemodeGradient = Constants.GamemodeGradients.Portal,

        GameModifiers = scope:KeyOf(portalStates.QueueData, "Modifiers"),
        EnemyResistances = scope:KeyOf(portalStates.QueueData, "Resistances"),
        Rewards = portalStates.Rewards
    })
end

export type State = typeof(processor())
return processor
