local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Time = require(ReplicatedStorage.Shared.Utils.Time)
local Story = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local RiftClears = require(ServerScriptService.GameSystems.RiftSystem.RiftClears)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Information = require(ReplicatedStorage.Shared.Information)

local PrayerStoneItem = "PrayerStone"

local function GetRestartCapWarning(game): string?
    local names = {}
    for _, player in game:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if playerClass and RiftClears.AtCap(playerClass) then
            table.insert(names, player.Name)
        end
    end
    if #names == 0 then
        return nil
    end
    return `{table.concat(names, ", ")} cannot start another rift until the next hour.`
end

local function WarnRestartCap(game, player: Player?): boolean
    local warning = GetRestartCapWarning(game)
    if not warning then
        return false
    end

    local requester = player and PlayerClasses[player]
    if requester then
        requester:SendWarning(warning)
        return true
    end

    for _, matchPlayer in game:GetPlayers() do
        local playerClass = PlayerClasses[matchPlayer]
        if playerClass then
            playerClass:SendWarning(warning)
        end
    end
    return true
end

local RestartGraceSeconds = 5 * 60

-- Expedition run stages don't use or count toward the hourly rift clears.
local function UsesRiftClears(game): boolean
    return game:GetParameters().ExpeditionStage == nil
end

-- Players already in a rift can restart for 5 minutes after the lobby window closes.
local function IsRiftWindowOpen(): boolean
    local eventInfo = Information.Events.StarrkRift
    local event = Nodes.EVENT_GET:InvokeSelf("StarrkRift")
    if event and event.ShouldAcceptPlayers and event:ShouldAcceptPlayers() then
        return true
    end
    if event and event.ForcedClosed then
        return false
    end

    local elapsed
    if event and event.GetCycleElapsed then
        elapsed = event:GetCycleElapsed()
    else
        local _, cycleStartTime = Time:GetRemainingTimeInInterval(eventInfo.SpawnInterval)
        elapsed = os.time() - cycleStartTime
    end
    return elapsed < eventInfo.ActiveDuration + RestartGraceSeconds
end

local WindowExpiredWarning = "Rift window has expired! Try again next hour."

local function WarnWindowExpired(game, player: Player?): boolean
    if IsRiftWindowOpen() then
        return false
    end

    local requester = player and PlayerClasses[player]
    if requester then
        requester:SendWarning(WindowExpiredWarning)
        return true
    end

    for _, matchPlayer in game:GetPlayers() do
        local playerClass = PlayerClasses[matchPlayer]
        if playerClass then
            playerClass:SendWarning(WindowExpiredWarning)
        end
    end
    return true
end

local Rift = {}
Rift.__index = Rift
setmetatable(Rift, Story)

local MaxWaves = 25

export type Class =
    typeof(setmetatable(
        {} :: {
            ResolvedClears: { [Player]: boolean },
            PrayerStonePity: { --remember the user's pity so the prayer stone doesn't reset the pity
                [Player]: {
                    Entry: {},
                    Pity: number,
                    Pool: number?,
                    Claimed: boolean?
                }
            }
        },
        Rift
    ))
    & GameClass.Class

function Rift.new(params: GameClass.Parameters?): Class
    local mapName = params and params.MapName
    local mapModule = if typeof(mapName) == "string" then script:FindFirstChild(mapName) else nil
    if mapModule and mapModule:IsA("ModuleScript") then
        return require(mapModule).new(params)
    end
    return Rift.Create(params)
end

function Rift.Create(params: GameClass.Parameters?): Class
    local self = setmetatable(Story.new(params) :: any, Rift) :: Class
    self.ResolvedClears = {}
    self.PrayerStonePity = {}
    self:UpdateMapData()

    self.GameStarted:Connect(function()
        if not UsesRiftClears(self) then
            return
        end
        for _, player in self:GetPlayers() do
            RiftClears.SetInProgress(player)
        end
    end)

    self.GameEnded:Connect(function()
        for _, player in self:GetPlayers() do
            RiftClears.ClearInProgress(player)
        end

        local hostPlayerClass = self:GetHostPlayerClass()
        if hostPlayerClass and hostPlayerClass:GetSettingValue("AutoRetry") then
            if not IsRiftWindowOpen() then
                hostPlayerClass:SendWarning(WindowExpiredWarning)
            else
                local warning = GetRestartCapWarning(self)
                if warning then
                    hostPlayerClass:SendWarning(warning)
                end
            end
        end
    end)

    self.GamePlayerRemoved:Connect(function(player: Player)
        RiftClears.ClearInProgress(player)
    end)

    return self
end

function Rift.Start(self: Class)
    self.ResolvedClears = {}
    GameClass.Start(self)
end

function Rift.IsRestartDisabled(self: Class): boolean
    return not IsRiftWindowOpen()
end

function Rift.IsRestartAllowed(self: Class, player: Player): boolean?
    if not IsRiftWindowOpen() or GetRestartCapWarning(self) then
        return false
    end
    return GameClass.IsRestartAllowed(self, player)
end

function Rift.Request_Restart(self: Class, player: Player)
    if WarnWindowExpired(self, player) or WarnRestartCap(self, player) then
        return
    end
    return GameClass.Request_Restart(self, player)
end

function Rift.Restart(self: Class)
    if WarnWindowExpired(self, nil) or WarnRestartCap(self, nil) then
        return
    end
    return GameClass.Restart(self)
end

-- overrides GetWaveEnemies because the act isn't longenough to reach the MAX_WAVES waves
-- by itself
function Rift.GetWaveEnemies(self: Class, waveIndex: number)
    local waves = self.Waves or {}
    local waveCount = #waves
    if waveCount <= 0 then
        return {}
    end

    -- the first waves play once, then the whole act replays so its last wave (the boss)
    -- is the final wave
    local offset = (self:GetMaxWave() or waveCount) - waveCount
    local sourceIndex = if offset <= 0
        then math.min(waveIndex, waveCount)
        elseif waveIndex <= offset then waveIndex
        else waveIndex - offset
    return waves[sourceIndex] or {}
end

function Rift.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    GameClass.UpdateMapData(self, parameters)
    if self.Waves and #self.Waves > 0 then
        self:SetMaxWave(MaxWaves)
    end
end

function Rift.RollStageRewardAmounts(rewards): { any }
    local rolledRewards = {}
    for _, entry in rewards do
        local rolledEntry = table.clone(entry)
        const amount: unknown = rolledEntry.Amount
        if typeof(amount) == "table" then
            local minAmount = math.round(math.min(amount[1], amount[2]))
            local maxAmount = math.round(math.max(amount[1], amount[2]))
            rolledEntry.Amount = math.random(minAmount, maxAmount)
        elseif typeof(amount) == "number" then
            rolledEntry.Amount = math.round(amount)
        end
        table.insert(rolledRewards, rolledEntry)
    end
    return rolledRewards
end

local function FindPrayerStoneDetails(playerClass, rewards): (string?, string?)
    local itemInfo = Information:GetAsset(PrayerStoneItem)
    if not itemInfo or itemInfo.Type ~= "Item" then
        return
    end

    local ownedItems = playerClass:Get({ "ItemData" }) or {}
    local owned = ownedItems[PrayerStoneItem]
    local amount = if typeof(owned) == "table" then owned.Amount or 0 else 0
    if amount < 1 then
        return
    end

    local dropName = nil
    for _, entry in rewards do
        local assetName = entry.Asset
        if typeof(assetName) ~= "string" or assetName == "" then
            continue
        end

        local assetInfo = Information:GetAsset(assetName)
        if not assetInfo or assetInfo.Type ~= "Unit" then
            continue
        end

        if entry.Pity then
            return PrayerStoneItem, assetName
        end
        if not dropName then
            dropName = assetName
        end
    end

    if not dropName then
        return
    end
    return PrayerStoneItem, dropName
end

-- apply prayer stone automatically if the player has one on game win
function Rift.ApplyPrayerStone(self: Class, player: Player, rewards): { any }
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return rewards
    end

    local saved = self.PrayerStonePity[player]
    local itemName = nil
    local dropName = saved and saved.Entry.Asset
    if not saved then
        itemName, dropName = FindPrayerStoneDetails(playerClass, rewards)
        if not itemName or not dropName then
            return rewards
        end
        local removed = playerClass:TryRemoveItem(itemName, 1, { SourceType = itemName })
        if not removed then
            return rewards
        end
    end

    local parameters = self:GetParameters()
    local pityEntry = {
        Gamemode = parameters.Gamemode,
        MapName = parameters.MapName,
        ActName = parameters.ActName,
        Difficulty = parameters.Difficulty,
        Asset = dropName
    }
    local granted = {}
    for _, entry in rewards do
        if entry.Asset == dropName and entry.Chance ~= nil then
            if entry.Pity then
                pityEntry = entry
            end
            continue
        end
        table.insert(granted, entry)
    end

    if not saved then
        local pityData = playerClass:GetPityData(pityEntry)
        self.PrayerStonePity[player] = {
            Entry = pityEntry,
            Pity = pityData.Pity or 0,
            Pool = pityData.Pool,
            Claimed = pityData.Claimed
        }
        print(`{player.Name} used {itemName}`)
    end

    table.insert(granted, {
        Asset = dropName,
        Amount = 1
    })
    return granted
end

-- Whether this player's rift clear allows stage rewards (hourly cap / anticheat).
function Rift.HasRewardableClear(self: Class, player: Player): boolean
    if not UsesRiftClears(self) then
        return true
    end

    if self.Result == true then
        if self.ResolvedClears[player] == nil then
            self.ResolvedClears[player] = RiftClears.TryFinishClear(player)
        end
        return self.ResolvedClears[player] == true
    end

    local playerClass = PlayerClasses[player]
    return not (playerClass and RiftClears.AtCap(playerClass))
end

-- overrides GetStageRewards for anticheat and prayer stone application
function Rift.GetStageRewards(self: Class, player: Player)
    if not self:HasRewardableClear(player) then
        return {}
    end

    local rewards = Rift.RollStageRewardAmounts(GameClass.GetStageRewards(self, player))
    if self.Result == true then
        rewards = self:ApplyPrayerStone(player, rewards)
    end
    return rewards
end

-- overrides GetDisplayedRewards so the PrayerStone writes Pity back after
-- TryRewardEntries
function Rift.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?): ({}, {})
    local displayedRewards = GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
    local saved = self.PrayerStonePity[player]
    if not saved then
        return displayedRewards
    end

    local playerClass = PlayerClasses[player]
    if playerClass then
        playerClass:SetPity(saved.Entry, saved.Pity, saved.Pool)
        if saved.Claimed ~= nil then
            playerClass:SetPityClaimed(saved.Entry, saved.Claimed)
        end
    end
    self.PrayerStonePity[player] = nil
    return displayedRewards
end

return Rift
