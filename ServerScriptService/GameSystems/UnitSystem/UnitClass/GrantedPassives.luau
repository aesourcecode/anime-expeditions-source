-- Passives and abilities granted at runtime (e.g. by a transformation), on top of the
-- ones the unit's base stats list. Unit.GetPassives / Unit.GetAbilities read these, so a
-- grant survives every UpdatePassives / UpdateAbilities refresh until it is revoked.
local GrantedPassives = {}

export type Kind = "Passives" | "Abilities"

-- [unit] = { Passives = { [name]: count }, Abilities = { [name]: count } }
local grantsByUnit = setmetatable({}, { __mode = "k" })

local function getCounts(unit, kind: Kind): { [string]: number }
    local grants = grantsByUnit[unit]
    if not grants then
        grants = { Passives = {}, Abilities = {} }
        grantsByUnit[unit] = grants
    end
    return grants[kind]
end

-- Counted, so two sources granting the same name keep it until both revoke
function GrantedPassives.Grant(unit, kind: Kind, name: string): () -> ()
    local counts = getCounts(unit, kind)
    counts[name] = (counts[name] or 0) + 1

    local revoked = false
    return function()
        if revoked then
            return
        end
        revoked = true

        local current = counts[name]
        if not current then
            return
        end
        counts[name] = if current > 1 then current - 1 else nil
    end
end

function GrantedPassives.Get(unit, kind: Kind): { string }
    local grants = grantsByUnit[unit]
    local output = {}
    if not grants then
        return output
    end

    for name in grants[kind] do
        table.insert(output, name)
    end
    table.sort(output)
    return output
end

return GrantedPassives
