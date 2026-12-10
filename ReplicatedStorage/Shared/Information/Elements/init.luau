local TableUtils = require(game.ReplicatedStorage.Shared.Utils.Table)

export type ElementInfo = {
    Image: string,
    Gradient: ColorSequence,
    Multipliers: {
        [string]: number
    }
}

local Elements = {}
Elements.ElementData = {} :: { [string]: ElementInfo }
Elements.InvalidElements = { "Farm", "Buff" }

-- Return's a random element
function Elements:GetRandomElement(list: {}?, exclusion: {}?, seed: number?, random: Random?): string
    local exclusion = exclusion or {}
    exclusion = TableUtils.Extend(exclusion, Elements.InvalidElements)

    return TableUtils.GetRandom(list or self:GetAll(), exclusion, random or Random.new(seed))
end

-- Return's list of x amount of unique elements
function Elements:GetRandomUniqueElements(
    count: number?,
    list: {}?,
    exclusion: {}?,
    seed: number?,
    random: Random?
): { string }
    local exclusion = exclusion or {}
    exclusion = TableUtils.Extend(exclusion, Elements.InvalidElements)

    return TableUtils.GetRandomUnique(list or self:GetAll(), count, exclusion, random or Random.new(seed))
end

-- Return's dict of element and its resistance
function Elements:GiveElementResistance(
    elements: {},
    range: NumberRange?,
    random: Random?,
    isNegative: boolean?
): { [string]: number }
    local rng = random or Random.new()
    local range = range or NumberRange.new(10, 60)
    local resistances = {}
    for _, element in elements do
        local resistance = rng:NextInteger(range.Min, range.Max)
        resistance = isNegative and -resistance or resistance
        resistances[element] = resistance
    end
    return resistances
end

function Elements:IsValidElement(elementName: string): boolean
    if typeof(elementName) ~= "string" then
        return false
    end

    if not self.ElementData[elementName] then
        return false
    end

    if table.find(self.InvalidElements, elementName) then
        return false
    end

    return true
end

function Elements:GetAll(): { [number]: string }
    local output = {}
    for k in self.ElementData do
        table.insert(output, k)
    end
    return output
end

function Elements:GetAllValid(exclusion: { string }?): { string }
    local toRemove = if exclusion
        then TableUtils.Extend(Elements.InvalidElements, exclusion)
        else Elements.InvalidElements
    local output = TableUtils.Keys(Elements.ElementData)

    for _, value in toRemove do
        local index = table.find(output, value)
        if index then
            table.remove(output, index)
        end
    end
    return output
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        if not Elements.ElementData[child.Name] then
            local data = require(child)
            Elements.ElementData[child.Name] = data
        end
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Elements
