local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek

local function isComplete(question, answer: unknown): boolean
    if question.Type == "TrueOrFalse" then
        return type(answer) == "boolean"
    end
    if question.Type == "Text" then
        return type(answer) == "string" and #answer <= 1000 and string.find(answer, "%S") ~= nil
    end
    if question.Type == "Rating" then
        return type(answer) == "number"
            and answer == answer
            and answer % 1 == 0
            and answer >= 1
            and answer <= (question.MaxRating or 10)
    end
    if question.Type == "MultipleChoice" then
        if type(answer) ~= "table" or #answer == 0 or #answer > (question.MaxChoices or 1) then
            return false
        end
        local seen = {}
        for _, index in answer do
            if type(index) ~= "number" or not (question.Choices or {})[index] or seen[index] then
                return false
            end
            seen[index] = true
        end
        return true
    end
    return false
end

return function(scope: Fusion.Scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State)
    local eventStates = props.EventStates
    local surveys = scope:Fallback(scope:KeyOf(eventStates.Info, "Surveys"), {})
    local orderedSurveys = scope:Computed(function(use)
        local definitions = use(surveys)
        local names = {}
        for name in definitions do
            table.insert(names, name)
        end
        table.sort(names, function(a, b)
            local aOrder, bOrder = definitions[a].LayoutOrder or 100, definitions[b].LayoutOrder or 100
            return if aOrder == bOrder then a < b else aOrder < bOrder
        end)
        return names
    end)
    local selected = scope:Value(peek(props.SurveyName))
    local drafts = scope:Value({})
    local busy = scope:Value(false)
    local message = scope:Value("")
    local submitted = scope:Value({})
    local playerLevel = props.PlayerLevel or scope:KeyOf(Dependencies.PlayerData, "Level")
    local function reconcileSelection()
        local definitions = peek(surveys)
        if definitions[peek(selected)] then
            return
        end
        local data = peek(eventStates.PlayerData) or {}
        local names = peek(orderedSurveys)
        for _, name in names do
            if not (data[name] or {}).Answered then
                selected:set(name)
                return
            end
        end
        selected:set(names[1])
    end
    scope:Observer(orderedSurveys):onBind(reconcileSelection)
    local survey = scope:Fallback(scope:KeyOf(surveys, selected), {})
    local surveyData = scope:Fallback(scope:KeyOf(eventStates.PlayerData, selected), {})
    local questions = scope:Fallback(scope:KeyOf(survey, "Questions"), {})
    local completedSurveys = scope:Computed(function(use)
        local output = table.clone(use(submitted))
        for name, data in use(eventStates.PlayerData) or {} do
            if type(data) == "table" and data.Answered == true then
                output[name] = true
            end
        end
        return output
    end)
    local completed = scope:Computed(function(use)
        return use(completedSurveys)[use(selected)] == true
    end)
    local locked = scope:Computed(function(use)
        return (use(playerLevel) or 0) < (use(survey).RequiredLevel or 0)
    end)
    local disabled = scope:Or(busy, completed, locked)
    local answers = scope:Computed(function(use)
        local saved = use(surveyData)
        if saved.Answered == true then
            return saved.Questions or {}
        end
        local output = table.clone(saved.Questions or {})
        for index, value in use(drafts)[use(selected)] or {} do
            output[index] = value
        end
        return output
    end)
    local answeredCount = scope:Computed(function(use)
        local count = 0
        local current = use(answers)
        for index, question in use(questions) do
            if isComplete(question, current[index]) then
                count += 1
            end
        end
        return count
    end)
    local questionCount = scope:Length(questions)
    local canSubmit = scope:Computed(function(use)
        return not use(disabled) and use(questionCount) > 0 and use(answeredCount) == use(questionCount)
    end)
    local function selectSurvey(name)
        if peek(busy) or not peek(surveys)[name] then
            return
        end
        message:set("")
        selected:set(name)
    end
    local function changeAnswer(parameter, value)
        if peek(disabled) then
            return false
        end
        local index = tonumber(parameter)
        if not index or not peek(questions)[index] then
            return false
        end
        local allDrafts = table.clone(peek(drafts))
        local name = peek(selected)
        local draft = table.clone(allDrafts[name] or {})
        draft[index] = if type(value) == "table" then table.clone(value) else value
        allDrafts[name] = draft
        drafts:set(allDrafts)
        message:set("")
        return true
    end
    local parameters = scope:Computed(function(use, scope)
        local output = {}
        for index, question in use(questions) do
            table.insert(output, {
                Parameter = tostring(index),
                DisplayName = `{index}. {question.Prompt}`,
                InputType = "SurveyAnswer",
                QuestionType = question.Type,
                -- The slider thumb has 8px of vertical space inside its row.
                RowGap = UDim.new(0, if question.Type == "Rating" then 2 else 10),
                Value = scope:KeyOf(answers, index),
                Default = if question.Type == "Text" then "" else nil,
                MaxRating = question.MaxRating,
                MaxChoices = question.MaxChoices,
                Choices = question.Choices,
                Disabled = disabled
            })
        end
        return output
    end)
    local function submit()
        if not peek(canSubmit) then
            return
        end
        busy:set(true)
        message:set("Saving your answers...")
        local name = peek(selected)
        local eventId = peek(eventStates.EventId)
        local snapshot = Utils.deepCopy(peek(answers))
        local count = peek(questionCount)
        table.insert(
            scope,
            task.defer(function()
                local success, result = pcall(function()
                    if props.OnSubmit then
                        return props.OnSubmit(name, snapshot)
                    end
                    -- AnswerSurvey has a global one-second cooldown. Wait for replicated
                    -- acknowledgement before sending the next answer or claiming rewards.
                    for index = 1, count do
                        local data = (peek(eventStates.PlayerData) or {})[name] or {}
                        if Utils.isDeepEqual((data.Questions or {})[index], snapshot[index]) then
                            continue
                        end
                        message:set(`Saving answer {index} of {count}...`)
                        task.wait(1.1)
                        Actions.FireEventReplica(eventId, "AnswerSurvey", name, index, snapshot[index])
                        local deadline = os.clock() + 8
                        repeat
                            task.wait(0.1)
                            data = (peek(eventStates.PlayerData) or {})[name] or {}
                        until Utils.isDeepEqual((data.Questions or {})[index], snapshot[index])
                            or os.clock() >= deadline
                        if not Utils.isDeepEqual((data.Questions or {})[index], snapshot[index]) then
                            return false
                        end
                    end
                    message:set("Submitting your survey...")
                    task.wait(0.3) -- EventClass's shared request cooldown.
                    return Actions.RequestEventReplica(scope, eventId, "SubmitSurvey", name)
                end)
                busy:set(false)
                local confirmed = ((peek(eventStates.PlayerData) or {})[name] or {}).Answered == true
                if confirmed or (success and result == true) then
                    local completedSurveys = table.clone(peek(submitted))
                    completedSurveys[name] = true
                    submitted:set(completedSurveys)
                    message:set("Thanks for helping improve Anime Expeditions!")
                else
                    message:set("Couldn't submit yet. Your answers are still here. Please try again.")
                    if not success then
                        warn("Survey submission failed:", result)
                    end
                end
            end)
        )
    end
    return {
        Surveys = surveys,
        OrderedSurveys = orderedSurveys,
        Selected = selected,
        Survey = survey,
        Questions = questions,
        Parameters = parameters,
        Answers = answers,
        Completed = completed,
        CompletedSurveys = completedSurveys,
        Locked = locked,
        Busy = busy,
        Disabled = disabled,
        CanSubmit = canSubmit,
        AnsweredCount = answeredCount,
        QuestionCount = questionCount,
        Message = message,
        Select = selectSurvey,
        ChangeAnswer = changeAnswer,
        Submit = submit
    }
end
