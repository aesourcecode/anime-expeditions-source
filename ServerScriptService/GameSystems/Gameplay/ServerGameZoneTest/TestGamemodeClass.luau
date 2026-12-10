local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local GameSettings = {
    StartingYen = 1_000_000,
    UnitManagement = true,
    YenManagement = true
}

local TestGamemode = {}
TestGamemode.__index = TestGamemode
setmetatable(TestGamemode, GameClass)

export type Class = GameClass.Class & typeof(setmetatable({}, TestGamemode))

function TestGamemode.new(params: GameClass.Parameters?): Class
    local params = TableUtils.Merge(params or {}, {
        Gamemode = "Lobby",
        MapName = "Testing Zone",
        LeaderboardDisabled = true
    })
    local self: Class = GameClass.new(params)
    setmetatable(self, TestGamemode)

    self:SetSettings(GameSettings)
    self:SetWave(nil)
    self:SetMaxWave(nil)
    self:SetBaseHealth(nil)
    self.Replica:Set({ "Active" }, true)

    local cooldowns = {}
    self.GamePlayerAdded:Connect(function(gamePlayer)
        gamePlayer:SetGameID(HttpService:GenerateGUID(false))
        gamePlayer:ToggleUnitManagement(true)
        gamePlayer.Replica:SetValues({}, {
            Health = 1_000_000,
            Speed = 3,
            Shield = 0
        })

        self.Maid:Add(gamePlayer.AbilityUsed:Connect(function(unitId, abilityName, cooldownClass)
            if not cooldowns[gamePlayer.Player] then
                cooldowns[gamePlayer.Player] = {}
            end

            table.insert(cooldowns[gamePlayer.Player], {
                UnitId = unitId,
                AbilityName = abilityName,
                Cooldown = cooldownClass
            })
        end))
    end)

    self.GamePlayerRemoved:Connect(function(player)
        if cooldowns[player] then
            for i, cooldownData in cooldowns[player] do
                local cooldown = cooldownData.Cooldown
                if cooldown and cooldown.Destroy then
                    cooldown:Destroy()
                end
            end
            cooldowns[player] = nil
        end
    end)

    return self
end

function TestGamemode.Start(self: Class)
    self:TrackGameTime()
    self:TrackSessionTime()
    self:SetCurrentGameState("InProgress")
end

-- function TestGamemode.GetTime(self: Class) end

function TestGamemode.Restart(self: Class) end

function TestGamemode.Next(self: Class) end

function TestGamemode.Lobby(self: Class, player: Player) end

function TestGamemode.UpdateMapData(self: Class) end

function TestGamemode.UpdateScaling(self: Class) end

function TestGamemode.AnnounceJoin(self: Class) end

function TestGamemode.AnnounceLeave(self: Class) end

function TestGamemode.ReplicateUnit(self: Class, unit: UnitClass.Class)
    local owner = unit:GetOwner()
    unit.Replica:Subscribe(owner)

    local unitName = unit:GetUnitName()
    UnitUtils:ProvideAllVFXAssets(owner, unitName)

    self.UnitAdded:Fire(unit)
    unit.Destroying:Once(function()
        self.UnitRemoved:Fire(unit)
    end)
end

function TestGamemode.ReplicatePhantom(self: Class, unit: UnitClass.Class)
    local owner = unit:GetOwner()
    unit.Replica:Subscribe(owner)
end

function TestGamemode.ReplicateClone(self: Class, unit: UnitClass.Class)
    local owner = unit:GetOwner()
    unit.Replica:Subscribe(owner)
end

function TestGamemode.ReplicateEnemy(self: Class, enemy: EnemyClass.Class)
    self.EnemyAdded:Fire(enemy)

    self.Replica:Set({ "EnemyCount" }, self.Replica.Data.EnemyCount + 1)

    enemy.Destroyed:Once(function()
        self.Replica:Set({ "EnemyCount" }, self.Replica.Data.EnemyCount - 1)
        self.EnemyRemoved:Fire(enemy)
    end)
end

function TestGamemode.ReplicateSummon(self: Class, summon: EnemyClass.Class)
    self.SummonAdded:Fire(summon)

    self.Maid:GiveTask(summon.Destroyed:Once(function()
        self.SummonRemoved:Fire(summon)
    end))
end

-- Spawns an enemy with the passed parameters. Supports player-specific enemies.
function TestGamemode.SpawnEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?, player: Player?)
    local gamePlayer = self:GetGamePlayer(player)
    local enemyInfo: EnemyClass.EnemyInfo = enemyInfo or {}

    local newEnemy = GameClass.SpawnEnemy(
        self,
        TableUtils.Merge(enemyInfo, {
            GameID = gamePlayer and gamePlayer:GetGameID()
        })
    )
    newEnemy.Replica:Subscribe(player)
    gamePlayer.Maid:GiveTask(newEnemy)
    return newEnemy
end

function TestGamemode.SpawnCustomEnemy(self: Class, newEnemy: EnemyClass.Class, player: Player?)
    local gamePlayer = self:GetGamePlayer(player)

    newEnemy.Replica:Subscribe(player)
    gamePlayer.Maid:GiveTask(newEnemy)
    return newEnemy
end

function TestGamemode.SpawnSummon(self: Class, enemyInfo: EnemyClass.EnemyInfo?, player: Player?)
    local gamePlayer = self:GetGamePlayer(player)
    local enemyInfo: EnemyClass.EnemyInfo = enemyInfo or {}

    local newEnemy = GameClass.SpawnSummon(
        self,
        TableUtils.Merge(enemyInfo, {
            GameID = gamePlayer and gamePlayer:GetGameID()
        })
    )
    newEnemy.Replica:Subscribe(player)
    gamePlayer.Maid:GiveTask(newEnemy)
    return newEnemy
end

function TestGamemode.Request_SetHealth(self: Class, player: Player, value: unknown)
    assert(GeneralUtils:VerifyNumber(value, 1, 99999999), `invalid value {value}`)

    local gamePlayer = self:GetGamePlayer(player)
    gamePlayer.Replica:Set({ "Health" }, value)
end

function TestGamemode.Request_SetSpeed(self: Class, player: Player, value: unknown)
    assert(GeneralUtils:VerifyNumber(value, 0, 10), `invalid value {value}`)

    local gamePlayer = self:GetGamePlayer(player)
    gamePlayer.Replica:Set({ "Speed" }, value)
end

function TestGamemode.Request_SetShield(self: Class, player: Player, value: unknown)
    assert(GeneralUtils:VerifyNumber(value, 0, 1000), `invalid value {value}`)

    local gamePlayer = self:GetGamePlayer(player)
    gamePlayer.Replica:Set({ "Shield" }, value)
end

function TestGamemode.Destroy(self: Class) end

return TestGamemode
