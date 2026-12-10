local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)

local GameModifierClass = require(script.Parent.GameModifierClass)

local BossWaves = {}
BossWaves.__index = BossWaves
setmetatable(BossWaves, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, BossWaves))

function BossWaves.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), BossWaves)

    return self
end

function BossWaves.Initialize(self: Class)
    local bosses = {}

    local _gameParams = self.GameClass:GetParameters()
    local enemyTypes = self.GameClass:GetEnemyTypes()

    for enemyName in enemyTypes do
        if not string.find(enemyName, "Boss") then
            continue
        end
        table.insert(bosses, enemyName)
    end

    local newWaves = {}
    local actData = self.GameClass.ActData
    local waveCount = actData and #actData.Waves or 15
    local bossCount = 1

    for i = 1, waveCount do
        newWaves[i] = {
            { Type = bosses[bossCount], Count = 1, Modifiers = {} }
        }
        bossCount = (bossCount >= #bosses) and 1 or bossCount + 1
    end

    -- Overwrite GetWaveEnemies to spawn bosses only
    self.PreviousGetWaveEnemiesFn = self.GameClass.GetWaveEnemies
    self.GameClass.GetWaveEnemies = function(self, waveIndex: number)
        waveIndex = (waveIndex - 1) % waveCount + 1
        return newWaves[waveIndex] or {}
    end
end

function BossWaves.Destroy(self: Class)
    if self.PreviousGetWaveEnemiesFn then
        self.GameClass.GetWaveEnemies = self.PreviousGetWaveEnemiesFn
    end
    GameModifierClass.Destroy(self)
end

return BossWaves
