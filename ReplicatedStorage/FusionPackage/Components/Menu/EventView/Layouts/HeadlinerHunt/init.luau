local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessor = require(Package.Components.Base.SplitTextLabel.Processors.Units),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    Sizeless = require(Package.Components.Base.Sizeless),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ElementIcon = require(Package.Components.Icons.Element),
    ScopeDecal = require(Package.Components.Decals.ScopeDecal),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    UnitButton = require(script.UnitButton)
}

type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

local function isEvolveQuest(questEntry: {}, evolveName: string?): boolean?
    local questName = questEntry.Quest or ""
    local questInfo = questEntry.Info
    if string.sub(questName, 1, 6) ~= "Evolve" then
        return
    end

    if evolveName then
        local objectives = questInfo.Objectives or {}
        local objectiveInfo = objectives.ObtainAsset or {}
        local conditions = objectiveInfo.Conditions or {}
        local conditionInfo = conditions[1] or {}

        return conditionInfo.Value == evolveName
    end
    return true
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local selectedIndex = scope:Value(1)
    local questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
    local questCategoryStates = scope:QuestCategoryProcessor({
        Category = questCategory
    })

    local questUnits = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(questCategoryStates.CategoryQuests) or {}
        local output = {}

        for unitName, questInfo in categoryQuests do
            local unevoUnit = Dependencies.Information.Evolutions:GetUnevolvedUnit(unitName)
            local evolvedUnits = unevoUnit and Dependencies.Information.Evolutions:GetEvolvedUnits(unevoUnit) or {}
            if categoryQuests[unevoUnit] and #evolvedUnits <= 1 then
                continue
            end

            output[unitName] = true
        end
        return output
    end)
    local sortedUnits = scope:AssetSorter({
        Assets = questUnits
    })
    local unitCount = scope:Length(questUnits)
    local selectedUnit = scope:KeyOf(sortedUnits, selectedIndex)

    local unitStates = scope:UnitProcessor({
        Asset = selectedUnit
    })
    local evolvedUnitStates = scope:UnitProcessor({
        Asset = unitStates.EvolvedUnit
    })
    local hasMultipleEvolutions = scope:Computed(function(use)
        local selectedUnit = use(selectedUnit)
        if not selectedUnit then
            return
        end

        local evolvedUnits = Dependencies.Information.Evolutions:GetEvolvedUnits(selectedUnit) or {}
        return #evolvedUnits > 1
    end)

    -- Quests
    local questStates = scope:QuestDataProcessor({
        Quest = unitStates.Asset,
        Category = questCategory
    })
    -- Final-stage units (no evolution) keep showing their own model once claimed
    local showEvolved = scope:Computed(function(use)
        return use(questStates.Claimed) == true
            and use(unitStates.EvolvedUnit) ~= nil
            and not use(hasMultipleEvolutions)
    end)
    local evolveQuestStates = scope:QuestDataProcessor({
        Quest = unitStates.EvolvedUnit,
        Category = questCategory
    })

    -- Styling
    local intro = scope:Intro(6)
    local unitIntro = scope:Intro(8)
    local slowUnitIntro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)
    scope:Observer(selectedUnit):onChange(function()
        unitIntro:setPosition(0)
        slowUnitIntro:setPosition(0)
    end)

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 48),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    scope:Block({
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 48),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:Block({
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                Padding = UDim.new(0, -24),
                                ZIndex = 10,

                                [Children] = {
                                    scope:ShadowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Headliner",
                                        TextSize = 72,
                                        TextGradient = Colors.Gradients.CutWhite,
                                        GradientRotation = 88,
                                        StrokeThickness = 5,
                                        ShadowOffset = Vector2.new(0, 4),
                                        FontFace = Font.fromName(
                                            "Montserrat",
                                            Enum.FontWeight.Heavy,
                                            Enum.FontStyle.Italic
                                        ),

                                        [Children] = scope:Sizeless({
                                            [Children] = {
                                                scope:SparkleDecal({
                                                    Position = UDim2.new(0, 24, 0.5),
                                                    AnchorPoint = Vector2.new(1, 0.5),
                                                    MirrorXAxis = true,
                                                    MirrorYAxis = true,

                                                    [Children] = scope:New "UIGradient" {
                                                        Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                                        Rotation = 90
                                                    }
                                                })
                                            }
                                        })
                                    }),
                                    scope:ShadowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Hunt",
                                        TextSize = 96,
                                        TextGradient = Colors.Gradients.CutWhite,
                                        GradientRotation = 88,
                                        StrokeThickness = 5,
                                        ShadowOffset = Vector2.new(0, 4),
                                        FontFace = Font.fromName(
                                            "Montserrat",
                                            Enum.FontWeight.Heavy,
                                            Enum.FontStyle.Italic
                                        ),

                                        [Children] = scope:Sizeless({
                                            [Children] = {
                                                scope:SparkleDecal({
                                                    Position = UDim2.new(1, -24, 0.5),
                                                    AnchorPoint = Vector2.new(0, 0.5),

                                                    [Children] = scope:New "UIGradient" {
                                                        Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                                        Rotation = 90
                                                    }
                                                })
                                            }
                                        }),
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            scope:ScopeDecal({
                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = eventStates.Gradient,
                                        Rotation = 45
                                    },
                                    scope:ScopeDecal({
                                        [Children] = scope:GradientShine({
                                            Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                            Speed = 0.25,
                                            Interval = 0.5,
                                            Rotation = 45
                                        })
                                    })
                                }
                            })
                        }
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 6),
                        LayoutOrder = 19
                    },
                    Timer = scope:EventTimer({
                        Size = UDim2.fromOffset(480, 0),
                        EventStates = eventStates,
                        LayoutOrder = 20
                    })
                }
            }),
            Content = scope:Block({
                AutomaticSize = Enum.AutomaticSize.X,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 50,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    Units = scope:StyledBlock({
                        Size = UDim2.fromOffset(520, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            -- scope:StyledTextLabel { AutomaticSize =
                            -- Enum.AutomaticSize.XY, Text = "Target Units:", TextSize =
                            -- 22, TextGradient = Colors.Gradients.CutWhite,
                            -- GradientRotation = 88, FontFace =
                            -- Font.fromName("Montserrat", Enum.FontWeight.ExtraBold), },
                            scope:StyledVirtualScroller({
                                Size = UDim2.fromScale(1, 0),
                                ItemCount = unitCount,
                                ItemHeight = 120,
                                ItemPadding = 6,
                                Gradient = eventStates.Gradient,
                                ScrollingDirection = Enum.ScrollingDirection.X,

                                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                    local unitName = scope:KeyOf(sortedUnits, index)
                                    local isSelected = scope:IsEqual(selectedIndex, index)

                                    local unitStates = scope:UnitProcessor({
                                        Asset = unitName
                                    })
                                    local questStates = scope:QuestDataProcessor({
                                        Quest = unitName,
                                        Category = questCategory
                                    })
                                    local evolveQuestStates = scope:QuestDataProcessor({
                                        Quest = unitStates.EvolvedUnit,
                                        Category = questCategory
                                    })

                                    local hasBaseQuest = scope:IsValid(questStates.Info)
                                    local hasEvolveQuest = scope:Computed(function(use)
                                        local questInfo = use(evolveQuestStates.Info)
                                        if not questInfo then
                                            return false
                                        end
                                        if questInfo.HeadlinerHuntQuestType ~= "Evolve" then
                                            return false
                                        end
                                        return true
                                    end)
                                    local isBaseEvolved = unitStates.IsEvolved

                                    local displayedStates = scope:Switch(hasBaseQuest)({
                                        [false] = evolveQuestStates,
                                        [true] = questStates
                                    })
                                    local displayedUnit = scope:KeyOf(
                                        displayedStates,
                                        "Info",
                                        "Objectives",
                                        "ObtainAsset",
                                        "Conditions",
                                        1,
                                        "Value"
                                    )
                                    local isCompleted = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasBaseQuest) and not use(questStates.Claimed) then
                                            return false
                                        end
                                        if use(hasEvolveQuest) and not use(evolveQuestStates.Claimed) then
                                            return false
                                        end
                                        return true
                                    end)
                                    local isClaimable = scope:Or(
                                        scope:And(hasBaseQuest, questStates.Completed, scope:Not(questStates.Claimed)),
                                        scope:And(
                                            hasEvolveQuest,
                                            evolveQuestStates.Completed,
                                            scope:Not(evolveQuestStates.Claimed)
                                        )
                                    )

                                    return scope:UnitButton({
                                        Size = UDim2.new(0, 120, 1, 0),
                                        Unit = displayedUnit,
                                        Label = scope:Computed(function(use, scope: typeof(scope))
                                            if
                                                use(hasBaseQuest)
                                                and not use(isBaseEvolved)
                                                and (not use(hasEvolveQuest) or not use(questStates.Claimed))
                                            then
                                                return "NEW UNIT"
                                            elseif use(hasEvolveQuest) then
                                                return "NEW EVO"
                                            end
                                            return "NEW UNIT"
                                        end),
                                        Claimable = isClaimable,
                                        Completed = isCompleted,
                                        Selected = isSelected,

                                        [OnEvent("Activated")] = function()
                                            selectedIndex:set(peek(index))
                                        end
                                    })
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        },
                        Styling = scope:Output(eventStates.StyledFrame, scope, {
                            Gradient = eventStates.ActiveGradient
                        }),
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(math.huge, 320)
                            }
                        }
                    }),
                    Rewards = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:ForPairs(
                                { questStates, evolveQuestStates },
                                function(use, scope: typeof(scope), index: number, states)
                                    return index,
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if not use(states.HasQuest) then
                                                return
                                            end
                                            if states == evolveQuestStates and use(hasMultipleEvolutions) then
                                                return
                                            end

                                            return scope:StyledBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = index,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Switch(states)({
                                                            Default = "Evolve Rewards:",
                                                            [questStates] = scope:Switch(unitStates.IsEvolved)({
                                                                [false] = "Obtain Rewards:"
                                                            })
                                                        }),
                                                        TextSize = 22,
                                                        TextGradient = Colors.Gradients.CutWhite,
                                                        GradientRotation = 88,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:Block({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        Padding = UDim.new(0, 12),
                                                        LayoutOrder = 10,

                                                        [Children] = {
                                                            scope:StyledVirtualScroller({
                                                                Rewards = states.Rewards,
                                                                ItemHeight = 80,
                                                                ItemPadding = 6,
                                                                Claimed = states.Claimed,
                                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                                ScrollingFrameConstructor = Components.RewardScroller,
                                                                LayoutOrder = 10,

                                                                [Children] = scope:New "UIFlexItem" {
                                                                    FlexMode = Enum.UIFlexMode.Fill
                                                                }
                                                            }),
                                                            scope:PrimaryButton({
                                                                Size = UDim2.fromOffset(64, 0),
                                                                Icon = scope:Switch(states.Claimed)({
                                                                    Default = Images.Icons_26px.Gift,
                                                                    [true] = Images.Icons_26px.Check
                                                                }),
                                                                Gradient = Colors.Gradients.Green,
                                                                Disabled = scope:Or(
                                                                    states.Claimed,
                                                                    scope:Not(states.Completed)
                                                                ),
                                                                LayoutOrder = 10,

                                                                [OnEvent("Activated")] = function()
                                                                    Actions.ClaimQuest(
                                                                        peek(questCategory),
                                                                        peek(states.Quest)
                                                                    )
                                                                end,

                                                                [Children] = scope:New "UIFlexItem" {
                                                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                                }
                                                            })
                                                        }
                                                    })
                                                },
                                                Styling = scope:Output(eventStates.StyledFrame, scope, {
                                                    Gradient = eventStates.ActiveGradient
                                                }),
                                                [Children] = scope:Computed(function(use, scope: typeof(scope))
                                                    if states ~= questStates then
                                                        return scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill,
                                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                        }
                                                    end
                                                end)
                                            })
                                        end)
                                end
                            )
                        }
                    })
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = scope:Lerp(UDim.new(0, 64), UDim.new(), intro)
                            },
                            scope:EventActions({
                                EventStates = eventStates
                                -- HideQuests = true,
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            FeaturedUnit = scope:ViewportModel({
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.3, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = scope:Computed(function(use)
                    if use(showEvolved) then
                        return use(evolvedUnitStates.Model)
                    end
                    return use(unitStates.Model)
                end),
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local intro = use(unitIntro)
                    local yPos = (1 - intro) * -1
                    local introRotation = (1 - intro) * 1
                    return CFrame.new(0, yPos, 0) * CFrame.fromOrientation(0, introRotation, 0)
                end),
                ViewportOffset = scope:Computed(function(use)
                    if use(showEvolved) then
                        return use(evolvedUnitStates.ViewportOffset)
                    end
                    return use(unitStates.ViewportOffset)
                end),
                OutlineColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value"),
                OutlineTransparency = 0.5,
                FillColor = primaryColor,
                FillTransparency = scope:Lerp(0, 1, slowUnitIntro),
                Distance = scope:Lerp(5.5, 4.5, unitIntro)
            }),
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                Direction = -Vector2.yAxis,
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0
                    }),
                    25
                ),
                Count = 24,
                ClipsDescendants = true
            })
        },
        Overlay = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = intro
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
