local Maps = require(script.Parent:WaitForChild("Maps"))

local Enemies = {}

Enemies.List = {} :: {
    [string]: {
        ModelName: string,
        DisplayName: string,
        Type: string,
        Rarity: string,

        Maps: {
            [string]: {
                MapName: string,
                Gamemodes: { string }
            }
        },
        Gamemodes: { string },
        EnemyType: string,
        TypeKey: string
    }
}

Enemies.EnemyIndexChance = {
    ["Basic"] = 10,
    ["Flying"] = 20,
    ["Elite"] = 20,
    ["Boss"] = 30
}

Enemies.EnemyScale = {
    ["Basic"] = 0.5,
    ["Flying"] = 0.5,
    ["Elite"] = 0.6,
    ["Boss"] = 0.8
}

Enemies.EnemySpeed = {
    ["Basic"] = 2.4,
    ["Elite"] = 2.4 * (1 - 0.15),
    ["Boss"] = 2.4 * (1 - 0.30)
}

Enemies.StatusEffectApplyCap = {
    ["Boss"] = {
        ["HardCrowdControl"] = 10
    }
}

Enemies.EnemyTypeRarities = {
    ["Basic"] = "Rare",
    ["Flying"] = "Rare",
    ["Elite"] = "Legendary",
    ["Boss"] = "Secret"
}

function Enemies:GetEnemyTypeKey(input: string): string
    local index = string.find(input, "%s")
    if index then
        return string.sub(input, 1, index - 1)
    end
    return input
end

function Enemies:GetApplyCapInfo(enemyType: string): { [string]: number? }
    return Enemies.StatusEffectApplyCap[enemyType] or {}
end

function Enemies:GetDefaultEnemySpeed(enemyType: string): number
    return Enemies.EnemySpeed[enemyType] or Enemies.EnemySpeed.Basic
end

function Enemies:GetDisplayName(modelName: string): string?
    return Enemies.List[modelName] and Enemies.List[modelName].DisplayName
end

function Enemies:GetRarity(enemyType: string): string
    local typeKey = self:GetEnemyTypeKey(enemyType)
    return self.EnemyTypeRarities[typeKey] or self.EnemyTypeRarities.Basic
end

function Enemies:GetIndexChance(typeKey: string): number
    return self.EnemyIndexChance[typeKey] or 5
end

function Enemies:GetEnemyScale(typeKey: string): number
    return self.EnemyScale[typeKey]
end

for gamemode, gamemodeMaps in Maps.MapData do
    for mapName, mapInfo in gamemodeMaps do
        local toCheck = { mapInfo.EnemyTypes }

        if mapInfo.FactionEnemyTypes then
            for _, factionEnemyTypes in mapInfo.FactionEnemyTypes do
                table.insert(toCheck, factionEnemyTypes)
            end
        end

        for _, enemyTypes in toCheck do
            for enemyType, mapEnemyInfo in enemyTypes do
                local modelName = mapEnemyInfo.ModelName
                if not modelName then
                    continue
                end

                local enemyInfo = Enemies.List[modelName]
                if not enemyInfo then
                    enemyInfo = {
                        ModelName = modelName,
                        DisplayName = mapEnemyInfo.DisplayName or modelName,
                        Type = "Enemy",
                        Rarity = Enemies:GetRarity(enemyType),

                        Maps = {},
                        EnemyType = enemyType,
                        TypeKey = Enemies:GetEnemyTypeKey(enemyType),
                        Hidden = mapEnemyInfo.Hidden
                    }
                    Enemies.List[modelName] = enemyInfo
                elseif mapEnemyInfo.Hidden then
                    enemyInfo.Hidden = true
                end

                local mapGamemodeInfo = enemyInfo.Maps[mapName]
                if not mapGamemodeInfo then
                    mapGamemodeInfo = {
                        MapName = mapName,
                        Gamemodes = {}
                    }
                    enemyInfo.Maps[mapName] = mapGamemodeInfo
                end
                if not table.find(mapGamemodeInfo.Gamemodes, gamemode) then
                    table.insert(mapGamemodeInfo.Gamemodes, gamemode)
                end
            end
        end
    end
end

return Enemies
