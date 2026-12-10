local BatchSpawnDuration = 5 -- seconds of spawning
local BatchSpawnDelay = 5 -- seconds of nothing

local Constants = {
    MainPathIndex = 1,
    GateOpenDelay = 15,
    RelocateChargeCap = 1, -- per unit charge, not a shared pool
    BatchSpawnDuration = BatchSpawnDuration,
    BatchSpawnDelay = BatchSpawnDelay,
    EnemySpawnCount = BatchSpawnDuration * 2,
    HealthBarOffset = 5.5,
    HealthBarScale = 3,
    HealthBarDistance = 1000
}

return Constants
