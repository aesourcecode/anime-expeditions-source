local Cards = {}

for _, module in script:GetChildren() do
    local cards = require(module)
    for key, info in cards do
        info.Upgrade = key

        Cards[key] = info
    end
end

return Cards
