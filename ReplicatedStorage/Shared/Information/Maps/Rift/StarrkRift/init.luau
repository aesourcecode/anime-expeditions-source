local Map = {}

Map.MapType = "Rift"
Map.ProgressionIndex = 1

Map.EnemyTypes = {
    ["Basic 1"] = {
        ModelName = "Hollow"
    },
    ["Basic 2"] = {
        ModelName = "Gillian",
        DisplayName = "Hollow Giant"
    },
    ["Elite 1"] = {
        ModelName = "Adjuchas (Elite)",
        DisplayName = "Hollow Beast"
    },
    ["Elite 2"] = {
        ModelName = "Vasto Lorde (Elite)",
        DisplayName = "Hollow Lord"
    },
    ["Elite 3"] = {
        ModelName = "Arrancar (Elite)",
        DisplayName = "Masked Warrior"
    },
    ["Boss 1"] = {
        ModelName = "Ulquiorra (Boss)",
        DisplayName = "Black Heart"
    },
    ["Boss 2"] = {
        ModelName = "Starrk (Boss)",
        DisplayName = "Wolf"
    },
    ["RiftGateCore"] = {
        ModelName = "RiftGateCore",
        DisplayName = "Gate Core",
        -- Not a normal index enemy: TypeKey is not in IndexRewards
        -- (Basic/Elite/Boss/Flying).
        Hidden = true
    }
}

Map.Difficulties = { "Hard" }

Map.Acts = {}
Map.ActProgression = {}

for _, ActModule in script:GetChildren() do
    local act = require(ActModule)
    Map.Acts[ActModule.Name] = act
    if act.ProgressionIndex then
        Map.ActProgression[act.ProgressionIndex] = ActModule.Name
    end
end

return Map
