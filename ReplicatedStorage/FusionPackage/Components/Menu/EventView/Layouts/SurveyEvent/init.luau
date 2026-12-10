local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local HEADING_FONT = Font.fromName("FredokaOne")
local SECTION_TEXT_SIZE = 24
local Components = {
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    SurveyController = require(script.Controller),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions)
}

type Properties = {
    EventStates: any,
    SurveyName: string?,
    PlayerLevel: Fusion.UsedAs<number>?,
    OnSubmit: ((surveyName: string, answers: {}) -> boolean)?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates
    local survey = scope:SurveyController(props)
    local gradient = scope:Fallback(eventStates.Gradient, Colors.Gradients.BrightBlue)
    local intro = scope:Intro(12)
    local hasSurvey = scope:IsValid(survey.Selected)
    local rewards = scope:Computed(function(use)
        return use(survey.Survey).Rewards
            or {
                { Asset = "Gem", Amount = 500 },
                { Asset = "TraitReroll", Amount = 5 }
            }
    end)
    local status = scope:Computed(function(use)
        if not use(hasSurvey) then
            return "New surveys will appear here when available."
        end
        if use(survey.Completed) then
            return "Survey completed. Thank you for your feedback!"
        end
        if use(survey.Message) ~= "" then
            return use(survey.Message)
        end
        if use(survey.Locked) then
            return `Reach level {use(survey.Survey).RequiredLevel} to submit this survey.`
        end
        if use(survey.CanSubmit) then
            return "All set! Submit your feedback to claim your rewards."
        end
        return "Answer every question to submit your feedback."
    end)
    local function padding(amount)
        return scope:New "UIPadding" {
            PaddingTop = UDim.new(0, amount),
            PaddingBottom = UDim.new(0, amount),
            PaddingLeft = UDim.new(0, amount),
            PaddingRight = UDim.new(0, amount)
        }
    end
    local function flex()
        return scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
    end
    local function textLabel(text, size, order, transparency)
        return scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = text,
            TextSize = size,
            TextTransparency = transparency or 0,
            FontFace = if size >= 24 then HEADING_FONT else BODY_FONT,
            StrokeThickness = if size >= 32 then 2.5 else 1.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            LayoutOrder = order
        })
    end
    -- Both EventView and SingleMenu own DeviceScale. This layout inherits it.
    return scope:StyledBlock({
        Name = "SurveyEvent",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,
        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 24), true),
                PaddingLeft = scope:InsetPadding("Left", scope:Lerp(UDim.new(0, 72), UDim.new(0, 32), intro), true),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), true)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                -- Match the tight header stacks used by the other event menus.
                Padding = UDim.new(0, -2),
                LayoutOrder = 0,
                [Children] = {
                    scope:GlowTextLabel({
                        Size = UDim2.new(),
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "PLAYER FEEDBACK",
                        TextSize = 18,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextYAlignment = Enum.TextYAlignment.Top
                    }),
                    textLabel(scope:Fallback(eventStates.DisplayName, "Surveys"), 48, 10),
                    textLabel("Help shape the next expedition. Share your thoughts and earn rewards.", 20, 20, 0.2),
                    scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        LayoutOrder = 30,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12)
                            },
                            scope:EventTimer({
                                EventStates = eventStates
                            })
                        }
                    })
                }
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 24),
                LayoutOrder = 10,
                [Children] = {
                    flex(),
                    Sidebar = scope:Block({
                        Size = UDim2.new(0, 300, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 0,
                        [Children] = {
                            Surveys = scope:Computed(function(use, scope)
                                local count = #use(survey.OrderedSurveys)
                                local compact = count <= 3
                                local constructor = if compact
                                    then Components.DarkGrayBlock
                                    else Components.DarkGrayScrollingFrame
                                return constructor(scope, {
                                    Size = UDim2.new(1, 0, 0, math.min(56 + count * 72, 360)),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 8),
                                    BackgroundTransparency = 0.2,
                                    PaddingTop = UDim.new(0, 16),
                                    PaddingBottom = UDim.new(0, 16),
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16),
                                    Content = {
                                        if compact
                                            then scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 16),
                                                PaddingBottom = UDim.new(0, 16),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            }
                                            else nil,
                                        textLabel("Available surveys", SECTION_TEXT_SIZE, -10),
                                        scope:ForPairs(survey.OrderedSurveys, function(use, scope, index, name)
                                            local selected = scope:IsEqual(survey.Selected, name)
                                            local info = scope:KeyOf(survey.Surveys, name)
                                            local completed = scope:KeyOf(survey.CompletedSurveys, name)
                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(1, 0, 0, 64),
                                                    Text = scope:Computed(function(use)
                                                        local title = (use(info) or {}).DisplayName or name
                                                        return if use(completed)
                                                                or (use(selected) and use(survey.Completed))
                                                            then `✓  {title}`
                                                            else title
                                                    end),
                                                    TextSize = 22,
                                                    FontFace = HEADING_FONT,
                                                    Gradient = scope:Switch(selected)({
                                                        [true] = gradient,
                                                        [false] = Colors.Gradients.DarkGrey
                                                    }),
                                                    Outlined = selected,
                                                    Disabled = survey.Busy,
                                                    LayoutOrder = index,
                                                    [OnEvent("Activated")] = function()
                                                        survey.Select(name)
                                                    end
                                                })
                                        end)
                                    }
                                })
                            end),
                            Rewards = scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,
                                Visible = hasSurvey,
                                Content = {
                                    padding(16),
                                    textLabel(
                                        scope:Switch(survey.Completed)({
                                            [true] = "Rewards claimed",
                                            [false] = "Completion rewards"
                                        }),
                                        SECTION_TEXT_SIZE,
                                        0
                                    ),
                                    scope:BlackVirtualScroller({
                                        Name = "SurveyRewards",
                                        Size = UDim2.fromScale(1, 0),
                                        Rewards = rewards,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller,
                                        ItemHeight = 96,
                                        SlotSize = 96,
                                        ItemPadding = 12,
                                        Gradient = gradient,
                                        Intro = intro,
                                        Claimed = survey.Completed,
                                        HideChance = true,
                                        LayoutOrder = 10
                                    }),
                                    textLabel("Complete each survey once to collect its rewards.", 18, 20, 0.35)
                                }
                            }),
                            Actions = scope:Computed(function(use, scope)
                                if use(eventStates.HasFooter) then
                                    return scope:EventActions({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        EventStates = eventStates,
                                        ButtonSize = UDim2.new(1, 0, 0, 56),
                                        ButtonTextSize = 22,
                                        Theme = "Black",
                                        LayoutOrder = 20
                                    })
                                end
                            end)
                        }
                    }),
                    Form = scope:BlackBlock({
                        Name = "SurveyForm",
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 12),
                        BackgroundTransparency = 0.5,
                        LayoutOrder = 10,
                        Content = {
                            padding(16),
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 2),
                                LayoutOrder = 0,
                                [Children] = {
                                    Title = textLabel(
                                        scope:Computed(function(use)
                                            return use(survey.Survey).DisplayName or "No surveys available"
                                        end),
                                        SECTION_TEXT_SIZE,
                                        0
                                    ),
                                    Progress = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,
                                        Visible = hasSurvey,
                                        [Children] = {
                                            textLabel(
                                                scope:Computed(function(use)
                                                    return if use(survey.Completed)
                                                        then "Completed"
                                                        else `{use(survey.AnsweredCount)} / {use(
                                                            survey.QuestionCount
                                                        )} answered`
                                                end),
                                                20,
                                                0,
                                                0.2
                                            ),
                                            scope:Bar({
                                                Size = UDim2.new(1, 0, 0, 10),
                                                Gradient = gradient,
                                                BackgroundColor = Colors.DarkGray,
                                                Divisions = scope:Computed(function(use)
                                                    return use(survey.QuestionCount) - 1
                                                end),
                                                Progress = scope:Computed(function(use)
                                                    return if use(survey.Completed)
                                                        then 1
                                                        else use(survey.AnsweredCount) / math.max(
                                                            use(survey.QuestionCount),
                                                            1
                                                        )
                                                end),
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                }
                            }),
                            Questions = scope:Computed(function(use, scope)
                                -- Remount on selection so each survey opens at the top.
                                use(survey.Selected)
                                return scope:ParameterInputs({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Parameters = survey.Parameters,
                                    Gradient = gradient,
                                    ItemsPerRow = 1,
                                    FontFace = BODY_FONT,
                                    FitLabelHeight = true,
                                    RowGap = UDim.new(0, 6),
                                    RowVerticalPadding = UDim.new(0, 12),
                                    LabelProps = {
                                        FontFace = HEADING_FONT,
                                        StrokeThickness = 1.5,
                                        TextYAlignment = Enum.TextYAlignment.Top,
                                        TextWrapped = true
                                    },
                                    Padding = UDim.new(0, 12),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12),
                                    LayoutOrder = 20,
                                    OnParameterChanged = survey.ChangeAnswer,
                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            end),
                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 30,
                                [Children] = {
                                    textLabel(status, 20, 0, 0.15),
                                    scope:PrimaryButton({
                                        Name = "SubmitSurvey",
                                        Size = UDim2.new(1, 0, 0, 56),
                                        Text = scope:Computed(function(use)
                                            if use(survey.Completed) then
                                                return "Survey completed"
                                            end
                                            if use(survey.Busy) then
                                                return "Submitting..."
                                            end
                                            if use(survey.Locked) then
                                                return `Requires level {use(survey.Survey).RequiredLevel}`
                                            end
                                            return "Submit & claim rewards"
                                        end),
                                        TextSize = 24,
                                        FontFace = HEADING_FONT,
                                        Gradient = Colors.Gradients.Green,
                                        Disabled = scope:Not(survey.CanSubmit),
                                        Visible = hasSurvey,
                                        LayoutOrder = 10,
                                        [OnEvent("Activated")] = survey.Submit
                                    })
                                }
                            })
                        },
                        [Children] = flex()
                    })
                }
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = scope:Lerp(1, 0.85, intro),
            BorderSizePixel = 0
        },
        [Children] = flex()
    })
end
