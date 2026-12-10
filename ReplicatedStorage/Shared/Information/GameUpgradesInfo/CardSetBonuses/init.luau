local Bonuses = {}

for _, module in script:GetChildren() do
    local setBonuses = require(module)
    for key, info in setBonuses do
        Bonuses[key] = info
    end
end

return Bonuses
