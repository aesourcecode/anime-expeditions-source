local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameClass = require(script.Parent.Parent.ServerGameplay.GameClass)
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local MapClass = require(script.MapClass)
local RouteWave = require(script.RouteWave)

local FourthGate = setmetatable({}, { __index = GameClass })
FourthGate.__index = FourthGate

function FourthGate.new(parameters)
    return setmetatable(GameClass.new(parameters, MapClass), FourthGate)
end

function FourthGate.GetWaveEnemies(self, waveIndex)
    local stage = Rules.GetStage(self:GetParameters())
    local activePaths = stage and Rules.StagePaths[stage]
    assert(activePaths, "Invalid Fourth Gate path configuration.")
    return RouteWave(GameClass.GetWaveEnemies(self, waveIndex), activePaths, waveIndex)
end

function FourthGate.VerifyAllPlayersCanPlay(self)
    if not GameClass.VerifyAllPlayersCanPlay(self) then
        return false
    end
    local host = self:WaitForHostGamePlayer()
    return Rules.VerifyAccess(self:GetParameters(), host and host.PlayerClass.Replica.Data)
end

function FourthGate.VerifyAllPlayersCanStart(self)
    return self:VerifyAllPlayersCanPlay()
end

function FourthGate.IsRestartDisabled(self)
    if self.Result == true then
        return true
    end
    return not self:VerifyAllPlayersCanPlay()
end

function FourthGate.StartGameLoop(self)
    local allowed, reason = self:VerifyAllPlayersCanPlay()
    local extension = self.EncounterExtensions and self.EncounterExtensions.FourthGate
    if not allowed or not extension then
        self:SendWarning(reason or "4th Gate could not load. Your activation is still saved.")
        return
    end
    return GameClass.StartGameLoop(self)
end

function FourthGate.SetNextParameters(self)
    GameClass.SetNextParameters(self)
    local parameters = self:GetParameters()
    if Rules.GetStage(parameters) then
        parameters = table.clone(parameters)
        parameters.Difficulty = "Hard"
        self:SetParameters(parameters)
        self:UpdateMapData()
    end
end

function FourthGate.GetResistances(self)
    local resistances = table.clone(GameClass.GetResistances(self))
    for key, value in (self.ActData and self.ActData.Resistances) or {} do
        resistances[key] = value
    end
    return resistances
end

function FourthGate.CanReceiveRewards(self, player)
    local extension = self.EncounterExtensions and self.EncounterExtensions.FourthGate
    local state = extension and extension.State
    local gamePlayer = self:GetGamePlayer(player)
    local run = gamePlayer and gamePlayer.PlayerClass:Get({ "ItemActivations", Rules.Item })
    return state ~= nil
        and Rules.GetStage(self:GetParameters()) == state.Stage
        and run ~= nil
        and state.Runs[tostring(player.UserId)] == run.Id
end

function FourthGate.GetStageRewards(self, player)
    if not self:CanReceiveRewards(player) then
        return {}
    end
    return GameClass.GetStageRewards(self, player)
end

function FourthGate.GetWaveRewards(self, player, wave)
    if not self:CanReceiveRewards(player) then
        return {}
    end
    return GameClass.GetWaveRewards(self, player, wave)
end

function FourthGate.GetDisplayedRewards(self, player, isVictory, endInfo)
    if not self:CanReceiveRewards(player) then
        return {}
    end
    return GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
end

function FourthGate.CollectStarQuestRewards(self, player)
    return {}
end

function FourthGate.SaveCompletionForPlayer(self, player)
    if self:CanReceiveRewards(player) then
        GameClass.SaveCompletionForPlayer(self, player)
    end
end

return FourthGate
