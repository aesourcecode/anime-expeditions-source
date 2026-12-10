local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local InfiniteGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)
local PathPlacement = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.PathPlacement)
local RaidGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Raid)

local SandboxPlayer = require(script.SandboxPlayer)

export type SandboxEnemyInfo = {
    Name: string,
    Health: number?,
    HealthMultiplier: number?,
    Speed: number?,
    SpeedMultiplier: number?,
    Shield: number?,
    Amount: number?,
    Modifiers: {}
}

local Sandbox = {}
Sandbox.__index = Sandbox

setmetatable(Sandbox, InfiniteGamemode)

type Sandbox = typeof(setmetatable(
    {} :: {
        GamePlayers: { [Player]: SandboxPlayer.Class },
        WavesToggled: Signal.Signal<boolean>
    },
    Sandbox
))
export type Class = Sandbox & InfiniteGamemode.Class

function Sandbox.new(params: GameClass.Parameters?): Class
    local params: GameClass.Parameters = TableUtils.Merge(params or {}, {
        Difficulty = "Hard",
        Settings = {
            StartingYen = 1000000,
            UnitManagement = true,
            YenManagement = true
        }
    })

    assert(Information.Maps:GetSandboxSelection(params.MapName, params.ActName), "Invalid Sandbox map or act")
    local self = setmetatable(InfiniteGamemode.new(params) :: any, Sandbox) :: Class

    self.WavesToggled = Signal.new()
    self.Maid:GiveTask(self.WavesToggled)

    local elementalMultipliers = {}
    for _, element in Information.Elements:GetAll() do
        elementalMultipliers[`{element}Multiplier`] = 1
    end

    self.Replica:SetValues(
        {},
        TableUtils.Merge({
            WavesEnabled = false,
            ForcedPlayerCount = 1,
            EnemyVisibility = true
        }, elementalMultipliers)
    )

    self:UpdateMapData()

    return self
end

function Sandbox.IsWavesEnabled(self: Class): boolean
    return self.Replica.Data.WavesEnabled
end

function Sandbox.IsEnemyVisibilityEnabled(self: Class): boolean
    return self.Replica.Data.EnemyVisibility
end

function Sandbox.SelectModifier(self: Class, modifier: string)
    if not self.GameModifiers:Get(modifier) then
        self.GameModifiers:AddModifier(modifier)
    else
        self.GameModifiers:RemoveModifier(modifier)
    end
end

function Sandbox.ClearModifiers(self: Class)
    self.GameModifiers:RemoveAll()
end

function Sandbox.GetEnemyInfoFromType(self: Class, enemyType: string)
    local baseInfo = GameClass.GetEnemyInfoFromType(self, enemyType)
    local mapData = self.MapData or {}
    local actData = self.ActData or {}
    local faction = mapData.OrderedFactions and mapData.OrderedFactions[actData.ProgressionIndex]
    local factionTypes = faction and mapData.FactionEnemyTypes and mapData.FactionEnemyTypes[faction]
    local factionInfo = factionTypes and factionTypes[enemyType]
    if not factionInfo then
        return baseInfo
    end

    return TableUtils.Merge(baseInfo or {}, factionInfo)
end

function Sandbox.ModifyEnemySpawnInfo(self: Class, info: EnemyClass.EnemyInfo): EnemyClass.EnemyInfo
    local clone = table.clone(info)
    clone.Sandbox = true
    return clone
end

function Sandbox.GetMultiplayerScaling(self: Class)
    if self.ForcedPlayerCount then
        return self.Scaling.Multiplayer[1] + (self.Scaling.Multiplayer[2] * self.ForcedPlayerCount)
    end
    return GameClass.GetMultiplayerScaling(self)
end

function Sandbox.UpdateScaling(self: Class)
    local parameters = self:GetParameters()

    return GameClass.UpdateScaling(
        self,
        TableUtils.Merge(parameters, {
            Gamemode = "Infinite"
        })
    )
end

function Sandbox.UpdateMapData(self: Class, selection: {}?, scaling: Types.MapScaling?)
    local parameters = self:GetParameters()
    local selection = selection or Information.Maps:GetSandboxSelection(parameters.MapName, parameters.ActName)
    assert(selection, `Invalid Sandbox map or act: {parameters.MapName}`)

    self.MapData = selection.MapData
    self.ActData = selection.ActData
    self.Waves = selection.Waves
    self:SetMaxWave(nil)

    if scaling then
        -- SelectMap supplies scaling validated before changing parameters.
        self.Scaling = scaling
    else
        -- Initial setup keeps existing scaling if sheet data is not ready yet.
        self:UpdateScaling()
    end
    self:ConnectResistances()
    -- Active Sandbox modifiers belong to the session; map switches preserve them.
end

function Sandbox.SelectMap(self: Class, gamemode: string, mapName: string, actName: string?): (boolean, string?)
    if typeof(gamemode) ~= "string" or typeof(mapName) ~= "string" then
        return false
    end
    if actName ~= nil and typeof(actName) ~= "string" then
        return false
    end

    local selection = Information.Maps:GetSandboxSelection(mapName, actName)
    if not selection or selection.MapType ~= gamemode then
        return false
    end

    local oldParameters = self:GetParameters()
    local newParameters = TableUtils.Merge(oldParameters, {
        MapName = mapName,
        ActName = actName
    })

    newParameters.ActName = actName
    local scaling = Information.Maps:GetMapScaling(TableUtils.Merge(newParameters, {
        Gamemode = "Infinite"
    }))
    if typeof(scaling) ~= "table" or next(scaling) == nil then
        return false, "Scaling is not available for this map yet."
    end

    self:SetParameters(newParameters)
    self:UpdateMapData(selection, scaling)
    self:ClearEntities()
    self:ClearUnits()
    self.MapClass:LoadMap()
    self.MapClass:SendPlayers(true)
    return true
end

-- Extend default GameClass.CanWaveSkip behavior
function Sandbox.CanWaveSkip(self: Class, wave: number): boolean
    if not self:IsWavesEnabled() then
        return false
    end
    return GameClass.CanWaveSkip(self, wave)
end

function Sandbox.CanPlayerFish(self: Class, player: Player): (boolean, string?)
    return false, "Fishing is disabled in Sandbox!"
end

function Sandbox.GetSandboxEnemyInfo(self: Class, enemyInfo: SandboxEnemyInfo): EnemyClass.EnemyInfo
    local waveIndex = self:GetWave()
    local enemyName = enemyInfo.ModelName
    local enemyType = Information.Enemies.List[enemyName] and Information.Enemies.List[enemyName].EnemyType
    if not enemyName or not enemyType then
        return
    end

    local mockBatch = { Type = enemyType, Speed = 2.4 }
    local defaultHealth = self:GetEnemyHealth(mockBatch, waveIndex)
    local healthScaling = self:GetHealthScaling(waveIndex)
    local path = self:GetEnemySpawnPath(mockBatch)

    local health = math.clamp(
        enemyInfo.Health or ((defaultHealth * healthScaling) * (enemyInfo.HealthMultiplier or 1)),
        1,
        99999999
    )
    local speed = if enemyInfo.Speed
        then math.clamp(enemyInfo.Speed, 0, 100)
        else (mockBatch.Speed * enemyInfo.SpeedMultiplier)
    local shield = math.clamp(enemyInfo.Shield or 0, 0, 1000)

    return {
        Name = enemyInfo.Name,
        ModelName = enemyInfo.ModelName,
        Type = mockBatch.Type,
        Health = health,
        Speed = speed,
        Shield = shield,
        Modifiers = enemyInfo.Modifiers or {},
        PathIndex = path,
        Wave = waveIndex,
        Sandbox = true
    }
end

-- If waves are currently disabled, yields until re-enabled
function Sandbox.WaitForWavesEnabled(self: Class)
    if not self:IsWavesEnabled() then
        repeat
            self.WavesToggled:Wait()
        until self:IsWavesEnabled()
    end
end

-- Extend GameClass.SpawnWave to respect WavesEnabled value
function Sandbox.SpawnWave(self: Class, waveIndex: number)
    self:WaitForWavesEnabled()
    GameClass.SpawnWave(self, waveIndex)
end

-- Extend GameClass.SpawnBatch to respect WavesEnabled value
function Sandbox.SpawnBatch(self: Class, batch: GameClass.EnemyBatch, waveIndex: number)
    self:WaitForWavesEnabled()
    GameClass.SpawnBatch(self, batch, waveIndex)
end

-- Extend GameClass.SpawnEnemy to always mark all enemies as Sandbox
function Sandbox.SpawnEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo)
    if not enemyInfo.Sandbox then
        self:WaitForWavesEnabled()
    end

    if not self:IsEnemyVisibilityEnabled() then
        local modifiers = enemyInfo.Modifiers or {}
        table.insert(modifiers, "Invisible")
        enemyInfo.Modifiers = modifiers
    end

    if self.EnemySpawnParameters then
        enemyInfo = TableUtils.Merge(enemyInfo, self.EnemySpawnParameters)
    end

    local enemy = GameClass.SpawnEnemy(
        self,
        TableUtils.Merge(enemyInfo, {
            Sandbox = true
        })
    )

    if enemy and self.ElementalMultipliers then
        for element, multiplier in self.ElementalMultipliers do
            enemy.Replica:Set({ "Resistances", element }, (1 - multiplier) * 100)
        end
    end

    return enemy
end

-- Extend GameClass.GetEnemySpawnPath to support Raid paths
function Sandbox.GetEnemySpawnPath(self: Class, batch: {})
    if self.MapData.MapType == "Raid" then
        return RaidGamemode.GetEnemySpawnPath(self, batch)
    end
    return GameClass.GetEnemySpawnPath(self, batch)
end

function Sandbox._CreateGamePlayer(self: Class, player: Player)
    local parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = true,
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    } :: SandboxPlayer.Parameters
    return SandboxPlayer.new(player, parameters)
end

function Sandbox.VerifyAllPlayersCanPlay(self: Class)
    return true
end

function Sandbox.HandleRewards(self: Class) end
function Sandbox.SetupBaseHealth(self: Class) end
function Sandbox.SaveCompletion(self: Class) end
function Sandbox.SaveCompletionForPlayer(self: Class) end

-- Requests
function Sandbox.Request_PlaceUnit(self: Class, player: Player, sandboxUnitInfo: unknown)
    if self:GetGamemode() ~= "Sandbox" then
        local gamePlayer = self.GamePlayers[player]
        if gamePlayer then
            gamePlayer:WarnWrongPlacementGamemode("Sandbox")
        end
        return
    end
    assert(typeof(sandboxUnitInfo) == "table", `invalid sandboxUnitInfo {sandboxUnitInfo}`)
    assert(typeof(sandboxUnitInfo.Asset) == "string", `invalid Asset {sandboxUnitInfo.Asset}`)
    assert(typeof(sandboxUnitInfo.Level) == "number", `invalid Level {sandboxUnitInfo.Level}`)
    assert(typeof(sandboxUnitInfo.Shiny) == "boolean", `invalid Shiny {sandboxUnitInfo.Shiny}`)
    assert(typeof(sandboxUnitInfo.Ascension) == "number", `invalid Ascension {sandboxUnitInfo.Ascension}`)
    assert(typeof(sandboxUnitInfo.StatPotential) == "table", `invalid StatPotential {sandboxUnitInfo.StatPotential}`)

    local gamePlayer = self.GamePlayers[player]
    if not gamePlayer:IsUnitAllowed(sandboxUnitInfo.Asset, sandboxUnitInfo) then
        warn(`Placement not allowed`)
        return
    end
    gamePlayer:StartSandboxUnitPlacement(sandboxUnitInfo)
end

function Sandbox.Request_SetUnitStats(self: Class, player: Player, unitId: unknown, stats: unknown)
    assert(typeof(unitId) == "string", `invalid unitId {unitId}`)
    assert(typeof(stats) == "table", `invalid stats {stats}`)

    local unit = self:GetGameUnitFromID(unitId)
    if not unit then
        self:SendWarning(`Unit not found!`)
        return
    end

    unit:SetOverridedStats(stats)
    self:SendSuccess(`Stats updated!`)
end

function Sandbox.Request_SetElementalMultiplier(self: Class, player: Player, element: unknown, multiplier: unknown)
    assert(typeof(element) == "string" and Information.Elements:IsValidElement(element), `invalid element {element}`)
    assert(typeof(multiplier) == "number" and multiplier >= 0, `invalid multiplier {multiplier}`)

    self.ElementalMultipliers = self.ElementalMultipliers or {}
    self.ElementalMultipliers[element] = multiplier

    local resistance = (1 - multiplier) * 100
    for _, enemy in self.Enemies do
        enemy.Replica:Set({ "Resistances", element }, resistance)
    end
    self:SendSuccess(`Set {element} multiplier to {multiplier}x!`)
end

function Sandbox.Request_ClearUnits(self: Class, player: Player)
    self:ClearUnits()
    self:SendSuccess(`Units Cleared!`)
end

function Sandbox.Request_SpawnEnemy(self: Class, player: Player, sandboxEnemyInfo: unknown)
    assert(typeof(sandboxEnemyInfo) == "table", `invalid sandboxEnemyInfo {sandboxEnemyInfo}`)

    local enemyInfo = self:GetSandboxEnemyInfo(sandboxEnemyInfo)
    local amount = math.clamp(sandboxEnemyInfo.Amount or 1, 1, 10)

    self:SendSuccess(`Enemy Spawned!`)

    for index = 1, amount do
        self:SpawnEnemy(enemyInfo)
        self.TimeManager:Wait(self.Settings.EnemyIterationDelay)
    end
end

function Sandbox.Request_ClearEnemies(self: Class, player: Player)
    self:ClearEnemies()
    self:SendSuccess(`Enemies Cleared!`)
end

function Sandbox.Request_SelectMap(self: Class, player: Player, gamemode: unknown, mapName: unknown, actName: unknown)
    local success, reason = self:SelectMap(gamemode, mapName, actName)
    if success then
        self:SendSuccess(`Map Selected!`)
    else
        Nodes.CLIENT_WARN:FireClient(player, reason or "This map or act is not available in Sandbox.")
    end
end

function Sandbox.Request_SkipWave(self: Class, player: Player)
    local gamePlayer = self.GamePlayers[player]
    if not self:IsActive() then
        gamePlayer.PlayerClass:SendWarning(`You must start the game before doing that!`)
        return false
    end

    self:Try(function()
        self:IncrementWave()
        self:SendSuccess(`Wave Skipped!`)
    end)
end

function Sandbox.Request_ToggleModifier(self: Class, player: Player, modifier: unknown)
    assert(Information.GameModifiers.List[modifier], `invalid modifier {modifier}`)

    self:SelectModifier(modifier)
    self:SendSuccess(`Modifier Toggled!`)
end

function Sandbox.Request_ClearModifiers(self: Class, player: Player)
    self:ClearModifiers()
    self:SendSuccess(`Modifiers Cleared!`)
end

function Sandbox.Request_SetBaseHealth(self: Class, player: Player, amount: unknown)
    assert(GeneralUtils:VerifyNumber(amount, 1, 99, true), `invalid amount {amount}`)

    self.Settings.StartingBaseHealth = amount
    self:SetBaseHealth(amount)
    self:SendSuccess(`Set Base Health to {amount}!`)
end

function Sandbox.Request_SetBaseShield(self: Class, player: Player, amount: unknown)
    assert(GeneralUtils:VerifyNumber(amount, 0, 99, true), `invalid amount {amount}`)

    self.Settings.StartingBaseShield = amount
    self:SetBaseShield(amount)
    self:SendSuccess(`Set Base Shield to {amount}!`)
end

function Sandbox.Request_SetWave(self: Class, player: Player, wave: unknown)
    assert(GeneralUtils:VerifyNumber(wave, 1, 9999, true), `invalid wave {wave}`)

    local gamePlayer = self.GamePlayers[player]
    if not self:IsActive() then
        gamePlayer.PlayerClass:SendWarning(`You must start the game before doing that!`)
        return false
    end

    self:ChangeWave(wave)
    self:SendSuccess(`Set Wave to {wave}!`)
end

function Sandbox.Request_SetWavesEnabled(self: Class, player: Player, isEnabled: unknown)
    assert(typeof(isEnabled) == "boolean", `invalid isEnabled {isEnabled}`)

    self.Replica:Set({ "WavesEnabled" }, isEnabled)
    self.WavesToggled:Fire(isEnabled)

    if isEnabled then
        self:SendSuccess(`Waves Enabled!`)
    else
        self:SendWarning(`Waves Disabled!`)
    end
    return true
end

function Sandbox.Request_SetGameSpeed(self: Class, player: Player, speed: unknown)
    assert(GeneralUtils:VerifyNumber(speed, 0, 10), `invalid speed {speed}`)

    self.TimeManager:SetSpeed(speed)
    self:SendSuccess(`Set Game Speed to {speed}!`)
end

function Sandbox.Request_SetDifficulty(self: Class, player: Player, difficulty: unknown)
    assert(difficulty == "Normal" or difficulty == "Hard", `invalid difficulty {difficulty}`)

    self.Replica:Set({ "Parameters", "Difficulty" }, difficulty)
    self:SendSuccess(`Set Difficulty to {difficulty}!`)
end

function Sandbox.Request_SetPlayerCount(self: Class, player: Player, count: unknown)
    assert(GeneralUtils:VerifyNumber(count, 1, 20, true), `invalid count {count}`)
    self.ForcedPlayerCount = count
    self.Replica:Set({ "ForcedPlayerCount" }, count)
    self:SendSuccess(`Set Player Count to {count}!`)
end

function Sandbox.Request_SetEnemyVisibility(self: Class, player: Player, isVisible: unknown)
    assert(type(isVisible) == "boolean", `invalid isVisible {isVisible}`)

    self.Replica:Set({ "EnemyVisibility" }, isVisible)

    if isVisible then
        for _, enemy in self.Enemies do
            enemy:RemoveModifiers({ "Invisible" })
        end
        self:SendSuccess(`Enemies shown!`)
    else
        for _, enemy in self.Enemies do
            enemy:AddModifiers({ "Invisible" })
        end
        self:SendSuccess(`Enemies hidden!`)
    end
end

function Sandbox.Request_SetEnemySpawnPosition(self: Class, player: Player)
    self.Maid[`Input{player.Name}`] = PathPlacement.new({
        Title = "Enemy Spawn Position",
        Player = player,
        GameClass = self,

        OnResponse = function(cframe: CFrame?)
            self.Maid[`Input{player.Name}`] = nil
            if cframe then
                local position = cframe.Position
                local paths = self.MapClass:GetPaths()
                local pathIndex, waypointIndex, pathProgress
                local closestDistance = math.huge
                for candidatePathIndex, waypoints in paths do
                    for candidateWaypointIndex = 1, #waypoints - 1 do
                        local startPosition = waypoints[candidateWaypointIndex]
                        local endPosition = waypoints[candidateWaypointIndex + 1]
                        if (endPosition - startPosition).Magnitude <= 0 then
                            continue
                        end
                        local progress = EnemyUtils:GetPathProgressFromPath(waypoints, candidateWaypointIndex, position)
                        local projectedPosition = startPosition:Lerp(endPosition, progress)
                        local distance = (position - projectedPosition).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            pathIndex = candidatePathIndex
                            waypointIndex = candidateWaypointIndex
                            pathProgress = progress
                        end
                    end
                end

                if pathIndex and waypointIndex and pathProgress then
                    self.EnemySpawnParameters = {
                        PathIndex = pathIndex,
                        PathProgress = pathProgress,
                        WaypointIndex = waypointIndex
                    }
                    self:SendSuccess(`Set Enemy Spawn Location!`)
                else
                    self:SendWarning(`Invalid Enemy Spawn Location!`)
                end
            else
                self.EnemySpawnParameters = nil
                self:SendSuccess(`Cleared Enemy Spawn Location!`)
            end
        end
    })
end

return Sandbox
