-- Named values that passives and abilities use to tune each other (e.g. an ability
-- doubling a passive's values). Every source adds its own entry and gets a cleanup back,
-- so sources stack in any order and removing one never disturbs the others.
local UnitModifiers = {}

export type Mode = "Sum" | "Product" | "Latest"

type Entry = { Value: number }

-- [unit] = { [key]: { Entry } }, oldest first
local modifiersByUnit = setmetatable({}, { __mode = "k" })

function UnitModifiers.Add(unit, key: string, value: number): () -> ()
    local modifiers = modifiersByUnit[unit]
    if not modifiers then
        modifiers = {}
        modifiersByUnit[unit] = modifiers
    end

    local entries = modifiers[key]
    if not entries then
        entries = {}
        modifiers[key] = entries
    end

    local entry: Entry = { Value = value }
    table.insert(entries, entry)

    return function()
        local index = table.find(entries, entry)
        if not index then
            return
        end

        table.remove(entries, index)
        if #entries == 0 and modifiers[key] == entries then
            modifiers[key] = nil
        end
    end
end

-- Sum: entries added together (default 0). Product: multiplied (default 1). Latest: the
-- most recently added entry (default nil)
function UnitModifiers.Get(unit, key: string, mode: Mode): number?
    local modifiers = modifiersByUnit[unit]
    local entries = modifiers and modifiers[key]

    if mode == "Latest" then
        local latest = entries and entries[#entries]
        return latest and latest.Value
    end

    local output = if mode == "Product" then 1 else 0
    if not entries then
        return output
    end

    for _, entry in entries do
        if mode == "Product" then
            output *= entry.Value
        else
            output += entry.Value
        end
    end
    return output
end

return UnitModifiers
