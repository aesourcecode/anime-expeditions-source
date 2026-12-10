local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local components = {
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    StarMissionProgress = require(script.Parent.StarMissionProgress)
}

type Properties = {
    QuestStates: QuestDataProcessor.State?,
    Quest: Fusion.UsedAs<string>,
    Category: Fusion.UsedAs<string>,
    OnUnpin: () -> (),
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    GameState: Fusion.UsedAs<{}>?,
    GamePlayerState: Fusion.UsedAs<{}>?,
    -- Clickable even when the category is hidden from the Quests menu (the caller handles
    -- the click).
    ForceInteractable: Fusion.UsedAs<boolean>?,

    [any]: any
}

local _CORNER_RADIUS = UDim.new(0, 8)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, components)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, 1)

    local questStates = props.QuestStates or scope:QuestDataProcessor(props)
    local hasDisplayName = scope:IsValid(questStates.DisplayName, "string")
    local canViewQuest = scope:Or(
        props.ForceInteractable,
        scope:And(scope:IsNotEqual(questStates.Category, "Stage"), scope:Not(questStates.HideFromMenu))
    )

    -- Styling
    local horizontalAlignment = props.HorizontalAlignment or Enum.HorizontalAlignment.Left
    local isRightAligned = scope:IsEqual(horizontalAlignment, Enum.HorizontalAlignment.Right)
    local textXAlignment = scope:Switch(horizontalAlignment)({
        Default = Enum.TextXAlignment.Left,
        [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
    })
    local leadingOrder = scope:Switch(isRightAligned)({
        [false] = 0,
        [true] = 20
    })

    return button:set(scope:ButtonBase({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        DisableScaling = true,
        Interactable = canViewQuest,
        LayoutOrder = props.LayoutOrder,

        [Keys.Tooltip] = scope:Computed(function(use)
            return if use(canViewQuest) then "View Quest" else nil
        end),
        [OnEvent("Activated")] = function(...)
            if not peek(canViewQuest) then
                return
            end
            local onActivated = props[OnEvent("Activated")]
            if onActivated then
                onActivated(...)
            end
        end,

        Content = {
            scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 4),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4),
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 10)
                    },
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = horizontalAlignment,
                        Padding = UDim.new(0, 4),

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if not use(questStates.PinDisabled) then
                                    return scope:IconButton({
                                        Icon = Images.Icons_26px.Pin,
                                        Gradient = scope:Computed(function(use, scope: typeof(scope))
                                            if use(buttonStates.Hovering) then
                                                return Colors.Gradients.SolidWhite
                                            end
                                            return use(questStates.Gradient)
                                        end),
                                        GradientRotation = 90,
                                        LayoutOrder = leadingOrder,

                                        [Keys.Tooltip] = "Unpin",
                                        [OnEvent("Activated")] = props.OnUnpin
                                    })
                                end
                            end),
                            scope:Block({
                                Size = UDim2.fromOffset(0, 17),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = horizontalAlignment,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Category = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasDisplayName) then
                                            return scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local category = use(questStates.CategoryStates.DisplayName)
                                                    return `{category}`
                                                end),
                                                TextSize = 17,
                                                TextTransparency = 0.1,
                                                TextGradient = questStates.Gradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                TextXAlignment = textXAlignment,
                                                TextTruncate = Enum.TextTruncate.SplitWord,
                                                LayoutOrder = leadingOrder
                                            })
                                        end
                                    end),
                                    Name = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Fallback(
                                            questStates.DisplayName,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                local questCategory = use(questStates.Category)
                                                if questCategory then
                                                    return `{questCategory} Quest`
                                                end
                                                return "Pinned Quest"
                                            end)
                                        ),
                                        TextSize = 17,
                                        TextTransparency = 0.1,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextTruncate = Enum.TextTruncate.SplitWord,
                                        TextXAlignment = textXAlignment,
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 12),
                        SortOrder = Enum.SortOrder.Name,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 18),
                                PaddingRight = UDim.new(0, 18)
                            },
                            scope:ForPairs(
                                questStates.Objectives,
                                function(use, scope: typeof(scope), objectiveName: string, objectiveInfo)
                                    local progressContent
                                    if use(questStates.Category) == "Star" then
                                        progressContent = scope:StarMissionProgress({
                                            QuestStates = questStates,
                                            Objective = objectiveName,
                                            Gradient = questStates.Gradient,
                                            GameState = props.GameState,
                                            GamePlayerState = props.GamePlayerState
                                        })
                                    end

                                    return objectiveName,
                                        scope:ObjectiveLabel({
                                            Objective = objectiveName,
                                            QuestStates = questStates,
                                            ProgressContent = progressContent,
                                            Gradient = questStates.Gradient,
                                            TextSize = 16,
                                            TextXAlignment = textXAlignment,
                                            TextTransparency = 0.25,
                                            BackgroundTransparency = 1,
                                            Padding = UDim.new(),
                                            Interactable = false
                                        })
                                end
                            )
                        }
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(1, -8, 1, -8), UDim2.fromScale(1, 1), buttonStates.HoverSpring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(1, 0.5, buttonStates.HoverSpring),

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 6)
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Color = Colors.Black,
                                Transparency = scope:Lerp(1, 0.25, buttonStates.HoverSpring),
                                CornerRadius = UDim.new(0, 6)
                            })
                        }
                    }
                }
            })
        }
    }))
end
