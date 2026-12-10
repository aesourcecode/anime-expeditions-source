local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)
local HalloweenDoorsInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors)
local HalloweenTrickPlayer = require(script.HalloweenTrickPlayer)

-- Trick stages are short Story remaps: keep early waves + the act boss as the finale.
local MaxWave = 10

local HalloweenTrick = {}
HalloweenTrick.__index = HalloweenTrick

type HalloweenTrick = typeof(setmetatable({} :: {}, HalloweenTrick))
export type Class = HalloweenTrick & GameClass.Class

function HalloweenTrick.new(params: GameClass.Parameters?): Class
    local self = setmetatable(BaseGamemode.new(params) :: any, HalloweenTrick) :: Class
    setmetatable(HalloweenTrick, BaseGamemode)

    self:UpdateMapData()
    return self
end

function HalloweenTrick.ApplyStarterHotbar(self: Class, gamePlayer)
    self:SetTeamMode(gamePlayer, HalloweenDoorsInfo.TeamModes[1])
    gamePlayer.Replica:Set({ "UnitPurchaseCount" }, 0)
end

-- Own loads the saved team. Preset gets a fresh copy, so nothing in the match can write
-- to HotbarInfo.
function HalloweenTrick.SetTeamMode(self: Class, gamePlayer, teamMode: string)
    -- A phantom keeps its own unit data and would still be placed at game start.
    for _, phantom in gamePlayer.GamePhantoms do
        phantom:Destroy()
    end

    gamePlayer.Replica:Set({ "TeamMode" }, teamMode)
    gamePlayer.HotbarClass:SetTeamMode(teamMode)
    if teamMode == "Own" then
        gamePlayer.HotbarClass:Reset()
    else
        gamePlayer.HotbarClass:SetTeam(TableUtils.Copy(HalloweenDoorsInfo.HotbarInfo, true))
    end
    gamePlayer:ToggleUnitManagement((not self:IsActive()) or teamMode == "Own")
end

-- The team toggle above the hotbar. Only allowed before the game starts.
function HalloweenTrick.Request_SetTeamMode(self: Class, player: Player, teamMode: string)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer or not table.find(HalloweenDoorsInfo.TeamModes, teamMode) then
        return
    end
    if self:IsActive() or self:GetCurrentGameState() ~= "InProgress" then
        return
    end
    if
        gamePlayer.Replica.Data.TeamMode == teamMode
        or not gamePlayer.PlayerClass:Debounce("HalloweenTrickTeamMode", 0.2)
    then
        return
    end
    if teamMode == "Own" and not next(gamePlayer.PlayerClass:GetHotbarData()) then
        gamePlayer.PlayerClass:SendWarning("You don't have any units equipped!")
        return
    end

    self:SetTeamMode(gamePlayer, teamMode)
end

function HalloweenTrick._CreateGamePlayer(self: Class, player: Player)
    local parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = not self:IsActive(),
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self :: index<index<index<GameClass.Class, "GamePlayers">, Player>, "GameClass">
    }
    return HalloweenTrickPlayer.new(player, parameters)
end

function HalloweenTrick._AddGamePlayer(self: Class, player: Player)
    local gamePlayer = GameClass._AddGamePlayer(self, player)
    self:ApplyStarterHotbar(gamePlayer)
    return gamePlayer
end

-- Sheet AllScaling uses Gamemode HalloweenTrick
function HalloweenTrick.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "HalloweenTrick"
    GameClass.UpdateScaling(self, parameters)
end

function HalloweenTrick.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    -- Use Story map/act wave tables (there is no Maps/HalloweenTrick folder).
    parameters.Gamemode = "Story"
    BaseGamemode.UpdateMapData(self, parameters)

    local defaultWaves = self.Waves or (self.ActData and self.ActData.Waves)
    if not defaultWaves or #defaultWaves == 0 then
        return
    end

    if #defaultWaves <= MaxWave then
        self.Waves = defaultWaves
        self:SetMaxWave(#self.Waves)
        return
    end

    local modifiedWaves = table.clone(defaultWaves)
    -- Story acts will use boss on last wave
    local bossWave = table.remove(modifiedWaves)

    -- Drop the latest non-boss waves until only MaxWave - 1 remain, then reinsert boss.
    while #modifiedWaves > MaxWave - 1 do
        table.remove(modifiedWaves)
    end

    table.insert(modifiedWaves, bossWave)
    self.Waves = modifiedWaves
    self:SetMaxWave(#self.Waves)
end

function HalloweenTrick.IsRestartDisabled(self: Class): boolean
    return true
end

-- The Settings menu still offers Restart here: say why nothing happens, and stop before
-- GameClass.Request_Restart marks the game busy
function HalloweenTrick.Request_Restart(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if playerClass then
        playerClass:SendWarning("You can't restart this stage!")
    end
end

return HalloweenTrick
