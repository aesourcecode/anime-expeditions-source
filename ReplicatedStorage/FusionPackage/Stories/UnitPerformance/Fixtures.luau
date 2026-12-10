local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

-- UI Labs data only. Nothing is written to Dependencies or player replicas.
return function(count: number?)
    local assets = peek(Dependencies.Assets) or {}
    local names = { "Goku", "Ichigo", "Rukia", "Ichiraku", "Guts", "Hinata" }
    local rows = {}
    for index = 1, count or 12 do
        local asset = names[(index - 1) % #names + 1]
        local info = peek(assets[asset])
        local farm = index % 6 == 4
        local damage = if farm then 0 else math.floor(3400000 / index)
        local id = tostring(100 + index)
        rows[id] = {
            ID = id,
            Name = info and info.DisplayName or asset,
            Asset = asset,
            OwnerID = if index % 4 == 0 then 2 else 1,
            OwnerName = if index % 4 == 0 then "Teammate" else "Player",
            Upgrade = index % 8,
            IsFarm = farm,
            Damage = damage,
            DPS = math.floor(damage / 42),
            Kills = if farm then 0 else math.floor(240 / index),
            Assists = if farm then 0 else index * 3,
            Yen = if farm then index * 3750 else 0
        }
    end
    return rows
end
