-- // Types

export type EncounterResultEntry = {
    Type: string,
    [any]: any
}

export type EncounterResolution = {
    Description: string,
    TargetNodeTypes: { string }?,
    Result: { EncounterResultEntry }
}

export type EncounterOutcome = {
    Weight: number,
    Value: number?,
    TargetNodeTypes: { string }?,
    Description: string,
    Result: { EncounterResultEntry }
}

export type EncounterBranch = {
    Label: string?,
    Description: string?,

    Price: number?,

    Currency: string?,
    DC: number?,

    BonusThreshold: number?,
    BonusValue: number?,
    BonusCondition: { Type: string, Threshold: number, Value: number }?,

    TargetNodeTypes: { string }?,
    Outcomes: { EncounterOutcome }?,
    Success: EncounterResolution?,
    Fail: EncounterResolution?
}

export type EncounterData = {
    Unit: string,

    Weight: number,
    SpawnMaps: { string }?,

    Speak: EncounterBranch?,
    Barter: EncounterBranch?,
    Engage: EncounterBranch?
}

type Encounters = { [string]: EncounterData }

--[[
    little explanation:
    if u want to add a new npc, just create a new module script as a child of **THIS** script here,
    u can also see the types above (EncounterResultEntry, EncounterOutcome, EncounterBranch, EncounterData),

    but little explanation:

    Unit = the actual unit name (we use this to spawn the npc model using the npcclass)
    Weight = chance of this npc spawns
    Speak, Barter, Engage = 3 possible interaction (them all are OPTIONAL)
    Result = list of {Type = ..., arg = value}, its whats gonna happen when u pick that option, the handlers are here: ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionEncounterResults
    Engage.Fail can have the TargetNodeTypes and it means apply this on the next node of one of these types (like assault, defense)

    idk if ill keep updating this thing or if ill delete, idk its a test for now ig
]]

-- // Set Encounters

local Encounters: Encounters = {}

for _, v in script:GetChildren() do
    Encounters[v.Name] = require(v)
end

return Encounters
