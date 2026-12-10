local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Readiness = require(script.Readiness)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel)
}

export type Objective = Readiness.Objective
export type Data = Readiness.Data
export type Request = Readiness.Request
export type Properties = {
    Data: Fusion.UsedAs<Data>,
    Busy: Fusion.UsedAs<boolean>?,
    Visible: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    DeviceScale: Fusion.UsedAs<number>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    Parent: Instance?,
    OnContinue: ((Request) -> ())?,
    OnClose: (() -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.BrightBlue)
    local routeTitle = scope:KeyOf(props.Data, "RouteTitle")
    local objectives = scope:KeyOf(props.Data, "Objectives")
    local summary = scope:Computed(function(use)
        return Readiness.Summary(use(props.Data))
    end)
    local continueDisabled = scope:Computed(function(use)
        return props.OnContinue == nil
            or not Readiness.CanContinue(use(props.Data), use(props.Busy), use(props.Visible))
    end)

    -- ObjectiveLabel owns the whole objective presentation. Its LayoutOrder is read from
    -- Objectives metadata, so supply that narrow injectable state.
    local objectiveInfo = scope:Computed(function(use)
        local output = {}
        for index, objective in use(objectives) do
            output[objective.Id] = {
                Description = objective.Description,
                Goal = objective.Goal,
                LayoutOrder = index
            }
        end
        return output
    end)
    local objectiveStates = { Objectives = objectiveInfo }

    return scope:Menu({
        Name = "ExpeditionReadiness",
        Size = UDim2.fromOffset(680, 560),
        Title = "Expedition Readiness",
        HeaderHeight = 72,
        Gradient = gradient,
        DeviceScale = props.DeviceScale,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Visible = props.Visible,
        HideCloseButton = props.OnClose == nil,
        OnClose = props.OnClose,
        Parent = props.Parent,

        [Children] = scope:Block({
            Name = "ReadinessContent",
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 16),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 24),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 24),
                    PaddingRight = UDim.new(0, 24)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 2),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Preparation Objectives",
                            TextSize = 18,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextGradient = gradient,
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = routeTitle,
                            TextSize = 32,
                            TextGradient = Colors.Gradients.Yen,
                            TextWrapped = true,
                            RichText = false,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = 10
                        })
                    }
                }),
                Objectives = scope:New "ScrollingFrame" {
                    Name = "Objectives",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(),
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 6,
                    ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = 20,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 4),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 4),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        scope:New "UIListLayout" {
                            SortOrder = Enum.SortOrder.LayoutOrder,
                            Padding = UDim.new(0, 12)
                        },
                        scope:ForPairs(
                            objectives,
                            function(use, scope: typeof(scope), index: number, objective: Objective)
                                local progress, goal = Readiness.DisplayProgress(objective)
                                return index,
                                    scope:ObjectiveLabel({
                                        Objective = objective.Id,
                                        QuestStates = objectiveStates,
                                        Description = objective.Description,
                                        Progress = progress,
                                        Goal = goal,
                                        Gradient = gradient,
                                        TextSize = 18,
                                        TextTransparency = 0.1,
                                        Interactable = false
                                    })
                            end
                        ),
                        Empty = scope:Computed(function(use, scope: typeof(scope))
                            if use(summary).Total > 0 then
                                return
                            end
                            return scope:Block({
                                Name = "EmptyObjectives",
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 6),
                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "No Preparation Objectives",
                                        TextSize = 24,
                                        TextWrapped = true,
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Readiness is unavailable until objectives are supplied.",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                                        TextTransparency = 0.25,
                                        TextWrapped = true,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        end)
                    }
                },
                Footer = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 10),
                    LayoutOrder = 30,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use)
                                local status = use(summary)
                                if use(props.Busy) then
                                    return "Continue request pending"
                                end
                                if status.Total == 0 then
                                    return "Continue Unavailable"
                                end
                                if status.Ready then
                                    return `Ready to Continue • {status.Total}/{status.Total} Complete`
                                end
                                return `{status.Completed}/{status.Total} Complete • Finish All Objectives to Continue`
                            end),
                            TextSize = 16,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextColor3 = scope:Computed(function(use)
                                return if use(summary).Ready then Colors.Green else Colors.White
                            end),
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:PrimaryButton({
                            Name = "Continue",
                            Size = UDim2.new(1, 0, 0, 52),
                            Position = UDim2.new(),
                            AnchorPoint = Vector2.zero,
                            Text = "Continue",
                            TextSize = 22,
                            Gradient = Colors.Gradients.Green,
                            Disabled = continueDisabled,
                            LayoutOrder = 10,
                            [OnEvent("Activated")] = function()
                                Readiness.RequestContinue(
                                    peek(props.Data),
                                    peek(props.Busy),
                                    peek(props.Visible),
                                    props.OnContinue
                                )
                            end
                        })
                    }
                })
            }
        })
    })
end
