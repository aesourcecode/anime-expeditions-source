local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

export type Properties = {
    PartyData: Fusion.UsedAs<Types.PartyData?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local localQueueData = scope:GetState("LocalPartyQueueData")
    local rawPartyData = scope:Fallback(props.PartyData, Dependencies.PartyData)

    local partyData = scope:Fallback(props.PartyData, Dependencies.PartyData, {
        Leader = Players.LocalPlayer,
        Players = {
            Players.LocalPlayer
        },
        QueueData = localQueueData
    })
    local leader = scope:KeyOf(partyData, "Leader")
    local queueData = scope:KeyOf(partyData, "QueueData")
    local hasQueueData = scope:IsFilled(queueData)
    local maxPlayers = scope:Fallback(scope:KeyOf(partyData, "MaxPlayers"), scope:KeyOf(localQueueData, "MaxPlayers"))

    return {
        Data = partyData,
        IsInParty = scope:IsValid(rawPartyData, "table"),

        Players = scope:KeyOf(partyData, "Players"),
        MaxPlayers = maxPlayers,
        Leader = leader,
        IsLeader = scope:IsEqual(leader, Players.LocalPlayer),
        IsPublic = scope:KeyOf(partyData, "IsPublic"),
        IsStartDisabled = scope:KeyOf(partyData, "StartDisabled"),

        QueueData = queueData,
        HasQueueData = hasQueueData
    }
end
export type State = typeof(processor())
return processor
