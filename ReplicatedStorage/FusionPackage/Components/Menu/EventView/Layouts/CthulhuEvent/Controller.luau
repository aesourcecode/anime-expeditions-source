local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local resolve = require(script.Parent.Resolve)

export type Properties = {
    EventStates: any,
    Now: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State)

    -- Event States
    local event = props.EventStates
    local now = props.Now or scope:ServerTime()

    -- Encounter States
    local weakness = scope:KeyOf(Dependencies.GameState, "CthulhuWeakness")
    local parameters = scope:KeyOf(Dependencies.GameState, "Parameters")

    return scope:Computed(function(use)
        local info = use(event.Info) or {}
        local parameters = use(parameters) or {}

        return resolve({
            Info = info,
            Now = use(now),
            IsActive = use(event.IsActive),
            WindowOpen = info.WindowOpen,
            Weakness = use(weakness),
            LobbyWeakness = info.CurrentWeakness,
            InEncounter = parameters.Gamemode == "CthulhuEvent" or parameters.MapName == "CthulhuEvent"
        })
    end)
end
