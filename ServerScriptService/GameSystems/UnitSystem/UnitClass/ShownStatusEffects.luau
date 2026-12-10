-- Status effects a unit shows in its unit view at runtime (e.g. a Bleed its attacks gain
-- from a transformation), on top of the ones its upgrade stats list. Every source adds
-- its own entry and gets a cleanup back; the most recent entry for an effect is the one
-- shown, and removing it falls back to the previous one.
local ShownStatusEffects = {}

type Entry = { Data: { [string]: any } }

-- [unit] = { [effectName]: { Entry } }, oldest first
local entriesByUnit = setmetatable({}, { __mode = "k" })

local function replicate(unit, effectName: string, entries: { Entry })
    if not next(unit) or unit.IsDestroying then
        return
    end

    local latest = entries[#entries]
    unit.Replica:Set({ "StatusEffects", effectName }, latest and table.clone(latest.Data))
end

function ShownStatusEffects.Show(unit, effectName: string, data: { [string]: any }?): () -> ()
    local effects = entriesByUnit[unit]
    if not effects then
        effects = {}
        entriesByUnit[unit] = effects
    end

    local entries = effects[effectName]
    if not entries then
        entries = {}
        effects[effectName] = entries
    end

    local entry: Entry = { Data = data or {} }
    table.insert(entries, entry)
    replicate(unit, effectName, entries)

    return function()
        local index = table.find(entries, entry)
        if not index then
            return
        end

        table.remove(entries, index)
        if #entries == 0 and effects[effectName] == entries then
            effects[effectName] = nil
        end
        replicate(unit, effectName, entries)
    end
end

return ShownStatusEffects
