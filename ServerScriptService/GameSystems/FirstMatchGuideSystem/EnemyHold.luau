-- Reversible pause lease. Uses the same speed control as SetGameSpeed. Placement and
-- upgrade requests remain available through their normal APIs.
local Maid = require("@packages/Maid")

local EnemyHold = {}
EnemyHold.__index = EnemyHold

export type Class = typeof(setmetatable(
    {} :: {
        Match: any,
        Maid: Maid.Class,
        Held: { [any]: CFrame },
        Units: { [any]: boolean },
        Viewers: { [Player]: boolean },
        Automation: { [any]: { Upgrades: boolean, Phantoms: boolean, AutoPlay: boolean } },
        PreviousSpeed: number,
        PreviousPaused: boolean,
        OwnsWavePause: boolean,
        Started: boolean,
        Destroyed: boolean
    },
    EnemyHold
))

function EnemyHold.new(match): Class
    return setmetatable({
        Match = match,
        Maid = Maid.new(),
        Held = {},
        Units = {},
        Viewers = {},
        Automation = {},
        Destroyed = false,
        Started = false,
        PreviousSpeed = match.TimeManager.Speed,
        PreviousPaused = match:IsPaused(),
        OwnsWavePause = not match:IsWavesPaused()
    }, EnemyHold)
end

function EnemyHold.Hold(self: Class, enemy)
    if self.Destroyed or not enemy.Alive or not enemy.Replica then
        return
    end
    if self.Held[enemy] or enemy.Replica.Data.ForcedCFrame then
        return
    end
    local cframe = enemy:GetCFrame()
    if not cframe then
        return
    end
    self.Held[enemy] = cframe
    -- Let the existing renderer cancel its segment BEFORE ForcedCFrame makes its Speed
    -- listener return early. Also covers enemies spawned during a hold.
    enemy:SetSpeed(0)
    enemy:SetForcedCFrame(cframe)
end

function EnemyHold.HoldUnit(self: Class, unit)
    if self.Destroyed or self.Units[unit] then
        return
    end
    if not unit.Replica or not unit.Replica:IsActive() then
        return
    end
    self.Units[unit] = true
    unit:PauseAttackLoop()
end

function EnemyHold.HoldPlayer(self: Class, player: Player)
    self.Viewers[player] = true
    player:SetAttribute("FirstMatchGuideHeldGame", self.Match.GameID)
    local gamePlayer = self.Match:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    self.Automation[gamePlayer] = {
        Upgrades = gamePlayer:IsUnitAutoUpgradePaused(),
        Phantoms = gamePlayer:IsUnitPhantomPlacementPaused(),
        AutoPlay = gamePlayer:IsAutoPlayEnabled()
    }
    -- Keep lesson Yen available for manual input, preserving the prior settings.
    gamePlayer:SetUnitAutoUpgradePaused(true)
    gamePlayer:SetUnitPhantomPlacementPaused(true)
    if self.Automation[gamePlayer].AutoPlay then
        gamePlayer:SetAutoPlayEnabled(false)
    end
    for _, unit in gamePlayer.GameUnits do
        self:HoldUnit(unit)
    end
end

function EnemyHold.Start(self: Class)
    if self.Started or self.Destroyed then
        return
    end
    self.Started = true
    local match = self.Match
    self.Maid:GiveTask(match.EnemyAdded:Connect(function(enemy)
        self:Hold(enemy)
    end))
    self.Maid:GiveTask(match.UnitAdded:Connect(function(unit)
        self:HoldUnit(unit)
    end))
    if self.OwnsWavePause then
        match:PauseWaves()
    end
    match.TimeManager:SetSpeed(0)
    match:SetPaused(true)
    for _, enemy in match.Enemies do
        self:Hold(enemy)
    end
    for _, player in match:GetPlayers() do
        self:HoldPlayer(player)
    end
end

local function release(callback)
    local ok, message = pcall(callback)
    if not ok then
        warn("[FirstMatchGuide] Pause cleanup: " .. tostring(message))
    end
end

function EnemyHold.Destroy(self: Class)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Maid:Destroy()
    if not self.Started then
        return
    end
    for enemy, cframe in self.Held do
        if enemy.Replica and enemy.Replica:IsActive() and enemy.Replica.Data.ForcedCFrame == cframe then
            release(function()
                enemy:SetForcedCFrame(nil)
            end)
        end
    end
    for unit in self.Units do
        if unit.Replica and unit.Replica:IsActive() then
            release(function()
                unit:ResumeAttackLoop()
            end)
        end
    end
    table.clear(self.Units)
    local match = self.Match
    -- Preserve a later speed change by another system.
    if match.TimeManager and match.TimeManager.Speed == 0 then
        release(function()
            match.TimeManager:SetSpeed(self.PreviousSpeed)
        end)
    end
    -- Forced-speed enemies may bypass TimeManager's normal speed calculation.
    for enemy in self.Held do
        if enemy.Replica and enemy.Replica:IsActive() then
            release(function()
                enemy:UpdateSpeed()
            end)
        end
    end
    table.clear(self.Held)
    if match.TimeManager then
        release(function()
            match:SetPaused(self.PreviousPaused)
        end)
    end
    if self.OwnsWavePause then
        release(function()
            match:ResumeWaves()
        end)
    end
    for player in self.Viewers do
        if player:GetAttribute("FirstMatchGuideHeldGame") == match.GameID then
            release(function()
                player:SetAttribute("FirstMatchGuideHeldGame", nil)
            end)
        end
    end
    table.clear(self.Viewers)
    for gamePlayer, previous in self.Automation do
        if gamePlayer.Replica and gamePlayer.Replica:IsActive() then
            release(function()
                if gamePlayer:IsUnitAutoUpgradePaused() then
                    gamePlayer:SetUnitAutoUpgradePaused(previous.Upgrades == true)
                end
            end)
            release(function()
                if gamePlayer:IsUnitPhantomPlacementPaused() then
                    gamePlayer:SetUnitPhantomPlacementPaused(previous.Phantoms == true)
                end
            end)
            release(function()
                if previous.AutoPlay and not gamePlayer:IsAutoPlayEnabled() then
                    gamePlayer:SetAutoPlayEnabled(true)
                end
            end)
        end
    end
    table.clear(self.Automation)
end

return EnemyHold
