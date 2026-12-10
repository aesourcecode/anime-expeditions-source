export type DropInfo = {
    EnemyName: string,
    Asset: string,
    Chance: number,
    Amount: number?,

    Gamemode: string?,
    Type: string?,
    MapName: string?,
    ActName: string?,
    Difficulty: string?,
    Pity: number?,
    PityPool: number?,
    FirstTimeReward: boolean?
}

export type Conditions = {
    Gamemode: string?,
    Type: string?,
    MapName: string?,
    ActName: string?,
    Difficulty: string?
}

local Gamemodes = require(script.Parent.Gamemodes)
local EnemyDrops = {}
EnemyDrops.Entries = {}

function EnemyDrops:GetDrops(modelName: string): { [number]: DropInfo }
    return self.Entries[modelName]
end

function EnemyDrops:GetSpecificDrops(modelName: string, conditions: Conditions?): { [number]: DropInfo }
    local allDrops = self.Entries[modelName] or {}
    local conditions = conditions or {}
    local output = {}

    local modeInfo = Gamemodes[conditions.Gamemode] or {}
    for _, dropInfo in allDrops do
        if modeInfo.ExclusiveEnemyDrops and dropInfo.Gamemode ~= conditions.Gamemode then
            continue
        end
        local isValid = true

        for key, requiredValue in conditions do
            if dropInfo[key] and dropInfo[key] ~= requiredValue then
                isValid = false
                break
            end
        end

        if not isValid then
            continue
        end
        table.insert(output, dropInfo)
    end
    return output
end

return EnemyDrops
