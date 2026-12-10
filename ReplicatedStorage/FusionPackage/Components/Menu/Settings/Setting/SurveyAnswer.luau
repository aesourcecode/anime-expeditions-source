local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Slider = require(Package.Components.Base.Slider)
}

-- A ParameterInputs adapter. Answer values retain the server's native types.
return function(scope: Fusion.Scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local questionType = peek(props.QuestionType)
    local gradient = props.Gradient or Colors.Gradients.BrightBlue
    local textSize = props.TextSize or 22
    local fontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.Bold)
    local function change(value)
        if not peek(props.Disabled) then
            return props.OnChange(value)
        end
    end
    local function label(text, order)
        return scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = text,
            TextSize = 18,
            FontFace = fontFace,
            StrokeThickness = 1.5,
            TextTransparency = 0.35,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            LayoutOrder = order
        })
    end
    local content = {}
    if questionType == "Rating" then
        local maxRating = math.max(peek(props.MaxRating) or 10, 1)
        local rating = scope:Computed(function(use)
            const answer: unknown = use(props.Value)
            return if type(answer) == "number" then math.clamp(answer, 1, maxRating) else 1
        end)
        -- A visible thumb at 1 is only a placeholder until the player chooses.
        local preview = scope:Value(if type(peek(props.Value)) == "number" then peek(props.Value) else nil)
        scope:Observer(props.Value):onChange(function()
            local answer = peek(props.Value)
            preview:set(if type(answer) == "number" then answer else nil)
        end)
        content.Input = scope:Block({
            Name = "SurveyRating",
            Size = UDim2.new(1, 0, 0, 52),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 20),
            [Children] = {
                scope:New "UIPadding" { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) },
                scope:Slider({
                    Name = "SurveyRatingSlider",
                    Size = UDim2.new(1, 0, 0, 28),
                    Value = rating,
                    Min = 1,
                    Max = maxRating,
                    Step = 1,
                    Gradient = gradient,
                    Disabled = props.Disabled,
                    DragUpdates = false,
                    OnDrag = function(value)
                        if not peek(props.Disabled) then
                            preview:set(math.clamp(math.round(value), 1, maxRating))
                        end
                    end,
                    OnChange = function(value)
                        if peek(props.Disabled) then
                            return
                        end
                        value = math.clamp(math.round(value), 1, maxRating)
                        preview:set(value)
                        change(value)
                    end,
                    [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                }),
                scope:StyledTextLabel({
                    Name = "RatingValue",
                    Size = UDim2.fromOffset(104, 48),
                    Text = scope:Computed(function(use)
                        local value = use(preview)
                        return `{if value then tostring(value) else "—"} / {maxRating}`
                    end),
                    TextSize = 24,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    TextGradient = gradient,
                    StrokeThickness = 2,
                    LayoutOrder = 10
                })
            }
        })
        content.Hint = label(
            scope:Computed(function(use)
                return if type(use(props.Value)) == "number"
                    then `Rating selected · 1–{maxRating}`
                    else `Drag the slider to choose a rating · 1–{maxRating}`
            end),
            10
        )
    elseif questionType == "Text" then
        local initial = peek(props.Value)
        local text = scope:Value(if type(initial) == "string" then initial else "")
        local focused = false
        local changing = false
        local limit = 1000 -- Matches SurveyEvent's byte limit, including pasted UTF-8 text.
        scope:Observer(props.Value):onChange(function()
            if focused then
                return
            end
            local value = peek(props.Value)
            text:set(if type(value) == "string" then value else "")
        end)
        local function onTextChanged(value)
            if changing or not focused then
                return
            end
            if #value > limit then
                local boundary = utf8.offset(value, 0, limit + 1)
                value = string.sub(value, 1, (boundary or limit + 1) - 1)
            end
            changing = true
            text:set(value)
            change(value)
            changing = false
        end
        -- Keep the border outside the text padding, like the shared TextBox.
        content.Input = scope:New "Frame" {
            Name = "SurveyTextField",
            Size = UDim2.new(1, 0, 0, 112),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            [Children] = {
                scope:New "UICorner" { CornerRadius = UDim.new(0, 6) },
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    Transparency = 0.85,
                    CornerRadius = UDim.new(0, 6),
                    ZIndex = 10
                }),
                scope:New "TextBox" {
                    Name = "SurveyTextAnswer",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = text,
                    PlaceholderText = "Share your thoughts...",
                    PlaceholderColor3 = Color3.fromRGB(145, 145, 145),
                    TextColor3 = Colors.White,
                    FontFace = fontFace,
                    TextSize = textSize,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = true,
                    MultiLine = true,
                    ClearTextOnFocus = false,
                    TextEditable = scope:Not(props.Disabled),
                    ClipsDescendants = true,
                    [Fusion.OnChange("Text")] = onTextChanged,
                    [OnEvent("Focused")] = function()
                        focused = true
                    end,
                    [OnEvent("FocusLost")] = function()
                        focused = false
                    end,
                    [Children] = scope:New "UIPadding" {
                        -- Montserrat's line box adds space above the visible glyphs.
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }
                }
            }
        }
        content.Hint = label(
            scope:Computed(function(use)
                return `{utf8.len(use(text)) or #use(text)} characters`
            end),
            10
        )
    else
        local options = {}
        if questionType == "TrueOrFalse" then
            options = { { Value = true, Text = "Yes" }, { Value = false, Text = "No" } }
        elseif questionType == "MultipleChoice" then
            for index, choice in peek(props.Choices) or {} do
                table.insert(options, { Value = index, Text = choice.Choice or tostring(choice) })
            end
        end
        local columns = if questionType == "MultipleChoice" then 1 else 2
        columns = math.max(columns, 1)
        local buttons = {}
        for index, option in options do
            local selected = scope:Computed(function(use)
                local value = use(props.Value)
                return if questionType == "MultipleChoice"
                    then type(value) == "table" and table.find(value, option.Value) ~= nil
                    else value == option.Value
            end)
            local atLimit = scope:Computed(function(use)
                local value = use(props.Value)
                return questionType == "MultipleChoice"
                    and type(value) == "table"
                    and #value >= (use(props.MaxChoices) or 1)
                    and not use(selected)
            end)
            buttons[index] = scope:PrimaryButton({
                Name = `SurveyOption_{index}`,
                Size = UDim2.new(1 / columns, -8 * (columns - 1) / columns - 2, 0, 48),
                Text = scope:Computed(function(use)
                    return if questionType == "MultipleChoice" and use(selected)
                        then `✓  {option.Text}`
                        else option.Text
                end),
                TextSize = textSize,
                FontFace = fontFace,
                Gradient = scope:Switch(selected)({ [true] = gradient, [false] = Colors.Gradients.DarkGrey }),
                Outlined = selected,
                Disabled = scope:Or(props.Disabled, atLimit),
                LayoutOrder = index,
                [OnEvent("Activated")] = function()
                    if peek(props.Disabled) then
                        return
                    end
                    if questionType ~= "MultipleChoice" then
                        change(option.Value)
                        return
                    end
                    local current = peek(props.Value)
                    local values = if type(current) == "table" then table.clone(current) else {}
                    local position = table.find(values, option.Value)
                    if position then
                        table.remove(values, position)
                    elseif #values < (peek(props.MaxChoices) or 1) then
                        table.insert(values, option.Value)
                    else
                        return
                    end
                    table.sort(values)
                    change(values)
                end
            })
        end
        content.Options = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            Wraps = true,
            Padding = UDim.new(0, 8),
            [Children] = buttons
        })
        content.Hint = label(
            scope:Computed(function(use)
                local value = use(props.Value)
                if questionType == "MultipleChoice" then
                    return `Choose up to {use(props.MaxChoices) or 1} · {if type(value) == "table" then #value else 0} selected`
                elseif questionType == "TrueOrFalse" then
                    return if type(value) == "boolean" then "Answer selected" else "Choose one answer"
                end
                return "Unsupported question type"
            end),
            10
        )
    end
    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        -- Match the visible gap: the slider contributes another 8px internally.
        Padding = UDim.new(0, if questionType == "Rating" then 6 else 14),
        [Children] = content
    })
end
