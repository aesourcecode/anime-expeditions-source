local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State)
    local sessionBoosts = scope:KeyOf(Dependencies.SessionData, "SessionBoosts")

    local boosts = {
        BannerLuckBoost = scope:KeyOf(sessionBoosts, "BannerLuckBoost"),
        BannerDiscount = scope:KeyOf(sessionBoosts, "BannerDiscount"),
        GameShinyBoost = scope:KeyOf(sessionBoosts, "GameShinyBoost"),
        BannerShinyBoost = scope:KeyOf(sessionBoosts, "BannerShinyBoost"),
        AFKChamberBoost = scope:KeyOf(sessionBoosts, "AFKChamberBoost")
    }
    local multipliers = {} :: { [keyof<typeof(boosts)>]: Fusion.Computed<number?> }
    local sources = {} :: { [keyof<typeof(boosts)>]: Fusion.Computed<{ [string]: number }> }

    for key, boostData in boosts do
        multipliers[key] = scope:KeyOf(boostData, "Total")
    end
    for key, boostData in boosts do
        sources[key] = scope:KeyOf(boostData, "Sources")
    end

    return {
        Multipliers = multipliers,
        Sources = sources
    }
end

export type State = typeof(processor())
return processor
