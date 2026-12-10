local TableUtils = require(game.ReplicatedStorage.Shared.Utils.Table)

local Archetypes = {}
Archetypes.ArchetypeData = {}
Archetypes.InvalidArchetypes = { "Psychic" }

-- Return's a random archetype
function Archetypes:GetRandomArchetype(list: {}?, exclusion: {}?, seed: number?, random: Random?): string
    local exclusion = exclusion or {}
    exclusion = TableUtils.Extend(exclusion, Archetypes.InvalidArchetypes)
    return TableUtils.GetRandom(list or self:GetAll(), exclusion, random or Random.new(seed))
end

-- Return's list of x amount of unique archetypes
function Archetypes:GetRandomUniqueArchetypes(
    count: number?,
    list: {}?,
    exclusion: {}?,
    seed: number?,
    random: Random?
): { string }
    local exclusion = exclusion or {}
    exclusion = TableUtils.Extend(exclusion, Archetypes.InvalidArchetypes)
    return TableUtils.GetRandomUnique(list or self:GetAll(), count, exclusion, random or Random.new(seed))
end

-- Return's dict of archetype and its resistance
function Archetypes:GiveArchetypeResistance(
    archetypes: {},
    range: NumberRange?,
    random: Random?,
    isNegative: boolean?
): { [string]: number }
    local rng = random or Random.new()
    local range = range or NumberRange.new(10, 60)
    local resistances = {}
    for _, archetype in archetypes do
        local resistance = rng:NextInteger(range.Min, range.Max)
        resistance = isNegative and -resistance or resistance
        resistances[archetype] = resistance
    end
    return resistances
end

function Archetypes:GetAll(): { [number]: string }
    local output = {}
    for k in self.ArchetypeData do
        table.insert(output, k)
    end
    return output
end

function Archetypes:GetAllValid(): { string }
    local output = TableUtils.Keys(Archetypes.ArchetypeData)
    for _, value in Archetypes.InvalidArchetypes do
        local index = table.find(output, value)
        if index then
            table.remove(output, index)
        end
    end
    return output
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        if not Archetypes.ArchetypeData[child.Name] then
            local data = require(child)
            Archetypes.ArchetypeData[child.Name] = data
        end
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Archetypes
