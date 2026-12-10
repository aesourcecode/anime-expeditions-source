local Map = {}

Map.MapType = "Raid"
Map.ProgressionIndex = 1

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Soul Reaper"
    },
    ["Basic 2"] = {
        ModelName = "Soul Footsoldier"
    },
    ["Elite 1"] = {
        ModelName = "Furyblade (Elite)" -- Ikkaku
    },
    ["Elite 2"] = {
        ModelName = "Tosen (Boss)", -- Yumichika
        DisplayName = "Silver Justice"
    },
    ["Elite 3"] = {
        ModelName = "Crimson Fang (Elite)" -- Renji
    },
    ["Boss 1"] = {
        ModelName = "Glam Reaper (Boss)"
    },
    ["Boss 2"] = {
        ModelName = "Gin (Boss)",
        DisplayName = "Silver Serpent"
    },
    ["Boss 3"] = {
        ModelName = "Kenpachi (Boss)",
        DisplayName = "Berserker"
    },
    ["Boss 4"] = {
        ModelName = "Ichigo (Boss)",
        DisplayName = "Reaper (Released)"
    }
}

Map.Difficulties = { "Hard" }

Map.Acts = {}
Map.ActProgression = {}

for _, actModule in script:GetChildren() do
    local act = require(actModule)
    Map.Acts[actModule.Name] = act
    if act.ProgressionIndex and not act.Hidden then
        Map.ActProgression[act.ProgressionIndex] = actModule.Name
    end
end

return Map
