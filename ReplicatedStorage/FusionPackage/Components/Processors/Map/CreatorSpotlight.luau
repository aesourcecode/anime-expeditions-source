local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    EventProcessor = require(Package.Components.Processors.Event)
}

local function processor(scope: Fusion.Scope, queueData: Fusion.UsedAs<Types.QueueData?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local eventId = scope:KeyOf(queueData, "EventId")
    local actName = scope:KeyOf(queueData, "ActName")
    local eventStates = scope:EventProcessor({ EventId = eventId })

    local mapInfo = scope:Computed(function(use, scope: typeof(scope))
        local eventId = use(eventId)
        return Dependencies.Information.Maps:GetMapData("Event", eventId)
    end)
    local mapStates = scope:MapProcessor(scope:Merge(queueData, {
        MapInfo = mapInfo,
        ActInfo = scope:Computed(function(use, scope: typeof(scope))
            local actName = use(actName)
            if actName then
                local eventId = use(eventId)
                return Dependencies.Information.Maps:GetActData("Event", eventId, actName)
            end
            return use(mapInfo)
        end)
    }))
    local creatorName = scope:TKeyOf(eventStates.Info, { "CreatorName" }, eventStates.Player.DisplayName)

    return Utils.merge(mapStates, {
        GamemodeDisplayName = eventStates.DisplayName,
        GamemodeGradient = eventStates.Gradient,

        Label = scope:Computed(function(use, scope: typeof(scope))
            local creatorName = use(creatorName)
            return `{creatorName}'s Trial`
        end)
    })
end

export type State = typeof(processor())
return processor
