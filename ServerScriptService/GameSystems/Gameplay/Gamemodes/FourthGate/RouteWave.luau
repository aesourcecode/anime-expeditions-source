-- Assign a route once per batch so warnings and every enemy agree. Clone the wave: shared
-- sheet data must remain reusable by later attempts.
return function(wave, activePaths, waveIndex)
    local batchIndex = waveIndex - 1
    local function routeBatch(batch)
        local routed = table.clone(batch)
        if type(batch[1]) == "table" then
            for index, nestedBatch in ipairs(batch) do
                routed[index] = routeBatch(nestedBatch)
            end
            routed.Path = routed[1].Path
        elseif batch.Path ~= nil then
            assert(table.find(activePaths, batch.Path), `Fourth Gate path {batch.Path} is not active.`)
        elseif string.match(batch.Type or "", "^Boss") then
            routed.Path = 1
        else
            routed.Path = activePaths[batchIndex % #activePaths + 1]
            batchIndex += 1
        end
        return routed
    end

    local routedWave = table.clone(wave)
    for index, batch in ipairs(wave) do
        routedWave[index] = routeBatch(batch)
    end
    return routedWave
end
