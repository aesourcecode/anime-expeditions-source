local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

local function processor(scope: Fusion.Scope, eventId: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State, Components)

    local baseEventInfo = scope:KeyOf(Dependencies.Information.Events, eventId)
    local catalogEventInfo = scope:KeyOf(Dependencies.EventInfo, eventId)
    local catalogInfo = scope:Output(Utils.mergeMeta, baseEventInfo, catalogEventInfo)
    local serverEventInfo = scope:Fallback(scope:KeyOf(Dependencies.EventData, eventId, "Info"), {})
    local eventInfo = scope:Output(Utils.mergeMeta, catalogInfo, serverEventInfo)

    return eventInfo
end

export type State = typeof(processor())
return processor
