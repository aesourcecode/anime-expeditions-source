local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local Raid = {}
Raid.__index = Raid

local function IsCrumblingFragmentAct(self): boolean
    local parameters = self:GetParameters()
    return parameters.MapName == "SpiritCity" and parameters.ActName == "Act 4"
end

local function GetMissingCrumblingFragmentNames(self): { string }
    local names = {}
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        local amount = playerClass and playerClass:GetAssetAmount("CrumblingFragment") or 0
        if amount < 1 then
            table.insert(names, player.DisplayName)
        end
    end
    return names
end

local function WarnMissingCrumblingFragment(self): boolean
    if not IsCrumblingFragmentAct(self) then
        return false
    end

    local names = GetMissingCrumblingFragmentNames(self)
    if #names == 0 then
        return false
    end

    local verb = if #names == 1 then "needs" else "need"
    self:SendWarning(`{table.concat(names, ", ")} {verb} a CrumblingFragment to restart this act!`)
    return true
end

local function WarnNoFragmentRewards(self, gamePlayer)
    if not IsCrumblingFragmentAct(self) then
        return
    end
    if self.FragmentPaid[gamePlayer.Player] then
        return
    end

    local playerClass = PlayerClasses[gamePlayer.Player]
    local amount = playerClass and playerClass:GetAssetAmount("CrumblingFragment") or 0
    if amount >= 1 then
        return
    end

    gamePlayer:SendGameWarning({
        Text = "No Crumbling Fragment",
        SubText = "You will not receive any rewards for clearing this stage!",
        Duration = 6,
        UseOsTime = true
    })
end

type Raid = typeof(setmetatable(
    {} :: {
        LastCutscene: string?,
        FragmentPaid: { [Player]: boolean }
    },
    Raid
))
export type Class = Raid & GameClass.Class

function Raid.new(params: GameClass.Parameters?): Class
    local self = setmetatable(GameClass.new(params) :: any, Raid) :: Class
    setmetatable(Raid, GameClass)

    self.FragmentPaid = {}
    self:SetupTotemHandler()

    self.GameStarted:Connect(function()
        if not IsCrumblingFragmentAct(self) then
            return
        end

        table.clear(self.FragmentPaid)
        for _, player in self:GetPlayers() do
            self:ConsumeCrumblingFragment(player)
        end
    end)

    self.GamePlayerAdded:Connect(function(gamePlayer)
        WarnNoFragmentRewards(self, gamePlayer)
    end)

    self.GameEnded:Connect(function()
        local hostPlayerClass = self:GetHostPlayerClass()
        if not hostPlayerClass or not hostPlayerClass:GetSettingValue("AutoRetry") then
            return
        end
        if hostPlayerClass:GetSettingValue("AutoNext") and self:IsNextAllowed(hostPlayerClass.Player) then
            return
        end

        WarnMissingCrumblingFragment(self)
    end)

    return self
end

function Raid.IsRestartAllowed(self: Class, player: Player): boolean?
    if IsCrumblingFragmentAct(self) and #GetMissingCrumblingFragmentNames(self) > 0 then
        return false
    end
    return GameClass.IsRestartAllowed(self, player)
end

function Raid.Request_Restart(self: Class, player: Player)
    if WarnMissingCrumblingFragment(self) then
        return
    end
    return GameClass.Request_Restart(self, player)
end

function Raid.Restart(self: Class)
    if WarnMissingCrumblingFragment(self) then
        return
    end
    return GameClass.Restart(self)
end

function Raid.ConsumeCrumblingFragment(self: Class, player: Player): boolean
    if self.FragmentPaid[player] then
        return true
    end

    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:TryRemoveItem("CrumblingFragment", 1) then
        return false
    end

    self.FragmentPaid[player] = true
    return true
end

function Raid.HasRequiredAssets(self: Class, player: Player): boolean
    if not IsCrumblingFragmentAct(self) then
        return GameClass.HasRequiredAssets(self, player)
    end
    if self.FragmentPaid[player] then
        return true
    end

    local playerClass = PlayerClasses[player]
    local amount = playerClass and playerClass:GetAssetAmount("CrumblingFragment") or 0
    return amount >= 1
end

function Raid.GetRequiredAssetInfo(self: Class): { [Player]: boolean }
    if not IsCrumblingFragmentAct(self) then
        return GameClass.GetRequiredAssetInfo(self)
    end

    local output = {}
    for player in self.GamePlayers do
        output[player] = self:HasRequiredAssets(player)
    end
    return output
end

function Raid.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?): ({}, {})
    if isVictory and IsCrumblingFragmentAct(self) and not self:ConsumeCrumblingFragment(player) then
        local gamePlayer = self:GetGamePlayer(player)
        if gamePlayer then
            gamePlayer.PlayerClass:SendWarning("You don't meet the requirements to earn rewards from this stage!", 5)
        end
        return {}, {}
    end
    return GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
end

function Raid.SetupTotemHandler(self: Class)
    local maid = Maid.new()
    self.Maid.TotemHandler = maid

    local parameters = self:GetParameters()
    local totemName = `{parameters.MapName}Totem`
    local totemInfo = Information.Items[totemName] or {}
    local totemLimit = totemInfo.InventoryLimit or 1

    maid:GiveTask(self.UnitAdded:Connect(function(unit)
        local owner = unit:GetOwner()
        local playerClass = PlayerClasses[owner]
        if not playerClass then
            return
        end

        local owned = playerClass:GetAssetAmount(totemName)
        local clamped = math.clamp(owned, 0, totemLimit)

        if clamped > 0 then
            local damageBuff = (clamped * 10) / 100

            maid:GiveTask(unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = damageBuff,
                SourceText = `${totemName}`
            }))
        end
    end))
end

-- Override GameClass.GetEnemySpawnPath
function Raid.GetEnemySpawnPath(self: Class, batch: {})
    local parameters = self:GetParameters()
    local actData = self.MapData.Acts[parameters.ActName]
    local path = actData and actData.ProgressionIndex or 1
    return math.clamp(path, 1, TableUtils.Count(self.MapClass:GetPaths()))
end

function Raid.HasNextStage(self: Class): boolean
    local parameters = self:GetParameters()
    local gamemode = parameters.Gamemode
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}
    if not gamemodeInfo.NextAllowed then
        return false
    end

    local nextActName = Information.Maps:GetNextActName(gamemode, parameters.MapName, parameters.ActName)
    return nextActName ~= nil
end

-- Extend GameClass.SetNextParameters
function Raid.SetNextParameters(self: Class)
    GameClass.SetNextParameters(self)
    self:SetupTotemHandler()
end

-- Extend GameClass.Next
function Raid.Next(self: Class)
    GameClass.Next(self)
    self.MapClass:SendPlayers(true)
end

return Raid
