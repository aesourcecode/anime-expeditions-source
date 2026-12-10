type Registry = { read ElementData: { [string]: unknown } }

local Elements = {}
Elements.ElementData = {}

function Elements.GetRandomElement(
    self: Registry & { read GetAll: (Registry) -> { string } },
    list: { string }?,
    exclusion: { string }?,
    seed: number?
): string?
    const rng = Random.new(seed)
    local elements = list or {}
    if #elements <= 0 then
        elements = self:GetAll()
    end
    if exclusion then
        for _, element in exclusion do
            const index = table.find(elements, element)
            if index then
                table.remove(elements, index)
            end
        end
    end
    if #elements <= 0 then
        return nil
    end

    return elements[rng:NextInteger(1, #elements)]
end

function Elements.GetAll(self: Registry): { string }
    local output = {}
    for k in self.ElementData do
        table.insert(output, k)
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
