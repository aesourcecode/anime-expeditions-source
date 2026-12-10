-- Independent Fourth Gate defaults. AllScaling rows with Gamemode = FourthGate override
-- these through the normal sheet pipeline. The 2x placeholder is baked into BaseHealth,
-- so it is never applied again by an encounter overlay.
local function stage(baseHealth, act, map, difficulty)
    return {
        BaseHealth = baseHealth,
        Act = { act },
        Map = { map },
        Difficulty = difficulty,
        Multiplayer = { 0.5, 0.5 },
        WaveJump = { 1, 0.2, 3 },
        WaveScaling = { 1.12 },
        ModifiersScaling = {},
        EnemyHP = {}
    }
end

return {
    ["Act 1"] = stage({
        ["Basic 1"] = 34,
        ["Basic 2"] = 44,
        ["Elite 1"] = 60,
        ["Elite 2"] = 74,
        ["Elite 3"] = 84,
        Boss = 100
    }, 1, 162, { 2 }),
    ["Act 2"] = stage({
        ["Basic 1"] = 34,
        ["Basic 2"] = 44,
        ["Elite 1"] = 60,
        ["Elite 2"] = 74,
        ["Elite 3"] = 84,
        Boss = 100
    }, 1.3, 162, { 2 }),
    ["Act 3"] = stage({
        ["Basic 1"] = 100,
        ["Basic 2"] = 130,
        ["Elite 1"] = 190,
        ["Elite 2"] = 230,
        ["Elite 3"] = 260,
        Boss = 350
    }, 2.5, 18, { 1 })
}
