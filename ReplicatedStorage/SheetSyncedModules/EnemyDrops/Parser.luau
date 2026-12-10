return function(data: { [string]: {} })
    local info = {}

    for _, dropInfo in data do
        local enemyName = dropInfo.EnemyName
        local assetName = dropInfo.Asset
        if typeof(enemyName) ~= "string" or enemyName == "" then
            continue
        end
        if typeof(assetName) ~= "string" or assetName == "" then
            continue
        end

        local sheetChance = tonumber(dropInfo.Chance)
        local chance = if sheetChance == nil then 100 else sheetChance * 100

        local entry = {
            EnemyName = enemyName,
            Asset = assetName,
            Chance = chance,

            Gamemode = dropInfo.Gamemode,
            Type = dropInfo.Type,
            MapName = dropInfo.MapName,
            ActName = dropInfo.ActName,
            Difficulty = dropInfo.Difficulty,

            Pity = tonumber(dropInfo.Pity),
            PityPool = tonumber(dropInfo.PityPool),
            FirstTimeReward = dropInfo.FirstTimeReward == true
        }

        if not info[enemyName] then
            info[enemyName] = {}
        end
        table.insert(info[enemyName], entry)
    end

    return info
end
