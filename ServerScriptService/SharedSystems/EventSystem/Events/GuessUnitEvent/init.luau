local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

local GuessUnitEvent = {}
GuessUnitEvent.__index = GuessUnitEvent

type GuessUnitEvent = typeof(setmetatable({} :: {}, GuessUnitEvent))
export type Class = GuessUnitEvent & EventClass.Class

function GuessUnitEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, GuessUnitEvent) :: Class
    setmetatable(GuessUnitEvent, EventClass)

    return self
end

-- Returns the affected difficulties (to reward or set completion) depending on game
-- result. Winning higher difficulties includes lower difficulties
function GuessUnitEvent.GetAffectedDifficulties(
    self: Class,
    player: Player,
    difficulty: string,
    isVictory: boolean
): { [string]: true }
    local playerClass = PlayerClasses[player]
    local difficultyInfo = self.EventInfo.Difficulties[difficulty]
    local output = {}

    if isVictory then
        -- If won, auto clear all previous difficulties as well
        for otherDifficulty, otherInfo in self.EventInfo.Difficulties do
            if difficultyInfo.Priority < otherInfo.Priority then
                continue
            end

            local isAvailable =
                self.EventInfo:IsDifficultyAvailable(playerClass.Replica.Data, os.time(), otherDifficulty)
            if not isAvailable then
                continue
            end

            output[otherDifficulty] = true
        end
    else
        output[difficulty] = true
    end
    return output
end

-- Adds the specified difficulty's rewards, including any previous difficulties (if
-- available)
function GuessUnitEvent.AddDifficultyRewards(self: Class, player: Player, difficulty: string): { Types.RewardEntry }
    local playerClass = PlayerClasses[player]
    local difficultyInfo = self.EventInfo.Difficulties[difficulty]

    playerClass:IncrementStat(self.EventName .. difficulty, 1)
    playerClass:AddRewardEntries(difficultyInfo.Rewards, false, true, false, self:GetRewardSource())
end

function GuessUnitEvent.SetDifficultyCleared(
    self: Class,
    player: Player,
    difficulty: string,
    isVictory: boolean
): { Types.RewardEntry }
    local playerClass = PlayerClasses[player]
    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClearHistory", difficulty }, {
        IsVictory = isVictory,
        ClearTime = os.time()
    })
end

function GuessUnitEvent.Request_Retry(self: Class, player: Player, difficulty: string)
    local difficultyInfo = self.EventInfo.Difficulties[difficulty]
    assert(difficultyInfo, `invalid difficulty {difficulty}`)

    local playerClass = PlayerClasses[player]
    local canRetry = self.EventInfo:CanRetryDifficulty(playerClass.Replica.Data, os.time(), difficulty)
    if not canRetry then
        playerClass:SendWarning("You can't retry right now!")
        return
    end

    local hasAssets = playerClass:HasRecipe({ Requirements = difficultyInfo.RetryCost })
    if not hasAssets then
        playerClass:SendWarning("You don't have enough to retry!")
        return
    end

    local success = playerClass:TryRemoveRequirements(difficultyInfo.RetryCost, nil, self:GetRewardSource())
    if not success then
        playerClass:SendWarning("Unable to retry...")
        return
    end

    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClearHistory", difficulty }, nil)
end

function GuessUnitEvent.Request_GameResult(self: Class, player: Player, difficulty: string, isVictory: unknown)
    assert(typeof(isVictory) == "boolean", `invalid isVictory {isVictory}`)

    local difficultyInfo = self.EventInfo.Difficulties[difficulty]
    assert(difficultyInfo, `invalid difficulty {difficulty}`)

    local playerClass = PlayerClasses[player]
    local isAvailable = self.EventInfo:IsDifficultyAvailable(playerClass.Replica.Data, os.time(), difficulty)
    if not isAvailable then
        return
    end

    local affectedDifficulties = self:GetAffectedDifficulties(player, difficulty, isVictory)
    warn(affectedDifficulties)

    for affectedDifficulty in affectedDifficulties do
        warn(affectedDifficulty, isVictory)
        playerClass:IncrementQuestObjective("GuessThatUnit", 1, {
            Difficulty = affectedDifficulty,
            IsVictory = isVictory
        })
        self:SetDifficultyCleared(player, affectedDifficulty, isVictory)

        if isVictory then
            self:AddDifficultyRewards(player, affectedDifficulty)
        end
    end
end

return GuessUnitEvent
