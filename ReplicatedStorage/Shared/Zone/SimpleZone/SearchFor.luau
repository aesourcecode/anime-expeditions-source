local function splitRecursiveProperty(name: string)
    local instanceSplit = name:split(".")

    name = instanceSplit[1]

    return name, #instanceSplit > 1 and table.concat(instanceSplit, ".", 2, #instanceSplit)
end

local function propertyChecker(part, mode, checkCondition, properties)
    for _, info in properties do
        local name = info.Name
        local value = info.Value
        local t = info.Type

        local name, recursiveProperty = splitRecursiveProperty(name)

        -- Dotted Parent paths recursively check the containing instance.
        if name == "Parent" and recursiveProperty then
            local parts = SearchFor({ part.Parent }, { { Name = recursiveProperty, Value = value, Type = t } }, mode)
            checkCondition(table.find(parts, part.Parent) ~= nil)
            continue
        end
        -- Dotted child paths retain the original part only when the child matches.
        if recursiveProperty then
            local child = part:FindFirstChild(name)
            if child then
                local parts = SearchFor({ child }, { { Name = recursiveProperty, Value = value, Type = t } }, mode)
                checkCondition(table.find(parts, child) ~= nil)
            else
                checkCondition(false)
            end
            continue
        end
        if t == "Tag" then
            checkCondition(part:HasTag(name))
            continue
        end
        if t == "Attribute" then
            local condition = part:GetAttribute(name) == value

            checkCondition(condition)
            continue
        end
        checkCondition(part[name] == value)
    end
end

function SearchFor(tableToSort, properties: any, mode: "And" | "Or")
    assert(mode ~= nil and (mode == "Or" or mode == "And"), "Bad mode argument.")

    local qualifiedParts = {}

    for i, part: BasePart in tableToSort do
        local doesNotMatch = false
        local matchesAny = false

        local function checkCondition(condition: any)
            if condition and mode == "Or" then
                matchesAny = true
            elseif not condition and mode == "And" then
                doesNotMatch = true
            end
        end

        propertyChecker(part, mode, checkCondition, properties)

        if (mode == "Or" and matchesAny) or (mode == "And" and not doesNotMatch) then
            table.insert(qualifiedParts, part)
        end
    end

    return qualifiedParts
end

return SearchFor
