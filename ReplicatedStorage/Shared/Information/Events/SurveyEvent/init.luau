local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Surveys = require(script.Surveys)

export type SurveyType = "Rating" | "MultipleChoice" | "Text" | "TrueOrFalse"
export type Question = {
    Prompt: string,
    Type: SurveyType
}

export type SurveyData = {
    Answered: boolean,
    Questions: { [number]: boolean }
}

const QUESTION_TYPE_ANSWER_TYPES = {
    TrueOrFalse = "boolean"
}

const QUESTION_TYPE_ANSWER_VALIDATORS = {
    Text = function(answer: string, questionInfo): boolean
        if typeof(answer) ~= "string" or string.len(answer) > 1000 then
            return false
        end
        return true
    end,
    Rating = function(answer: number, questionInfo): boolean
        return answer >= 1 and answer <= questionInfo.MaxRating
    end,
    MultipleChoice = function(answer: { number }, questionInfo): boolean
        if #answer > questionInfo.MaxChoices then
            return false
        end

        local seen = {}
        for _, choiceIndex in answer do
            if typeof(choiceIndex) ~= "number" then
                return false
            end
            if not questionInfo.Choices[choiceIndex] then
                return false
            end
            if seen[choiceIndex] then
                return false
            end
            seen[choiceIndex] = true
        end

        return true
    end
}

local Event = {
    DataKey = script.Name,
    Version = 1,
    DisplayName = "Surveys",
    Layout = "SurveyEvent",
    Background = "ElementalWeather",
    Gradient = Colors.Gradients.BrightBlue,

    QuestCategories = { script.Name },
    Surveys = Surveys,

    Permanent = true,
    HideFromMenu = true
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetSurvey(surveyName: string): {}?
    return Surveys[surveyName]
end

function Event:IsAnswerValid(surveyName: string, questionIndex: number, answer: any): boolean
    local surveyInfo = self:GetSurvey(surveyName)
    if not surveyInfo or not surveyInfo.Questions[questionIndex] then
        return false
    end

    local questionInfo = surveyInfo.Questions[questionIndex]
    local answerType = questionInfo.Type

    local respectedType = QUESTION_TYPE_ANSWER_TYPES[answerType]
    if respectedType and respectedType ~= typeof(answer) then
        return false
    end

    local validator = QUESTION_TYPE_ANSWER_VALIDATORS[answerType]
    if validator and not validator(answer, questionInfo) then
        return false
    end

    return true
end

return Event
