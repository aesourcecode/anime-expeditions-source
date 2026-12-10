-- Turns one infinite wave into Soul Furnace batches: bosses on the mode's cadence, and
-- the basic/elite composition spread across every open lane. Produces independent
-- batches; never edits the existing infinite wave tables.
local State = require(script.Parent.State)

local Waves = {}
export type Batch = { [any]: any }

local function copy(value: any): any
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, child in value do
        result[key] = copy(child)
    end
    return result
end

-- Infinite waves can nest batch groups; spawn order is kept.
local function flatten(sequence: { Batch }, result: { Batch }): { Batch }
    for _, batch in sequence do
        if type(batch[1]) == "table" then
            flatten(batch, result)
        else
            table.insert(result, batch)
        end
    end
    return result
end

function Waves.Build(
    baseWave: { Batch },
    waveIndex: number,
    pathCount: number,
    minibosses: boolean,
    spawnPercent: number
): { Batch }
    assert(waveIndex >= 1 and waveIndex % 1 == 0, "Invalid wave")
    assert(pathCount >= 3 and pathCount <= 6 and pathCount % 1 == 0, "Invalid path count")
    assert(spawnPercent > 0 and spawnPercent % 1 == 0, "Invalid spawn percent")

    local isBossWave = waveIndex % 10 == 0
    local isMinibossWave = minibosses and waveIndex % 5 == 0
    -- The boss lane moves to the next path every 5 waves.
    local bossPath = (waveIndex // 5 - 1) % pathCount + 1

    local output: { Batch } = {}
    local function add(batch: Batch, path: number, count: number)
        local routed = copy(batch)
        routed.Path = path
        routed.Count = count
        table.insert(output, routed)
    end

    -- Fractional enemies left over from earlier lanes, in hundredths of an enemy.
    -- Starting at half rounds the wave total to the nearest enemy, and the dropped
    -- enemies rotate across lanes instead of always coming off path 1.
    local remainder = 50
    local spawnedBoss = false
    local spawnedMiniboss = false

    for _, batch in flatten(baseWave, {}) do
        local enemyClass = State.GetEnemyClass(batch.Type or "")
        local count = batch.Count or 1
        -- Imported infinite groups can hold bosses off the mode's cadence; skip those.
        if enemyClass == "Boss" then
            if isBossWave then
                add(batch, bossPath, count)
                spawnedBoss = true
            end
        elseif enemyClass == "Miniboss" then
            if isMinibossWave then
                add(batch, bossPath, count)
                spawnedMiniboss = true
            end
        else
            -- Every open lane gets the batch. Basics are thinned to spawnPercent; elites
            -- always spawn whole (100% leaves the remainder untouched).
            local percent = if enemyClass == "Elite" then 100 else spawnPercent
            for path = 1, pathCount do
                remainder += count * percent
                local laneCount = remainder // 100
                remainder -= laneCount * 100
                if laneCount > 0 then
                    add(batch, path, laneCount)
                end
            end
        end
    end

    if isBossWave and not spawnedBoss then
        add({ Type = "Boss" }, bossPath, 1)
    end
    if isMinibossWave and not spawnedMiniboss then
        add({ Type = "Miniboss" }, bossPath, 1)
    end
    return output
end

return Waves
