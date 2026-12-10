local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trial = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Trial)
local UnitTrials = require(ReplicatedStorage.Shared.Information.UnitTrials)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Nodes = require(ReplicatedStorage.Nodes)

local SOURCE_UNIT = "IchigoEVO"
local TARGET_UNIT = "IchigoVasto"
-- Presentation timing, in real seconds. No client acknowledgement is required.
local BLACKOUT_DURATION = 3
local TRANSFORM_INTERVAL = 0.15
local REVEAL_DURATION = 0.5

local CUTSCENE_LENGTH = 18

local IchigoResurrection = {}
IchigoResurrection.__index = IchigoResurrection
setmetatable(IchigoResurrection, Trial)

export type Parameters = Trial.Parameters
export type Class =
    Trial.Class
    & typeof(setmetatable(
        {} :: {
            ResurrectionUsed: boolean,
            ResurrectionInProgress: boolean,
            ResurrectionAwakened: boolean,
            ResurrectionToken: {}?,
            ResurrectionRestore: (() -> ())?,
            ResurrectionHoldUnit: ((any) -> ())?,
            UnitActionsLocked: boolean?
        },
        IchigoResurrection
    ))

local function transformedData(data)
    local result = TableUtils.Copy(data, true)
    result.Asset = TARGET_UNIT
    result.Ascension = Information.Ascensions:GetFixedLevel(TARGET_UNIT) or result.Ascension
    result.Skin = nil
    result.SkinName = nil
    return result
end

function IchigoResurrection.new(params: Parameters?): Class
    local params = table.clone(params or {})
    assert(params.TrialUnit == nil or params.TrialUnit == "IchigoResurrection", "Invalid Resurrection trial")

    local mapData = UnitTrials:GetTrialMapData("IchigoResurrection")
    assert(mapData, "Resurrection trial map is not loaded")
    params.Gamemode = "IchigoResurrection"
    params.TrialUnit = "IchigoResurrection"
    params.MapName = mapData.MapName
    params.Difficulty = mapData.Difficulties[1]
    params.ActName = nil

    local self = setmetatable(Trial.new(params) :: any, IchigoResurrection) :: Class
    self.ResurrectionUsed = false
    self.ResurrectionInProgress = false
    self.ResurrectionAwakened = false
    return self
end

-- UI listens to GameData.Resurrection; timestamps use Workspace:GetServerTimeNow().
function IchigoResurrection.SetResurrectionPhase(
    self: {
        read AttemptID: index<Trial.Class, "AttemptID">,
        read Replica: index<Trial.Class, "Replica">
    },
    phase: string,
    duration: number?,
    details: {}?
)
    local state = table.clone(details or {})
    state.Phase = phase
    state.AttemptID = self.AttemptID
    state.StartedAt = workspace:GetServerTimeNow()
    state.Duration = duration or 0
    state.SourceAsset = SOURCE_UNIT
    state.TargetAsset = TARGET_UNIT
    self.Replica:Set({ "Resurrection" }, state)
end

function IchigoResurrection.GetTrialInfo(self: Class, parameters: Parameters?)
    local info = Trial.GetTrialInfo(self, parameters)
    if not self.ResurrectionAwakened then
        return info
    end
    local copy = TableUtils.Copy(info, true)
    for _, unitInfo in copy.TeamPreset or {} do
        if unitInfo.Asset == SOURCE_UNIT then
            unitInfo.Asset = TARGET_UNIT
            unitInfo.Skin = nil
        end
    end
    return copy
end

function IchigoResurrection.Start(self: Class)
    self:CancelResurrection()
    self.ResurrectionUsed = false
    self.ResurrectionAwakened = false
    Trial.Start(self)
    self:SetResurrectionPhase("AwaitingDefeat")
end

function IchigoResurrection.IsRestartAllowed(self: Class, player: Player): boolean?
    if self:IsActive() and (not self.ResurrectionUsed or self.ResurrectionInProgress) then
        return false
    end
    return Trial.IsRestartAllowed(self, player)
end

-- Synchronous health writes prevent multiple leaks in one frame reading stale health.
function IchigoResurrection.SetBaseHealth(self: Class, health: number)
    self.Replica:Set({ "BaseHealth" }, math.max(0, health))
    self.BaseHealthChanged:Fire(health)
    if health <= 0 and self:IsActive() then
        self:End(false)
    end
end

function IchigoResurrection.SetBaseShield(self: Class, shield: number)
    self.Replica:Set({ "BaseShield" }, math.max(0, shield))
    self.BaseShieldChanged:Fire(shield)
end

function IchigoResurrection.SetupBaseHealth(self: Class)
    -- SetBaseHealth handles defeat synchronously for this mode.
end

function IchigoResurrection.TakeBaseDamage(self: Class, damage: number)
    if self.ResurrectionInProgress then
        return
    end
    return Trial.TakeBaseDamage(self, damage)
end

function IchigoResurrection.TryHandleEnemyFinish(self: Class, enemy): boolean
    if self.ResurrectionInProgress then
        return true
    end
    if self.ResurrectionUsed or enemy:IsDisabledBaseDamage() or not self:IsActive() then
        return false
    end
    local damage = if string.find(enemy:GetType() or "", "Boss") then 1000 else 1
    if self:GetBaseShield() > 0 or self:GetBaseHealth() > damage then
        return false
    end
    -- Keep the lethal enemy alive, with its original wave counters and death connections.
    self:TakeBaseDamage(damage)
    return true
end

function IchigoResurrection.SpawnEnemy(self: Class, enemyInfo)
    local attemptID = self.AttemptID
    while self.ResurrectionInProgress do
        task.wait()
        if not self.Replica or self.AttemptID ~= attemptID or self.Ending then
            return
        end
    end
    return Trial.SpawnEnemy(self, enemyInfo)
end

function IchigoResurrection.ValidateResurrectionAssets(self: {})
    local info = Information:GetAsset(TARGET_UNIT)
    assert(info and info.UpgradeInfo and info.UpgradeInfo[0], "IchigoVasto unit data is not registered")
    assert(ServerStorage.Assets.Units:FindFirstChild(TARGET_UNIT), "IchigoVasto unit model is not registered")
end

function IchigoResurrection.HoldResurrection(self: Class)
    local previousSpeed = self.TimeManager.Speed
    local previousPaused = self:IsPaused()
    local previousWavesPaused = self:IsWavesPaused()
    local previousActionLock = self.UnitActionsLocked
    local previousStopActions = self.StopGameActions
    local enemies, units = {}, {}
    local connections = {}
    local restored = false
    local function holdEnemy(enemy)
        if restored or not enemy.Replica or enemies[enemy] then
            return
        end
        enemies[enemy] = { Frozen = enemy.IsFrozen }
        enemy.IsFrozen = true
        enemy:SetSpeed(0)
    end
    local function holdUnit(unit)
        if restored or not unit.Replica or units[unit] then
            return
        end
        units[unit] = true
        unit:PauseAttackLoop()
        unit:StopAttack()
    end
    self.ResurrectionRestore = function()
        if restored then
            return
        end
        restored = true
        self.ResurrectionHoldUnit = nil
        for _, connection in connections do
            connection:Disconnect()
        end
        self.UnitActionsLocked = previousActionLock
        self.StopGameActions = previousStopActions
        for enemy, previous in enemies do
            if enemy.Replica then
                enemy.IsFrozen = previous.Frozen
                enemy.LastServerUpdate = tick()
            end
        end
        self.TimeManager:SetSpeed(previousSpeed)
        self:SetPaused(previousPaused)
        if not previousWavesPaused then
            self:ResumeWaves()
        end
        for enemy in enemies do
            if enemy.Replica then
                enemy:UpdateSpeed()
            end
        end
        for unit in units do
            if unit.Replica then
                unit:ResumeAttackLoop()
            end
        end
    end
    self.ResurrectionHoldUnit = holdUnit
    self.UnitActionsLocked = true
    self.StopGameActions = true
    self:PauseWaves()
    self.TimeManager:SetSpeed(0)
    self:SetPaused(true)
    table.insert(
        connections,
        self.TimeManager.Changed:Connect(function()
            if self.ResurrectionInProgress and self.TimeManager.Speed ~= 0 then
                self.TimeManager:SetSpeed(0)
            end
        end)
    )
    table.insert(connections, self.EnemyAdded:Connect(holdEnemy))
    table.insert(connections, self.UnitAdded:Connect(holdUnit))
    for _, enemy in self.Enemies do
        holdEnemy(enemy)
    end
    for _, gamePlayer in self.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            holdUnit(unit)
        end
    end
end

function IchigoResurrection.ResetResurrectionEnemies(self: { read Enemies: index<Trial.Class, "Enemies"> })
    for _, enemy in self.Enemies do
        if enemy.Replica and enemy.Alive then
            -- Each enemy keeps its own PathIndex; killed enemies are never respawned.
            enemy:SetForcedCFrame(nil)
            enemy:SetPathPosition(1, if enemy.Replica.Data.Reversed then 1 else 0)
        end
    end
end

function IchigoResurrection.ReplaceIchigo(self: Class, gamePlayer, oldUnit)
    local oldID = oldUnit.ID
    local oldData = oldUnit.Replica.Data
    local autoPriority = gamePlayer:GetAutoUpgradePriority(oldID)
    local autoLimit = gamePlayer.AutoUpgradeLimits[oldID]
    local autoAbilities = gamePlayer.AutoAbilityOverrides[oldID]
    local autoWave = gamePlayer.AutoAbilityStartWaves[oldID]
    local newUnit = gamePlayer:CreateUnit(transformedData(oldUnit:GetUnitData()), nil, oldUnit:GetCFrame(), true)
    assert(newUnit, "Unable to create resurrected Ichigo")
    local success, message = pcall(function()
        self.ResurrectionHoldUnit(newUnit)
        newUnit.Replica:SetValues({}, {
            Upgrade = math.min(oldUnit:GetUpgrade(), newUnit:GetMaxUpgrade()),
            TargetPriority = oldUnit:GetTargetPriority(),
            Locked = oldData.Locked,
            PlacedAt = oldData.PlacedAt,
            Kills = oldData.Kills,
            Assists = oldData.Assists,
            Takedowns = oldData.Takedowns,
            TotalDamage = oldData.TotalDamage
        })
        newUnit:SetMetaValue("PlacementCost", oldUnit:GetMetaValue("PlacementCost"))
        newUnit:Initialize()
        -- Replacement is free and is not another placement for player statistics.
        oldUnit:Destroy()
        gamePlayer:AddGameUnit(newUnit, { IgnorePlacementStats = true, AutoUpgradeDisabled = true })
        gamePlayer.AutoAbilityOverrides[newUnit.ID] = autoAbilities
        gamePlayer.AutoAbilityStartWaves[newUnit.ID] = autoWave
        if autoPriority then
            gamePlayer:ChangeUnitAutoUpgradePriority(newUnit.ID, autoPriority)
        end
        gamePlayer.AutoUpgradeLimits[newUnit.ID] = autoLimit
    end)
    if not success then
        if newUnit.Replica then
            newUnit:Destroy()
        end
        error(message)
    end
    return { OldID = oldID, NewID = newUnit.ID, OwnerUserId = gamePlayer.Player.UserId }
end

function IchigoResurrection.ConvertResurrectionTeam(self: Class, isCurrent: () -> boolean): boolean
    local entries = {}
    for _, gamePlayer in self.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            if unit:GetUnitName() == SOURCE_UNIT and not unit:IsClone() then
                table.insert(entries, { Player = gamePlayer, Unit = unit })
            end
        end
        -- Unpaid placement previews are cleared so they cannot place the old form later.
        for _, phantom in table.clone(gamePlayer.GamePhantoms) do
            if phantom:GetUnitName() == SOURCE_UNIT then
                phantom:Destroy()
            end
        end
    end
    table.sort(entries, function(a, b)
        local timeA, timeB = a.Unit:GetTimePlaced(), b.Unit:GetTimePlaced()
        if timeA == timeB then
            return a.Unit.ID < b.Unit.ID
        end
        return timeA < timeB
    end)
    local replacements = {}
    for _, entry in entries do
        if not isCurrent() then
            return false
        end
        if entry.Unit.Replica then
            table.insert(replacements, self:ReplaceIchigo(entry.Player, entry.Unit))
            self:SetResurrectionPhase("Transforming", TRANSFORM_INTERVAL, { Units = table.clone(replacements) })
            task.wait(TRANSFORM_INTERVAL)
        end
    end
    if not isCurrent() then
        return false
    end
    self.ResurrectionAwakened = true
    local trialInfo = self:GetTrialInfo()
    for _, gamePlayer in self.GamePlayers do
        local hotbar = gamePlayer.HotbarClass
        hotbar.TrialInfo = trialInfo
        for index = 1, hotbar:GetMaxSlots() do
            if not isCurrent() then
                return false
            end
            local slot = hotbar:GetSlotData(index)
            if slot and slot.Data and slot.Data.Asset == SOURCE_UNIT then
                hotbar:SetSlotValue(index, "Data", transformedData(slot.Data))
                self:SetResurrectionPhase("Transforming", TRANSFORM_INTERVAL, {
                    Units = table.clone(replacements),
                    SlotIndex = index,
                    OwnerUserId = gamePlayer.Player.UserId
                })
                task.wait(TRANSFORM_INTERVAL)
            end
        end
    end
    return isCurrent()
end

type ResurrectionCleanupState = {
    read GameMaid: index<Trial.Class, "GameMaid">?,
    ResurrectionInProgress: boolean,
    ResurrectionRestore: (() -> ())?,
    ResurrectionToken: {}?
}

function IchigoResurrection.CancelResurrection(self: ResurrectionCleanupState)
    self.ResurrectionToken = nil
    self.ResurrectionInProgress = false
    if self.GameMaid then
        self.GameMaid.ResurrectionThread = nil
    end
    if self.ResurrectionRestore then
        local restore = self.ResurrectionRestore
        self.ResurrectionRestore = nil
        restore()
    end
end

function IchigoResurrection.BeginResurrection(self: Class)
    if self.ResurrectionUsed or self.ResurrectionInProgress or not self:IsActive() then
        return
    end
    self.ResurrectionUsed = true
    self.ResurrectionInProgress = true
    local token = {}
    self.ResurrectionToken = token
    local attemptID = self.AttemptID
    local function isCurrent()
        return self.ResurrectionToken == token
            and self.AttemptID == attemptID
            and self.Replica ~= nil
            and not self.Ending
            and not self.IsDestroying
    end
    self.GameMaid.ResurrectionCleanup = function()
        self:CancelResurrection()
    end
    local thread
    self.GameMaid.ResurrectionThread = function()
        if thread and thread ~= coroutine.running() then
            pcall(task.cancel, thread)
        end
    end
    thread = task.defer(function()
        local success, message = pcall(function()
            self:ValidateResurrectionAssets();
            (self :: Class):HoldResurrection()
            self:SetResurrectionPhase("Blackout", BLACKOUT_DURATION)

            -- DERIVATION: VAAYU CUTSCENE FIX
            for _, gamePlayer in self.GamePlayers do
                Nodes.QUEUE_CUTSCENE:FireSelf(gamePlayer.Player, "VastoCutscene", {
                    HideGui = true,
                    CanSkip = false
                })
            end
            task.wait(CUTSCENE_LENGTH)
            -- DERIVATION END

            if not isCurrent() then
                return
            end
            (self :: Trial.Class):ResetBaseHealth()
            self:SetBaseHealth(self:GetBaseMaxHealth() or self:GetDefaultBaseHealth())
            self:ResetResurrectionEnemies()
            if not (self :: Class):ConvertResurrectionTeam(isCurrent) then
                return
            end
            self:SetResurrectionPhase("Reveal", REVEAL_DURATION)
            task.wait(REVEAL_DURATION)
        end)
        if not isCurrent() then
            return
        end
        -- Detach the running thread before cleanup so it cannot cancel itself.
        self.GameMaid.ResurrectionThread = nil
        self:CancelResurrection()
        if success then
            self:SetResurrectionPhase("Awakened")
        else
            warn("[IchigoResurrection] " .. tostring(message))
            self:SetResurrectionPhase("Failed");
            (self :: Trial.Class):SendWarning("Resurrection could not finish. Check the IchigoVasto unit setup.")
            Trial.End(self, false)
        end
    end)
end

function IchigoResurrection.End(self: Class, isVictory: boolean, endInfo: {}?)
    if self.ResurrectionInProgress then
        return
    end
    if not isVictory and not self.ResurrectionUsed and self:IsActive() then
        (self :: Class):BeginResurrection()
        return
    end
    return Trial.End(self, isVictory, endInfo)
end

return IchigoResurrection
