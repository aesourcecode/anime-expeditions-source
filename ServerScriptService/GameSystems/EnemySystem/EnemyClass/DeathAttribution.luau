-- Server-only counters. This deliberately does not fire gameplay/passive signals or alter
-- takedown, quest, drop, or player-leaderboard attribution.
local DeathAttribution = {}

local function root(unit)
    local seen = {}
    while unit and unit.PerformanceOwner and not seen[unit] do
        seen[unit] = true
        local parent = unit.PerformanceOwner
        if not parent.Replica or parent.Replica.Destroyed then
            break
        end
        unit = parent
    end
    return unit
end

function DeathAttribution.Capture(enemy, currentHealth, newHealth, source)
    -- Death is deferred; another attack may arrive after health reaches zero. Only the
    -- hit that actually depleted health can become the finisher.
    if currentHealth > 0 then
        enemy.PerformanceFinisher = if newHealth < 1 then { Source = source } else nil
    end
end

function DeathAttribution.Record(units, source, damageByID)
    local participants = {}
    local killer
    for unit in units do
        if (damageByID[unit.ID] or 0) <= 0 then
            continue
        end
        local owner = root(unit)
        if owner and owner.Replica and not owner.Replica.Destroyed then
            participants[owner] = true
            if source ~= nil and tostring(unit.ID) == tostring(source) then
                killer = owner
            end
        end
    end

    for unit in participants do
        if unit == killer then
            unit:SetKills(unit:GetKills() + 1)
        else
            unit:SetAssists(unit:GetAssists() + 1)
        end
    end
end

return DeathAttribution
