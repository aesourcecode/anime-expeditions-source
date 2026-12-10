-- Shared by the runtime and Particle Studio. Evaluated on config changes, not per frame.
local AllocationPolicy = {}
local SAFETY_LIMIT = 10000
local STARTUP_SECONDS = 0.25
local STARTUP_LIMIT = 32

export type Settings = {
    AllocationMode: ("Auto" | "Manual")?,
    MaxParticles: number?,
    MaxSpawnPerStep: number?,
    Preallocate: number?,
    HoldLimit: number?,
    EmissionMode: ("Continuous" | "Burst" | "Duration")?,
    Rate: number?,
    Lifetime: (number | NumberRange)?,
    LifetimeMode: ("Expire" | "Hold")?,
    BurstCount: number?,
    EmissionDuration: number?
}

export type Budget = {
    Automatic: boolean,
    MaxParticles: number,
    MaxSpawnPerStep: number,
    Preallocate: number,
    HardLimit: number,
    HoldLimit: number,
    UnboundedHold: boolean,
    ExpectedPeak: number,
    Limited: boolean
}

local function number(value: number?, fallback: number, minimum: number, maximum: number, name: string): number
    local result = if value == nil then fallback else value
    assert(
        type(result) == "number" and result == result and result >= minimum and result <= maximum and result < math.huge,
        name .. " is outside its finite allowed range"
    )
    return result
end

local function integer(value: number?, fallback: number, minimum: number, maximum: number, name: string): number
    local result = number(value, fallback, minimum, maximum, name)
    assert(result % 1 == 0, name .. " must be an integer")
    return result
end

function AllocationPolicy.Resolve(config: Settings): Budget
    local mode = config.AllocationMode or "Auto"
    assert(mode == "Auto" or mode == "Manual", "AllocationMode must be Auto or Manual")
    local emission = config.EmissionMode or "Continuous"
    assert(emission == "Continuous" or emission == "Burst" or emission == "Duration", "Unknown EmissionMode")
    local lifetimeMode = config.LifetimeMode or "Expire"
    assert(lifetimeMode == "Expire" or lifetimeMode == "Hold", "Unknown LifetimeMode")
    local rate = number(config.Rate, 8, 0, 1000000, "Rate")
    local duration = number(config.EmissionDuration, 1, 0, 3600, "EmissionDuration")
    local burst = integer(config.BurstCount, 8, 0, 1000000, "BurstCount")
    local lifetime = config.Lifetime
    local lifeMin = if typeof(lifetime) == "NumberRange" then lifetime.Min else lifetime
    local lifeMax = if typeof(lifetime) == "NumberRange" then lifetime.Max else lifetime
    local minimum = number(lifeMin, 1, 0.001, math.huge, "Lifetime")
    local maximum = number(lifeMax, 1, 0.001, math.huge, "Lifetime")
    assert(minimum <= maximum, "Lifetime minimum exceeds maximum")

    local savedCapacity = integer(config.MaxParticles, 128, 1, SAFETY_LIMIT, "MaxParticles")
    local savedSpawn = integer(config.MaxSpawnPerStep, 64, 1, SAFETY_LIMIT, "MaxSpawnPerStep")
    local savedPreallocate = integer(config.Preallocate, 0, 0, SAFETY_LIMIT, "Preallocate")
    -- An endless Hold emitter has no lifetime-based steady state. Retain its old explicit
    -- ceiling as a migration fallback, without retaining its old pool size.
    local holdLimit = integer(config.HoldLimit, savedCapacity, 1, SAFETY_LIMIT, "HoldLimit")
    local unboundedHold = lifetimeMode == "Hold" and emission == "Continuous" and rate > 0
    local initial = if emission == "Continuous" then 0 else burst
    local window = if lifetimeMode == "Hold" then math.huge else maximum
    if emission == "Duration" then
        window = math.min(window, duration)
    end
    if emission == "Burst" or rate == 0 then
        window = 0
    end

    local expectedPeak = initial
    if unboundedHold then
        expectedPeak = holdLimit
    elseif window > 0 then
        -- Use the maximum lifetime, not its average. One slot of timing headroom avoids a
        -- boundary rounding error becoming a missing particle.
        expectedPeak += math.ceil(rate * window) + 1
    end
    local hardLimit = if unboundedHold then holdLimit else SAFETY_LIMIT
    local capacity = math.clamp(expectedPeak, 1, hardLimit)
    local startup = initial
    if window > 0 then
        startup += math.ceil(rate * math.min(window, STARTUP_SECONDS))
    end
    local preallocate = math.min(startup, capacity, STARTUP_LIMIT)

    if mode == "Manual" then
        assert(savedPreallocate <= savedCapacity, "Preallocate cannot exceed MaxParticles")
        capacity = savedCapacity
        preallocate = savedPreallocate
        hardLimit = savedCapacity
    end
    return {
        Automatic = mode == "Auto",
        MaxParticles = capacity,
        -- Keep the legacy 64-attempt floor for deterministic StartTime catch-up. Failed,
        -- already-expired births consume a lifetime RNG draw, not a GUI.
        MaxSpawnPerStep = if mode == "Auto" then math.max(64, capacity) else savedSpawn,
        Preallocate = preallocate,
        HardLimit = hardLimit,
        HoldLimit = holdLimit,
        UnboundedHold = unboundedHold,
        ExpectedPeak = expectedPeak,
        Limited = expectedPeak > capacity
    }
end

return table.freeze(AllocationPolicy)
