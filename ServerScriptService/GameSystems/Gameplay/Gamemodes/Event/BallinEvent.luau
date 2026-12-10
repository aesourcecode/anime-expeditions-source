local ServerScriptService = game:GetService("ServerScriptService")

local TrialGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Trial)

local BallinEvent = {}
BallinEvent.__index = BallinEvent
setmetatable(BallinEvent, TrialGamemode)

type BallinEvent = typeof(setmetatable({} :: {}, BallinEvent))
export type Class = BallinEvent & TrialGamemode.Class

function BallinEvent.new(params: TrialGamemode.Parameters?): Class
    local self = setmetatable(TrialGamemode.new(params) :: any, BallinEvent) :: Class

    return self
end

function BallinEvent.OnRewardCutscene(self: Class, player: Player, isVictory: boolean, gameResultData: {})
    if not isVictory then
        return
    end

    local gamePlayerClass = self:GetGamePlayer(player)
    gamePlayerClass.PlayerClass:QueueCutscenes({ { SceneId = "DragonBallBallingCutscene" } }, true)
end

function BallinEvent.HasNextStage(self: Class)
    return false
end

function BallinEvent.VerifyAllPlayersCanPlay(self: Class)
    return true
end

function BallinEvent.Next(self: Class) end
function BallinEvent.SetNextParameters(self: Class) end

return BallinEvent
