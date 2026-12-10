return function(data: { [string]: {} }, sheetData)
    local info = {
        Act = {},
        Map = {},
        Difficulty = {},
        Multiplayer = {},
        WaveJump = {},
        WaveScaling = {},
        BaseHealth = {},
        ModifiersScaling = {}
    }

    local rowKeys = {
        Act = 24,
        Map = 25,
        Difficulty = 26,
        Multiplayer = 27,
        WaveJump = 28,
        WaveScaling = 29
    }

    for key, row in rowKeys do
        for column = 3, 10 do
            local data = sheetData.rows[row].c[column] or {}
            local value = data.v

            if value then
                table.insert(info[key], value)
            end
        end
    end

    local rowKeys = {
        ["Basic 1"] = 1,
        ["Basic 2"] = 2,
        ["Elite 1"] = 3,
        ["Elite 2"] = 4,
        ["Elite 3"] = 5,
        ["Boss"] = 6
    }

    for enemyType, row in rowKeys do
        local data = sheetData.rows[row].c[2] or {}
        info.BaseHealth[enemyType] = data.v
    end

    local rowKeys = {
        Resistance = 31,
        NoFarms = 32,
        Mirror = 33,
        UpgradeCap = 34,
        ShortRange = 35,
        Speedy = 36,
        BossWaves = 37,
        Traitless = 38
    }

    for modifierName, row in rowKeys do
        local data = sheetData.rows[row].c[2] or {}
        info.ModifiersScaling[modifierName] = data.v
    end

    return info
end
