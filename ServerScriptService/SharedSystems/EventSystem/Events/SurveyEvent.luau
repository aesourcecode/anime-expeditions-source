local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)

local SurveyEvent = {}
SurveyEvent.__index = SurveyEvent

const DefaultSurveyData = {
    Answered = false,
    Questions = {}
}

const DefaultSurveyRewards = {
    { Asset = "Gem", Amount = 500 },
    { Asset = "TraitReroll", Amount = 5 }
}

type SurveyEvent = typeof(setmetatable({} :: {}, SurveyEvent))
export type Class = SurveyEvent & EventClass.Class

function SurveyEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, SurveyEvent) :: Class
    setmetatable(SurveyEvent, EventClass)

    return self
end

function SurveyEvent.ResetSurveyData(self: Class, player: Player, surveyName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass or not self.EventInfo:GetSurvey(surveyName) then
        return
    end

    self:SetPlayerEventData(player, { surveyName }, TableUtils.Copy(DefaultSurveyData, true))
end

-- Somehow store the answers, im not sure whether to memorystore or use my
-- externalstorage, but this can be figured out later
function SurveyEvent.StoreSurveyAnswers(self: Class, surveyName: string, surveyData: {}) end

function SurveyEvent.Request_AnswerSurvey(
    self: Class,
    player: Player,
    surveyName: string,
    questionIndex: number,
    answer: any
)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Request_AnswerSurvey", 1) then
        return
    end

    local surveyInfo = self.EventInfo:GetSurvey(surveyName)
    if not surveyInfo or not Utils:VerifyNumber(questionIndex) or answer == nil then
        return
    end

    local surveyData = self:GetPlayerEventData(player, { surveyName }) or DefaultSurveyData
    if not surveyInfo.Questions[questionIndex] then
        return
    end

    if surveyData.Answered == true then
        playerClass:SendWarning("You have already completed this survey!")
        return
    end

    if not self.EventInfo:IsAnswerValid(surveyName, questionIndex, answer) then
        playerClass:SendWarning("This is not a valid answer!")
        return
    end

    self:SetPlayerEventData(player, { surveyName, "Questions", questionIndex }, answer)
end

function SurveyEvent.Request_SubmitSurvey(self: Class, player: Player, surveyName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Request_SubmitSurvey", 1) then
        return
    end

    local surveyInfo = self.EventInfo:GetSurvey(surveyName)
    if not surveyInfo then
        return
    end

    if surveyInfo.RequiredLevel and playerClass:GetPlayerLevel() < surveyInfo.RequiredLevel then
        playerClass:SendWarning(`You need to be level {surveyInfo.RequiredLevel} to answer this survey!`)
        return
    end

    local surveyData = self:GetPlayerEventData(player, { surveyName })
    if not surveyData or surveyData.Answered == true then
        return
    end

    for index, questionPrompt in surveyInfo.Questions do
        if surveyData.Questions[index] == nil then
            playerClass:SendWarning("You need to answer all the questions!")
            return
        end
    end

    playerClass:AddRewardEntries(surveyInfo.Rewards or DefaultSurveyRewards, nil, true, nil, {
        SourceType = "Survey",
        SourceSku = surveyName
    })
    self:SetPlayerEventData(player, { surveyName, "Answered" }, true)

    self:StoreSurveyAnswers(surveyName, surveyData)

    return true
end

return SurveyEvent
