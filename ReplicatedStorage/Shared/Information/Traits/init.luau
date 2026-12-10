local Traits = {}
Traits.TraitData = {}

Traits.RerollItem = "TraitReroll"
Traits.ItemsPerRoll = 1
Traits.RerollDebounce = 1 / 30

function Traits:GetTraitInfo(trait: string)
    if not self.TraitData[trait] then
        return
    end
    return self.TraitData[trait]
end

function Traits:GetTraitImage(trait: string)
    if not self.TraitData[trait] then
        return ""
    end
    return self.TraitData[trait].Image
end

function Traits:GetTraitGradient(trait: string)
    if not self.TraitData[trait] then
        return ColorSequence.new()
    end
    return self.TraitData[trait].Gradient
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        if not Traits.TraitData[child.Name] then
            local data = require(child)
            Traits.TraitData[child.Name] = data
        end
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Traits
