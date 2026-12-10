--[[

PlayerCooldowns

Owns a player's keyed debounce and pending state. Identifiers, the clock, scheduling and
number trimming are boundaries, so each owner's timers can run against a controlled
scheduler. Debounce and Pending dispatch to the owner's own setters, so overrides apply.

--]]

const t = require("@packages/t")

export type Boundaries = {
    Clock: () -> number,
    Delay: (number, () -> ()) -> any,
    GenerateId: () -> string,
    Trim: (number, number) -> number
}

export type Owner = {
    DebounceKeys: { [string]: any },
    DebounceTimes: { [string]: number },
    Maid: any,
    PendingKeys: { [string]: any },
    SetDebounce: (any, string, number) -> (),
    SetPending: (any, string, boolean) -> ()
}

const BOUNDARIES_CHECK = t.interface({
    Clock = t.callback,
    Delay = t.callback,
    GenerateId = t.callback,
    Trim = t.callback
})
const OWNER_CHECK = t.interface({
    DebounceKeys = t.table,
    DebounceTimes = t.table,
    PendingKeys = t.table
})

const PlayerCooldowns = {}

function PlayerCooldowns.pending(owner: Owner, key: string): boolean
    assert(OWNER_CHECK(owner))
    assert(t.string(key))

    if owner.PendingKeys[key] then
        return false
    end
    owner:SetPending(key, true)
    return true
end

function PlayerCooldowns.setPending(owner: Owner, key: string, value: boolean)
    assert(OWNER_CHECK(owner))
    assert(t.string(key))

    owner.PendingKeys[key] = value
end

function PlayerCooldowns.debounce(owner: Owner, key: string, debounceTime: number?, callback: (() -> ())?): boolean
    assert(OWNER_CHECK(owner))
    assert(t.string(key))
    assert(t.optional(t.number)(debounceTime))
    assert(t.optional(t.callback)(callback))

    if owner.DebounceKeys[key] then
        return false
    end
    if debounceTime then
        owner:SetDebounce(key, debounceTime)
    end
    if callback then
        callback()
    end
    return true
end

-- A newer debounce for the same key replaces the stored identifier, so an older timer
-- finishing late can never clear the newer one.
function PlayerCooldowns.setDebounce(owner: Owner, boundaries: Boundaries, key: string, debounceTime: number)
    assert(OWNER_CHECK(owner))
    assert(BOUNDARIES_CHECK(boundaries))
    assert(t.string(key))
    assert(t.number(debounceTime))

    const debounceId = boundaries.GenerateId()
    owner.DebounceKeys[key], owner.DebounceTimes[key] = debounceId, boundaries.Clock()
    owner.Maid[`Debounce_{key}`] = boundaries.Delay(debounceTime, function()
        if owner.DebounceKeys[key] == debounceId then
            owner.DebounceKeys[key], owner.DebounceTimes[key] = nil, nil
        end
    end)
end

-- Returns the elapsed time since the key's debounce started, or 0 without one.
function PlayerCooldowns.getDebounceElapsed(owner: Owner, boundaries: Boundaries, key: string): number
    assert(OWNER_CHECK(owner))
    assert(BOUNDARIES_CHECK(boundaries))
    assert(t.string(key))

    const startTime = owner.DebounceTimes[key]
    if startTime then
        return boundaries.Clock() - startTime
    end
    return 0
end

function PlayerCooldowns.getDebounceCooldown(
    owner: Owner,
    boundaries: Boundaries,
    key: string,
    debounceTime: number
): number?
    assert(OWNER_CHECK(owner))
    assert(BOUNDARIES_CHECK(boundaries))
    assert(t.string(key))
    assert(t.number(debounceTime))

    const startTime = owner.DebounceTimes[key]
    if not startTime then
        return 0
    end
    return boundaries.Trim(debounceTime - (boundaries.Clock() - startTime), 1)
end

return PlayerCooldowns
