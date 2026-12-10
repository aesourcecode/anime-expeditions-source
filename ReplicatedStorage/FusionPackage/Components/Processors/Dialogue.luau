local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    TweenedGraphemes = require(Package.Components.Processors.String.TweenedGraphemes),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PlayerProcessor = require(Package.Components.Processors.Player)
}

local function processor(scope: Fusion.Scope, dialogue: Fusion.UsedAs<Types.DialogueBlock>)
    local scope = innerScope(scope, Fusion, State, Components)
    local state = {
        Text = scope:Value(),
        Actions = scope:Value({}),
        Choices = scope:Value(),
        Name = scope:Value(),
        Unit = scope:Value(),
        Skin = scope:Value(),
        Username = scope:Value(),
        Gradient = scope:Value(),

        TextSkipped = scope:Value(false),
        AwaitingContinue = scope:Value(false),
        DialogueCompleted = scope:Value(false),

        TextCompleted = Utils.Signal.new(),
        ChoiceChosen = Utils.Signal.new(),
        DialogueContinued = Utils.Signal.new()
    }
    table.insert(scope, state.TextCompleted)
    table.insert(scope, state.ChoiceChosen)
    table.insert(scope, state.DialogueContinued)

    -- // Dialogue Block Processing
    local processThread
    local processedBlocks = {}
    local maxGraphemes = scope:Length(state.Text)
    local visibleGraphemes = scope:TweenedGraphemes({
        Text = state.Text,
        Skipped = state.TextSkipped
    })
    local isTextCompleted = scope:Computed(function(use, scope: typeof(scope))
        local maxGraphemes = use(maxGraphemes)
        local visibleGraphemes = use(visibleGraphemes)
        return maxGraphemes == visibleGraphemes
    end)

    scope:Observer(isTextCompleted):onChange(function()
        state.TextCompleted:Fire()
    end)

    local function processBlock(block: Types.DialogueBlock)
        if typeof(block) == "function" then
            block = block()
        end

        if typeof(block) == "string" then
            block = { Dialogue = block }
        end

        table.insert(processedBlocks, block)

        if block.Name then
            state.Name:set(block.Name)
        end
        if block.Gradient then
            state.Gradient:set(block.Gradient)
        end
        if block.Unit then
            state.Unit:set(block.Unit)
            state.Skin:set(block.Skin)
            state.Username:set(nil)
        elseif block.Username then
            state.Unit:set(nil)
            state.Skin:set(nil)
            state.Username:set(block.Username)
        end

        -- Actions
        local actions = block.Actions or {}
        for _, action in actions do
            local actionType = typeof(action)

            if actionType == "string" then
                action = Actions[action]
            elseif actionType == "table" then
                local actionName = action.Action
                local actionArguments = action.Arguments or {}
                local isScoped = action.Scoped

                if isScoped then
                    actionArguments = table.clone(actionArguments)
                    table.insert(actionArguments, 1, scope)
                end

                action = function()
                    Actions[actionName](table.unpack(actionArguments))
                end
            end

            local success, result = pcall(action)
            if not success then
                warn(`Dialogue Action {action} failed: {result}`)
            end
        end

        -- Dialogue Text
        local dialogue = block.Dialogue
        local dialogueType = type(dialogue)

        if dialogueType == "function" then
            dialogue = dialogue(block)
            dialogueType = type(dialogue)
        end
        if dialogueType == "string" then
            state.TextSkipped:set(false)
            if peek(state.Text) == dialogue then -- if text is same as previous text, fire completed
                state.TextCompleted:Fire()
            else
                state.Text:set(dialogue)
                state.TextCompleted:Wait()
            end
        elseif dialogueType == "table" then
            if dialogue[1] == nil then
                processBlock(dialogue)
            else
                for _, nestedBlock in dialogue do
                    processBlock(nestedBlock)
                end
            end
        elseif dialogueType ~= "nil" then
            warn(`Unrecognized dialogue type {dialogueType}`)
        end

        -- Choices
        local choices = table.clone(block.Choices or {})
        if next(choices) then
            if not block.NoLeaveOption then
                table.insert(choices, { Choice = "Leave", Actions = { "DialogueClose" }, Color = Colors.Gradients.Grey })
            end
            state.Choices:set(choices)

            local chosenIndex = state.ChoiceChosen:Wait()
            local chosenBlock = choices[chosenIndex] or choices[#choices]

            state.Choices:set(nil)
            processBlock(chosenBlock)
        elseif dialogueType == "string" then
            if block.Auto then
                task.wait(block.Auto)
            else
                state.AwaitingContinue:set(true)
                state.DialogueContinued:Wait()
                state.AwaitingContinue:set(false)
            end
        end

        if block.Back then
            processBlock(processedBlocks[#processedBlocks - block.Back])
        end
    end

    -- Start dialogue processing; if parent dialogue changed mid processing, cancel and
    -- begin processing new parent
    scope:Observer(dialogue):onBind(function()
        if processThread then
            task.cancel(processThread)
            processThread = nil
        end

        local block = peek(dialogue)
        if block then
            processThread = task.spawn(function()
                state.DialogueCompleted:set(false)
                processBlock(block)
                state.DialogueCompleted:set(true)
                processThread = nil
            end)
        end
    end)

    -- // Unit Parameter
    local unitStates = scope:UnitProcessor({
        Asset = scope:Flatten(state.Unit),
        Skin = state.Skin
    })
    local playerStates = scope:PlayerProcessor({
        Username = scope:Flatten(state.Username)
    })
    local hasPlayerModel = scope:IsValid(playerStates.Model)
    local model = scope:Fallback(unitStates.Model, playerStates.Model)

    -- // Bind External Actions
    scope:BindAction("DialogueSkipText", function()
        state.TextSkipped:set(true)
    end)
    scope:BindAction("DialogueChoiceChosen", function(chosenIndex: number)
        state.ChoiceChosen:Fire(chosenIndex)
    end)
    scope:BindAction("DialogueContinue", function()
        state.DialogueContinued:Fire()
    end)

    return {
        Text = state.Text,
        Actions = state.Actions,
        Choices = state.Choices,
        Gradient = state.Gradient,
        AwaitingContinue = state.AwaitingContinue,
        DialogueCompleted = state.DialogueCompleted,

        Name = scope:Fallback(state.Name, unitStates.Name, playerStates.DisplayName),
        Model = model,
        ViewportOffset = scope:Switch(hasPlayerModel)({
            [false] = unitStates.ViewportOffset
        }),
        HasModel = scope:IsValid(model, "Instance"),
        HasChoices = scope:IsValid(state.Choices, "table"),
        MaxGraphemes = maxGraphemes,
        VisibleGraphemes = visibleGraphemes,
        TextCompleted = isTextCompleted
    }
end

export type State = typeof(processor())
return processor
