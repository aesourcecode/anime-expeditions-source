local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)
local Blizzard = require(script.Blizzard)
local Captives = require(script.Captives)
local Cinders = require(script.Cinders)
local Lanterns = require(script.Lanterns)
local Shrine = require(script.Shrine)
local Snowflakes = require(script.Snowflakes)

local WinterGamemode = {}
WinterGamemode.__index = WinterGamemode
setmetatable(WinterGamemode, BaseGamemode)

type WinterGamemode = typeof(setmetatable(
    {} :: {
        Blizzard: Blizzard.Class?,
        Captives: Captives.Class?,
        Cinders: Cinders.Class?,
        Lanterns: Lanterns.Class?,
        Shrine: Shrine.Class?,
        Captain: EnemyClass.Class?,
        IsFinale: boolean,
        IsShrineComplete: boolean,
        MoveGrants: { [UnitClass.Class]: () -> () },
        LastRequests: { [Player]: { [string]: number } },
        Interactables: { [Instance]: (Player) -> () }
    },
    WinterGamemode
))

export type Class = WinterGamemode & GameClass.Class

type PlayerRemovingListener = (Player, index<index<GameClass.Class, "GamePlayers">, Player>) -> ()

-- Highest milestone chance reached by this wave, as a percent
local function getUnitDropChance(wave: number): number
    local chance = 0
    for _, milestone in Rules.Drops.Milestones do
        if wave >= milestone.Wave then
            chance = math.max(chance, milestone.Chance)
        end
    end
    return chance
end

function WinterGamemode.new(params: GameClass.Parameters?): Class
    local self = setmetatable(
        BaseGamemode.new(TableUtils.Merge(params, {
            MapName = Rules.MapName
        })) :: any,
        WinterGamemode
    ) :: Class

    self:UpdateMapData()
    -- The captain or the shrine ends the run, not the last wave
    self:SetSettings(TableUtils.Merge(self.Settings, { EndGameOnWaveCompleted = false }))
    self.Replica:Set({ "ExtraTargetPriorities" }, { Rules.TargetPriority })

    self.IsFinale = false
    self.IsShrineComplete = false
    self.MoveGrants = setmetatable({}, { __mode = "k" })
    self.LastRequests = setmetatable({}, { __mode = "k" })
    self.Interactables = {}

    self.Maid:Add(self.GameStarted:Connect(function()
        self:StartWinter()
    end))
    self.Maid:Add(self.GamePlayerAdded:Connect(function(gamePlayer)
        if self.Cinders then
            self.Cinders:AddPlayer(gamePlayer.Player)
        end
    end))
    self.Maid:Add(self.GamePlayerRemoving:Connect(function(player: Player)
        if self.Cinders then
            self.Cinders:RemovePlayer(player)
        end
    end :: PlayerRemovingListener))
    self.Maid:Add(self.WaveStarted:Connect(function()
        if self.Captives and self:GetWave() > Rules.Captain.ReleaseWave then
            self.Captives:ReleaseCaptain()
        end
        if self.Cinders then
            self.Cinders:GiveAll(Rules.Cinders.WaveBonus)
        end
    end))
    self.Maid:Add(self.UnitAdded:Connect(function(unit)
        self:SetMoveEnabled(unit, true)
        if self.Captives then
            self.Captives:ApplyBonuses(unit)
        end
    end))
    self.Maid:Add(self.EnemyAdded:Connect(function(enemy)
        if self.Blizzard then
            self.Blizzard:TrackEnemy(enemy)
        end
        if self.IsFinale and not enemy:HasTag(Rules.CaptiveTag) and not enemy:HasTag(Rules.CaptainTag) then
            self:ScaleEnemySpeed(enemy, Rules.Finale.SpeedMultiplier)
        end
    end))

    return self
end

function WinterGamemode.StartWinter(self: Class)
    self.IsFinale = false
    self.IsShrineComplete = false
    self.Captain = nil
    self.Replica:Set({ "WinterFinale" }, nil)

    local map = self.MapClass:GetMap()
    local markers = map and map:FindFirstChild(Rules.MarkerFolder)
    if not markers then
        warn(`WinterGamemode: map is missing {Rules.MarkerFolder}`)
        return
    end

    self.Cinders = Cinders.new(self)
    self.GameMaid:Add(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, instance: unknown)
        local onTriggered = self.Interactables[instance :: Instance]
        if onTriggered and self:CanRequest(player, "Interact") then
            onTriggered(player)
        end
    end))

    -- Created before the captives so it sees them spawn and leaves them alone
    local blizzardCenter = markers.BlizzardCenter
    if Blizzard.GetConfig(blizzardCenter).Enabled then
        self.Blizzard = Blizzard.new(self, blizzardCenter)
        self.GameMaid:Add(self.Blizzard)
    end

    -- Before the captives, which link to them
    local lanternFolder = markers:FindFirstChild(Rules.Lanterns.Folder)
    if lanternFolder then
        self.Lanterns = Lanterns.new(self, lanternFolder)
        self.GameMaid:Add(self.Lanterns)
    else
        warn(`WinterGamemode: map is missing {Rules.MarkerFolder}.{Rules.Lanterns.Folder}`)
    end

    self.Captives = Captives.new(self :: {}, markers)
    self.GameMaid:Add(self.Captives)

    local shrineModel = markers:FindFirstChild(Rules.Shrine.Model)
    if shrineModel then
        self.Shrine = Shrine.new(self, shrineModel)
        self.GameMaid:Add(self.Shrine)
    else
        warn(`WinterGamemode: map is missing {Rules.MarkerFolder}.{Rules.Shrine.Model}`)
    end

    self.GameMaid:Add(function()
        table.clear(self.Interactables)
        self.Blizzard = nil
        self.Captives = nil
        self.Cinders = nil
        self.Lanterns = nil
        self.Shrine = nil
    end)
end

function WinterGamemode.CanRequest(self: Class, player: Player, name: string): boolean
    if not self:IsActive() or not self:GetGamePlayer(player) then
        return false
    end

    local lastRequests = self.LastRequests[player] or {}
    self.LastRequests[player] = lastRequests
    local now = os.clock()
    if lastRequests[name] and now - lastRequests[name] < Rules.RequestCooldown then
        return false
    end
    lastRequests[name] = now
    return true
end

-- Uses the shared Interactable prompt (ClientInteractableHandler). onTriggered is
-- optional for prompts that only open UI on the client
function WinterGamemode.AddInteractable(
    self: Class,
    model: Model,
    actionText: string,
    objectText: string,
    onTriggered: ((Player) -> ())?
): BasePart?
    local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    if not part then
        warn(`WinterGamemode: {model:GetFullName()} has no part to interact with`)
        return nil
    end

    part:SetAttribute("ActionText", actionText)
    part:SetAttribute("ObjectText", objectText)
    part:SetAttribute("MaxActivationDistance", Rules.InteractDistance)
    part:AddTag("Interactable")
    self.Interactables[part] = onTriggered or function() end
    self.GameMaid:Add(function()
        part:RemoveTag("Interactable")
    end)
    return part
end

function WinterGamemode.Request_DivideCinders(self: Class, player: Player)
    if self.Lanterns and self:CanRequest(player, "DivideCinders") then
        self.Lanterns:Divide(player)
    end
end

function WinterGamemode.Request_ContributeShrine(self: Class, player: Player, amount: unknown)
    if type(amount) ~= "number" or not GeneralUtils:VerifyNumber(amount, 1, nil, true) then
        return
    end
    if self.Shrine and self:CanRequest(player, "ContributeShrine") then
        self.Shrine:Contribute(player, amount)
    end
end

function WinterGamemode.WarnPlayer(self: Class, player: Player, text: string)
    local gamePlayer = self:GetGamePlayer(player)
    if gamePlayer then
        gamePlayer.PlayerClass:SendWarning(text, 3)
    end
end

-- Kept apart from the game's relocation setting so freezing can take it away
function WinterGamemode.SetMoveEnabled(self: Class, unit: UnitClass.Class, isEnabled: boolean)
    local revoke = self.MoveGrants[unit]
    if isEnabled == (revoke ~= nil) then
        return
    end

    if isEnabled then
        self.MoveGrants[unit] = unit:GrantRelocate({ Cooldown = Rules.RelocateCooldown })
    else
        self.MoveGrants[unit] = nil
        revoke()
    end
end

function WinterGamemode.ScaleEnemySpeed(self: Class, enemy: EnemyClass.Class, multiplier: number)
    enemy:SetDefaultSpeed(enemy.Replica.Data.DefaultSpeed * multiplier)
end

function WinterGamemode.ModifyEnemySpawnInfo(self: Class, info: EnemyClass.EnemyInfo): EnemyClass.EnemyInfo
    local info = BaseGamemode.ModifyEnemySpawnInfo(self, info)
    if self.IsFinale and info.Health then
        info.Health *= Rules.Finale.HealthMultiplier
    end
    return info
end

function WinterGamemode.ConnectEnemyDeath(self: Class, enemy: EnemyClass.Class)
    BaseGamemode.ConnectEnemyDeath(self, enemy)
    if enemy:IsClone() or enemy:HasTag(Rules.CaptiveTag) or enemy:HasTag("NonWave") then
        return
    end

    self.GameMaid:Add(enemy.Died:Once(function()
        if self.Cinders then
            self.Cinders:GiveAll(Cinders.GetDrop(enemy))
        end
        Snowflakes.DropFrom(self, enemy)
    end))
end

function WinterGamemode.OnEnemyReachedBase(self: Class, enemy: EnemyClass.Class)
    if enemy == self.Captain then
        self:End(false)
        return
    end
    BaseGamemode.OnEnemyReachedBase(self, enemy)
end

function WinterGamemode.StartFinale(self: Class, captain: EnemyClass.Class)
    self.IsFinale = true
    self.Captain = captain
    self.Replica:Set({ "WinterFinale" }, true)
    self:SendGameWarning({
        Text = "The Expedition Captain has thawed!",
        SubText = "Defeat him before he reaches the end of the track.",
        Duration = 5,
        UseOsTime = true
    })

    -- His head start
    self:PauseWaves()
    self.GameMaid:Add(self.TimeManager:Delay(Rules.Captain.HeadStart, function()
        self:ResumeWaves()
    end))

    self.GameMaid:Add(captain.Died:Once(function()
        task.defer(function()
            if next(self) and self:IsActive() then
                self:End(true)
            end
        end)
    end))
end

-- // Shrine
function WinterGamemode.CompleteShrine(self: Class)
    if not self:IsActive() then
        return
    end
    self.IsShrineComplete = true
    self:End(true)
end

-- Winter units drop only from a completed shrine, at the chance of the highest wave
-- milestone reached
function WinterGamemode.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local rewards = BaseGamemode.GetStageRewards(self, player)
    local chance = if self.IsShrineComplete then getUnitDropChance(self:GetWave()) else 0
    if chance <= 0 then
        return rewards
    end

    -- Skip names that aren't real assets yet: PlayerClass asserts on unknown reward
    -- assets
    local units = {}
    local totalWeight = 0
    for _, unit in Rules.Drops.Units do
        if Information:GetAsset(unit.Name) then
            table.insert(units, unit)
            totalWeight += unit.Weight
        else
            warn(`[WinterGamemode]: drop {unit.Name} is not an asset, skipped`)
        end
    end

    local unitDrops = {}
    for _, unit in units do
        table.insert(unitDrops, {
            Asset = unit.Name,
            Amount = 1,
            Chance = chance * unit.Weight / totalWeight
        })
    end
    return TableUtils.Extend(rewards, unitDrops)
end

return WinterGamemode
