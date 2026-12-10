local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local BasePlayer = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.TowerOfGod.BasePlayer)

local TowerOfGod = {}
TowerOfGod.__index = TowerOfGod

type TowerOfGod = typeof(setmetatable(
    {} :: {
        TournamentClass: TournamentClass.Class
    },
    TowerOfGod
))
export type Class = TowerOfGod & GameClass.Class

function TowerOfGod.new(params: GameClass.Parameters?): Class
    local params = TowerOfGod.GetSanitizedParameters(params)
    local tournamentId = params.TournamentId
    local tournament = TournamentClass.Get(tournamentId)

    local tournamentInfo = tournament:GetTournamentInfo()
    local newParams = TableUtils.Reconcile(tournamentInfo, params)

    local floor = newParams.Floor or 1
    local startSeason = tournament.Parameters:GetCurrentSeason()
    newParams.TournamentId = tournamentId
    newParams.MapName = Information.Tournaments:GetRandomMapFromSeed(startSeason, floor, "Story", {
        "HuecoMundo"
    })
    newParams.Difficulty = "Hard"
    newParams.Floor = floor

    local self = setmetatable(GameClass.new(newParams) :: any, TowerOfGod) :: Class
    setmetatable(TowerOfGod, GameClass)
    self.Parameters = TableUtils.Merge(newParams, { ActName = params.ActName })

    if tournamentInfo.IsTraitless then
        newParams.GameModifiers = TableUtils.Merge(newParams.GameModifiers or {}, {
            Traitless = true
        })
    end

    self.TournamentClass = tournament
    self:SetParameters(TableUtils.Merge(self:GetParameters(), { ActName = params.ActName }))

    self.GameEnded:Connect(function(isVictory: boolean, endInfo: {})
        if not isVictory then
            return
        end
        local parameters = self:GetParameters()
        local players = self:GetPlayers()

        local host = self:GetAnyHost()
        local gamePlayerClass = host and self:GetGamePlayer(host)
        local hostGameStats = gamePlayerClass
            and {
                TotalTime = self:GetTime(),
                TotalDamage = gamePlayerClass and gamePlayerClass.Replica.Data.TotalDamage or 0,
                TotalKills = gamePlayerClass and gamePlayerClass.Replica.Data.TotalKills or 0,
                TotalYen = gamePlayerClass and gamePlayerClass.GamePlayerStats.TotalYenGained or 0
            }

        tournament:SubmitGameScore(players, parameters.Floor or 1, startSeason, hostGameStats)

        for _, player in players do
            tournament:ClaimMilestones(player)
        end
    end)

    self:UpdateMapData()

    return self
end

function TowerOfGod.GetFloorResistances(self: Class, floor: number?): { [string]: number }
    local floor = floor or 1
    return Information.TowerOfGod:BuildFloorResistances(floor)
end

-- Replace ActName to Floor number & Replaces MapName to TournamentId for rewards.
function TowerOfGod.GetCompletionParameters(self: Class, player: Player)
    local params = self:GetParameters()
    local floor = params.Floor or 1

    return TableUtils.Merge(params, {
        MapName = params.TournamentId,
        ActName = floor,
        Difficulty = `Season {self.TournamentClass.Parameters:GetCurrentSeason()}`
    })
end

-- Override GameClass.UpdateMapData to set floor resistances & the corresponding wave
-- data.
function TowerOfGod.UpdateMapData(self: Class)
    local parameters = self:GetParameters()
    local mapData = Information.Maps:GetMapData("Story", parameters.MapName) or {}

    -- Rotate which act (and therefore boss) each floor uses, seeded like the map pick
    local actProgression = mapData.ActProgression or {}
    local season = self.TournamentClass and self.TournamentClass.Parameters:GetCurrentSeason()
    local actName = season
            and Information.Tournaments:GetRandomActFromSeed(season, parameters.Floor or 1, actProgression)
        or actProgression[#actProgression]

    GameClass.UpdateMapData(
        self,
        TableUtils.Merge(parameters, {
            Gamemode = "Story",
            ActName = actName
        })
    )

    local floorResistances = self:GetFloorResistances(parameters.Floor)
    self:SetResistances(floorResistances)
end

-- function TowerOfGod.UpdateMapData(self: Class) local parameters = self:GetParameters()

--  local _, gamemode = Information.Maps:GetMapDataFallback(parameters.MapName, "Story")
--  local gamemodeClass = script.Parent.Parent:FindFirstChild(gamemode) and
--  require(script.Parent.Parent[gamemode]) or GameClass if gamemodeClass.UpdateMapData
--  then gamemodeClass.UpdateMapData(self) end

--  self.MapData = Information.Maps:GetMapData("Story", parameters.MapName)

--  local actProgression = self.MapData.ActProgression or {} local lastActName =
--  actProgression[#actProgression] local fallbackActData = lastActName and
--  Information.Maps:GetActData("Story", parameters.MapName, lastActName) or
--  Information.Maps:GetActData(self.MapData.MapType, parameters.MapName,
--  parameters.ActName)

--  warn(self.MapData, fallbackActData, actProgression) self.Waves = self.MapData.Waves or
--  (fallbackActData and fallbackActData.Waves) self:SetMaxWave(self.Waves and
--  #self.Waves)

--  local floorResistances = self:GetFloorResistances(parameters.Floor)
--  self:SetResistances(floorResistances) end

function TowerOfGod.SetFloor(self: Class, floor: number?)
    local floor = floor or 1

    local oldParameters = self:GetParameters()
    local startSeason = self.TournamentClass.Parameters:GetCurrentSeason()
    local newParameters = TableUtils.Merge(oldParameters, {
        Floor = floor,
        MapName = Information.Tournaments:GetRandomMapFromSeed(startSeason, floor, "Story", {
            "HuecoMundo"
        })
    })

    self:SetParameters(newParameters)
    self:UpdateMapData()
    self.MapClass:LoadMap()
    self.MapClass:SendPlayers(true)
    self:Restart()
end

-- Increase floor number for next stage.
function TowerOfGod.SetNextParameters(self: Class)
    local params = self:GetParameters()
    local parameters = TableUtils.Merge(params, {
        Floor = params.Floor + 1
    })

    local startSeason = self.TournamentClass.Parameters:GetCurrentSeason()
    parameters.MapName = Information.Tournaments:GetRandomMapFromSeed(startSeason, parameters.Floor, "Story", {
        "HuecoMundo"
    })

    self:SetParameters(parameters)
    self:UpdateMapData()
    self.MapClass:LoadMap()
    self.MapClass:SendPlayers(true)
end

function TowerOfGod.HasNextStage(self: Class)
    return true
end

-- Override GameClass.UpdateScaling
function TowerOfGod.UpdateScaling(self: Class)
    local parameters = table.clone(self:GetParameters() :: any)
    local tournamentId = self.TournamentClass:GetIdentifier()
    parameters.Type = tournamentId
    local scalingInfo: Types.MapScaling = Information.Maps:GetMapScaling(parameters)
    self.Scaling = scalingInfo
end

-- Override GameClass.GetMapScaling
function TowerOfGod.GetMapScaling(self: Class): number
    local parameters = self:GetParameters()
    local floor = parameters.Floor or 1
    local baseScaling = self.Scaling.Map[1] or 1
    local indexScaling = self.Scaling.Map[2] or 0
    return baseScaling * math.pow(floor, indexScaling)
end

-- Extend GameClass.GetEnemyHealth to scale based off floor
function TowerOfGod.GetEnemyHealth(self: Class, enemyInfo: EnemyClass.EnemyInfo?, waveIndex: number?)
    local parameters = self:GetParameters()
    local floor = parameters.Floor or 1

    local baseHealth = GameClass.GetEnemyHealth(self, enemyInfo, waveIndex)
    local multiplier = 1 + 0.03 * math.max(0, floor - 50)
    return math.round(baseHealth * multiplier)
end

-- Override GameClass.GetWaveScaling to change scaling formula function
-- TowerOfGod.GetWaveScaling(self: Class, wave: number?): number local wave = wave or
-- self:GetWave() local jumpModifier = self.Scaling.WaveJump[1] +
-- (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3])) local scalingFactor =
-- self.Scaling.WaveScaling[1] + (self.Scaling.WaveScaling[2] * math.pow(wave,
-- self.Scaling.WaveScaling[3])) return jumpModifier * scalingFactor end

-- Override GetEnemySpawnPath
function TowerOfGod.GetEnemySpawnPath(self: Class, batch: {})
    local parameters = self:GetParameters()
    local _, gamemode = Information.Maps:GetMapDataFallback(parameters.MapName, "Story")
    local gamemodeClass = script.Parent.Parent:FindFirstChild(gamemode) and require(script.Parent.Parent[gamemode])
        or GameClass

    if gamemodeClass.GetEnemySpawnPath then
        return gamemodeClass.GetEnemySpawnPath(self, batch)
    else
        return batch.Path or 1
    end
end

function TowerOfGod.GetEndScreenParameters(self: Class)
    local parameters = self:GetParameters()
    local floor = parameters.Floor or 1
    return {
        MapName = parameters.MapName,
        ActName = `Floor {floor}`,
        Difficulty = parameters.Difficulty,
        Gamemode = parameters.Gamemode,
        TournamentId = parameters.TournamentId,
        Floor = floor,
        Mode = parameters.Mode
    }
end

function TowerOfGod.SetHost(self: Class, player: Player)
    GameClass.SetHost(self, player)

    local currentParameters = self:GetParameters()
    local bracketData = self.TournamentClass.Parameters:GetPlayerTournamentData(player) or {}
    local highestFloor = bracketData.HighestScore or 0

    if currentParameters.Floor > highestFloor + 1 then
        self:SetFloor(highestFloor + 1)
    end
end

function TowerOfGod.VerifyAllPlayersCanPlay(self: Class)
    return true
end

-- function TowerOfGod.IsRestartDisabled(self: Class, isVictory: boolean): boolean return
-- true end

function TowerOfGod._CreateGamePlayer(self: Class, player: Player): BasePlayer.Class
    local parameters: BasePlayer.Parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = not self:IsActive(),
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    }

    return BasePlayer.new(player, parameters)
end

function TowerOfGod.GetSanitizedParameters(params: GameClass.Parameters): GameClass.Parameters
    local tournamentClass = TournamentClass.Get(params.TournamentId)
    assert(tournamentClass, `invalid TournamentId`)

    return {
        Floor = params.Floor,
        Gamemode = params.Gamemode,
        Host = params.Host,
        Players = params.Players,
        TournamentId = params.TournamentId
    }
end

return TowerOfGod
