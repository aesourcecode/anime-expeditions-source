-- Presentation only. Entry remains authoritative on the existing event server.

export type Input = {
    Info: any,
    Now: number,
    IsActive: boolean?,
    WindowOpen: boolean?,
    Weakness: string?,
    LobbyWeakness: string?,
    InEncounter: boolean?
}

export type ViewModel = {
    Availability: string,
    Timer: string,
    CanEnter: boolean,
    EntryText: string,
    WeaknessTitle: string,
    WeaknessDescription: string,
    WeaknessKnown: boolean
}

local names = {
    Summons = "Summons",
    Burn = "Burn",
    Bleed = "Bleed",
    Crit = "Critical Hits",
    FollowUp = "Follow-up Attacks",
    Physical = "Physical Damage",
    Magical = "Magic Damage"
}

local function duration(seconds: number): string
    seconds = math.max(0, math.ceil(seconds))

    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

return function(input: Input): ViewModel
    local info = input.Info or {}
    local availability, timer, canEnter = "Availability Unknown", "Schedule unavailable", false
    local now = input.Now

    if input.IsActive == false then
        availability, timer = "Event Unavailable", "Outside the event schedule"
    elseif
        type(now) == "number"
        and type(info.IsPlayWindowOpen) == "function"
        and type(info.GetNextWindowTime) == "function"
        and type(info.DespawnInterval) == "number"
    then
        local ok, scheduledOpen, nextWindow = pcall(function()
            return info:IsPlayWindowOpen(now), info:GetNextWindowTime(now)
        end)

        if ok and type(nextWindow) == "number" then
            if scheduledOpen then
                canEnter = input.IsActive == true and input.WindowOpen == true and type(info.QueueData) == "table"
                availability = if canEnter then "The Ancient One Has Risen" else "Checking Availability"
                timer = "Window Closes In " .. duration(nextWindow + info.DespawnInterval - now)
            else
                availability = "The Ancient One Is Dormant"
                timer = "Rises In " .. duration(nextWindow - now)
            end
        end
    end

    local weakness = if input.InEncounter then input.Weakness else input.LobbyWeakness
    local name = if weakness then names[weakness] else nil
    local unknownKey = input.InEncounter and input.Weakness ~= nil and name == nil

    return {
        Availability = availability,
        Timer = timer,
        CanEnter = canEnter,
        EntryText = if canEnter
            then "Enter Encounter"
            else if availability == "Checking Availability"
                then "Awaiting Availability"
                else "Encounter Unavailable",
        WeaknessTitle = name or (if unknownKey then "Weakness Unavailable" else "Revealed In Battle"),
        WeaknessDescription = if name
            then "+20% damage from " .. string.lower(name) .. (if input.InEncounter
                then ". This weakness lasts for the encounter."
                else ". Locked when your encounter begins.")
            else "The active weakness is revealed when the encounter begins.",
        WeaknessKnown = name ~= nil
    }
end
