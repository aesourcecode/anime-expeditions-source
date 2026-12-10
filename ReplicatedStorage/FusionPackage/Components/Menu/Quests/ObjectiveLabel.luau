local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    RarityStar = require(Package.Components.Decals.RarityStar),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    UnitTrialButton = require(Package.Components.Menu.Quests.UnitTrialButton)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    Objective: Fusion.UsedAs<string>,

    Description: Fusion.UsedAs<string>?,
    Progress: Fusion.UsedAs<number>?,
    Goal: Fusion.UsedAs<number>?,
    ProgressContent: Fusion.Child?,

    Gradient: Fusion.UsedAs<ColorSequence>,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    BarBackgroundTransparency: Fusion.UsedAs<number>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    TextTransparency: Fusion.UsedAs<number>?,
    TextSize: Fusion.UsedAs<number>?,
    TextColor3: Fusion.UsedAs<Color3>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    FontFace: Fusion.UsedAs<Font>?,
    Padding: Fusion.UsedAs<UDim>?,
    ContentPadding: Fusion.UsedAs<UDim>?,
    UseAbsoluteContentSize: boolean?,
    LayoutOrder: Fusion.UsedAs<number>,
    Interactable: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    TextSize = 17,
    TextTransparency = 0.2,
    TextColor3 = Colors.White,
    TextXAlignment = Enum.TextXAlignment.Left,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local questStates: QuestDataProcessor.State = props.QuestStates or {}
    local objectiveInfo = scope:KeyOf(questStates.Objectives, props.Objective)
    local progress = scope:Fallback(props.Progress, scope:KeyOf(questStates.ObjectiveProgress, props.Objective))
    local description = scope:Fallback(props.Description, scope:KeyOf(objectiveInfo, "Description"))
    local goal = scope:Fallback(props.Goal, scope:KeyOf(objectiveInfo, "Goal"))
    local layoutOrder = scope:TKeyOf(objectiveInfo, { "LayoutOrder" }, 1)

    local hint = scope:KeyOf(objectiveInfo, "Hint")
    local hasHint = scope:IsValid(hint)

    local formattedDescription = scope:Output(Actions.FormatQuestDescription, description, objectiveInfo)
    local barProgress = scope:Computed(function(use, scope: typeof(scope))
        local progress = use(progress) or 0
        local goal = use(goal) or 1
        return math.clamp(progress / goal, 0, 1)
    end)

    -- Unit Trial
    local objectiveType = scope:KeyOf(objectiveInfo, "Type")
    local conditions = scope:KeyOf(objectiveInfo, "Conditions")
    local trialUnit = scope:Computed(function(use, scope: typeof(scope))
        local objectiveType = use(objectiveType)
        if objectiveType ~= "FinishMap" then
            return
        end

        local conditions = use(conditions) or {}
        for _, conditionInfo in conditions do
            if conditionInfo.ValueName == "TrialUnit" then
                return conditionInfo.Value
            end
        end
    end)
    local hasTrial = scope:IsValid(trialUnit)

    -- Styling
    local transparency = props.BackgroundTransparency or 0
    local isRightAligned = scope:IsEqual(props.TextXAlignment, Enum.TextXAlignment.Right)
    local bulletOrder = scope:Switch(isRightAligned)({
        [false] = 0,
        [true] = 20
    })
    local actionOrder = scope:Switch(isRightAligned)({
        [false] = 20,
        [true] = 0
    })

    -- Functions
    local function promptObjectiveHint()
        scope:ConfirmationPrompt({
            Title = "Objective Info",
            Text = hint,
            SubText = description,
            OnCancel = function() end,
            CancelText = "Close"
        })
    end

    return scope:StyledBlock({
        Name = props.Objective,
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = props.ContentPadding or UDim.new(0, 8),
        LayoutOrder = layoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = props.Padding or UDim.new(0, 8),
                PaddingRight = props.Padding or UDim.new(0, 8),
                PaddingTop = props.Padding or UDim.new(0, 8),
                PaddingBottom = props.Padding or UDim.new(0, 8)
            },
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    Description = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = `•`,
                                LayoutOrder = bulletOrder,
                                TextSize = props.TextSize,
                                TextColor3 = props.TextColor3,
                                TextTransparency = props.TextTransparency,
                                StrokeTransparency = props.StrokeTransparency,
                                FontFace = props.FontFace
                            }),
                            scope:SplitTextLabel({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                UseAbsoluteContentSize = props.UseAbsoluteContentSize,
                                Text = formattedDescription,
                                TextSize = props.TextSize,
                                TextColor3 = props.TextColor3,
                                TextTransparency = props.TextTransparency,
                                TextXAlignment = props.TextXAlignment,
                                StrokeTransparency = props.StrokeTransparency,
                                FontFace = props.FontFace,
                                Processors = TextProcessors.Quest,
                                TextWrapped = true,
                                Interactable = props.Interactable,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Action = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasTrial) then
                            return scope:UnitTrialButton({
                                Size = UDim2.fromOffset(32, 32),
                                Icon = Images.Icons_26px.Sword,
                                Gradient = props.Gradient,
                                TrialUnit = trialUnit,
                                LayoutOrder = actionOrder,

                                [Keys.Tooltip] = "Enter Trial"
                            })
                        end
                        if use(hasHint) then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(32, 32),
                                Icon = Images.Icons_26px.RightArrow,
                                Gradient = props.Gradient,
                                LayoutOrder = actionOrder,

                                [Keys.Tooltip] = "Objective Info",
                                [OnEvent("Activated")] = promptObjectiveHint
                            })
                        end
                    end)
                }
            }),
            scope:Computed(function(use, scope: typeof(scope))
                local progressContent = use(props.ProgressContent)
                if progressContent then
                    return progressContent
                end

                return scope:LabeledBar({
                    Size = UDim2.new(1, 0, 0, 8),
                    Progress = barProgress,
                    Gradient = props.Gradient,
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        local progress = use(progress) or 0
                        local goal = use(goal) or 1
                        progress = math.clamp(progress, 0, goal)
                        return `{Utils.formatNumber(progress)}/{Utils.formatNumber(goal)} {Utils.transparency(
                            `({math.round(progress / goal * 100)}%)`,
                            0.2
                        )}`
                    end),
                    TextSize = props.TextSize,
                    BackgroundTransparency = props.BarBackgroundTransparency,
                    FontFace = props.FontFace,
                    TextPosition = UDim2.fromScale(0.5, 0.45),
                    TextAnchorPoint = Vector2.new(0.5, 0.5),
                    LayoutOrder = 20
                })
            end)
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3 or Colors.DarkerGray,
                BackgroundTransparency = transparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 4)
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = scope:Lerp(0.5, 1, transparency),
                CornerRadius = UDim.new(0, 4)
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                Transparency = transparency,
                CornerRadius = UDim.new(0, 4)
            })
        }
    })
end
