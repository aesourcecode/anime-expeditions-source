local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)
local MapClass = require(script.MapClass)

local VillainInvasion = {}
VillainInvasion.__index = VillainInvasion

type VillainInvasion = typeof(setmetatable({} :: {}, VillainInvasion))

export type Class = VillainInvasion & GameClass.Class

function VillainInvasion.new(params: GameClass.Parameters?): Class
    local self = setmetatable(BaseGamemode.new(params, MapClass) :: any, VillainInvasion) :: Class
    setmetatable(VillainInvasion, BaseGamemode)

    task.defer(function()
        print(params)
        self:Initialize()
    end)

    return self
end

function VillainInvasion.Initialize(self: Class)
    if not self.MapClass:IsLoaded() then
        self.MapClass.MapLoaded:Wait()
    end
    self:ToggleAllMapPaths()
    self:SendRequiredAssetWarning()
end

function VillainInvasion.SendRequiredAssetWarning(self: Class)
    local function warnAssets(gamePlayer: GamePlayerClass.Class)
        local hasRequiredAssets = self:HasRequiredAssets(gamePlayer.Player)
        if not hasRequiredAssets then
            gamePlayer:SendGameWarning({
                Text = "No Crow Relic",
                SubText = `You will not receive any rewards for clearing this stage!`,
                Duration = 6,
                UseOsTime = true
            })
        end
    end
    for player, gamePlayer in self.GamePlayers do
        warnAssets(gamePlayer)
    end
    self.GamePlayerAdded:Connect(warnAssets)
end

function VillainInvasion.GetUsedPaths(self: Class): { number }
    local usedPaths = {}
    for key, value in self.ActData.Waves do
        if typeof(value) ~= "table" then
            continue
        end

        for i, v in value do
            local pathIndex = v.Path
            if pathIndex and not table.find(usedPaths, pathIndex) then
                table.insert(usedPaths, pathIndex)
            end
        end
    end
    return usedPaths
end

function VillainInvasion.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    GameClass.UpdateMapData(self, parameters)
    self:ToggleAllMapPaths()
end

function VillainInvasion.ToggleAllMapPaths(self: Class)
    local usedPaths = self:GetUsedPaths()

    for pathIndex = 1, 4 do
        local hasPath = table.find(usedPaths, pathIndex) ~= nil
        self:ToggleMapPath(pathIndex, hasPath)
    end
end

function VillainInvasion.GetFaction(self: Class): string
    local parameters = self:GetParameters()
    local mapData = Information.Maps:GetMapData(parameters.Gamemode, parameters.MapName)
    local actIndex = table.find(mapData.ActProgression, parameters.ActName)
    return mapData.OrderedFactions[actIndex]
end

function VillainInvasion.GetEnemyNameFromType(self: Class, enemyType: string, faction: string?)
    local faction = self:GetFaction()
    local baseEnemyTypes = self.MapData.FactionEnemyTypes[faction]
    local enemyInfo = baseEnemyTypes[enemyType] or {}
    return enemyInfo.DisplayName or enemyInfo.ModelName or enemyType
end

function VillainInvasion.GetModelNameFromType(self: Class, enemyType: string, faction: string?)
    local faction = self:GetFaction()
    local baseEnemyTypes = self.MapData.FactionEnemyTypes[faction]
    local enemyInfo = baseEnemyTypes[enemyType] or {}
    return enemyInfo.ModelName or enemyInfo.DisplayName or "Example"
end

function VillainInvasion.ToggleMapPath(self: Class, pathIndex: number, visible: boolean)
    local map = self.MapClass:GetMap()
    local pathModel = map and pathIndex and map:FindFirstChild(`Path{pathIndex}`)
    if not pathModel then
        return
    end

    for _, part in pathModel:GetChildren() do
        part.Transparency = visible and 0 or 1
        part.CanCollide = visible
        part.CanQuery = visible
        part.CanTouch = visible
    end

    if visible then
        self.MapClass:EnablePath(pathIndex)
    else
        self.MapClass:DisablePath(pathIndex)
    end
end

function VillainInvasion.IsRestartDisabled(self: Class)
    local parameters = self:GetParameters()
    if parameters.ActName ~= "Crow" then
        return
    end

    local host = self:GetHost()
    if not host then
        return true
    end

    local playerClass = PlayerClasses[host]
    if not playerClass then
        return
    end

    if playerClass:GetAssetAmount("CrowRelic") < 1 then
        return true
    end
end

-- Change BattlepassEXP to Villain's
function VillainInvasion.ModifyEnemySpawnInfo(
    self: Class,
    info: EnemyClass.EnemyInfo,
    faction: string?
): EnemyClass.EnemyInfo
    return TableUtils.Merge(info, {
        BattlepassEXP = "VillainBattlepassEXP",
        BattlepassExpDropRate = 0.05
    })
end

-- Override GameClass.HasNextStage to prevent players from clicking next into Crow act, as
-- normally players require at least 4 relics to enter
function VillainInvasion.HasNextStage(self: Class): boolean
    local parameters = self:GetParameters()
    if parameters.ActName == "Act 3" then
        return false
    end
    return GameClass.HasNextStage(self)
end

return VillainInvasion
