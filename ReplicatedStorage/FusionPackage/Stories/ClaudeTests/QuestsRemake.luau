-- Blind recreation test (Claude, 2026-10-28). Built from the data side only, without
-- reading Menu.Quests' layout.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
const Types = require("../../Types")
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

const BASE_CATEGORIES = { "Daily", "Weekly", "Unit", "Expedition_Weekly" }
const CATEGORY_ICONS = {
    Daily = "Clock",
    Weekly = "Trophy",
    Unit = "Person",
    Expedition_Weekly = "Compass"
}

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

type Properties = {
    SelectedQuest: Fusion.UsedAs<string?>,
    SelectedCategory: Fusion.UsedAs<string?>,
    OnClose: (() -> ())?,
    [any]: any
}

type ProgressData = {
    Completed: boolean?,
    ObjectiveProgress: { [string]: number }?,
    Pinned: number?
}
type QuestEntry = Types.QuestArrayEntry & { Data: ProgressData? }

local function getProgress(info: Types.QuestInfo?, data: ProgressData?): (number, number)
    local objectiveName, objectiveInfo = next(info and info.Objectives or {})
    local goal = objectiveInfo and objectiveInfo.Goal or 1
    if data and data.Completed then
        return goal, goal
    end
    local progress = data and data.ObjectiveProgress and objectiveName and data.ObjectiveProgress[objectiveName] or 0
    return math.min(progress, goal), goal
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local categories = scope:Computed(function(use)
        local quests = use(Dependencies.Quests)
        local output = table.clone(BASE_CATEGORIES)
        local extra = {}

        for category, categoryInfo in if quests then quests.Categories else {} do
            if table.find(output, category) or category == "Infinite" then
                continue
            end
            if categoryInfo.HideFromMenu or categoryInfo.RequiredEvent then
                continue
            end
            if not next(quests and quests.Quests[category] or {}) then
                continue
            end
            table.insert(extra, category)
        end
        table.sort(extra)
        table.move(extra, 1, #extra, #output + 1, output)
        return output
    end)
    local selectedCategory = scope:Value(peek(props.SelectedCategory) or BASE_CATEGORIES[1])
    local selectedQuest = scope:Value(peek(props.SelectedQuest))
    local searchText = scope:Value("")

    local categoryStates = scope:QuestCategoryProcessor({
        Category = selectedCategory,
        SearchText = searchText,
        Menu = true
    })
    local questStates = scope:QuestDataProcessor({
        Category = scope:Computed(function(use)
            local selected = use(selectedQuest)
            for _, entry in use(categoryStates.QuestArray) or {} do
                if entry.Quest == selected then
                    return entry.Category
                end
            end
            return use(selectedCategory)
        end),
        Quest = selectedQuest
    })

    scope:Observer(categoryStates.QuestArray):onBind(function()
        local questArray = peek(categoryStates.QuestArray) or {}
        for _, entry in questArray do
            if entry.Quest == peek(selectedQuest) then
                return
            end
        end
        selectedQuest:set(questArray[1] and questArray[1].Quest)
    end)

    local resetText = scope:Computed(function(use): string?
        local categoryInfo = use(categoryStates.CategoryInfo) or {}
        local resetTime = categoryInfo.ResetTime
        if not resetTime then
            return nil
        end
        return `Resets in {Utils.formatTimeHMS(resetTime - os.time() % resetTime)}`
    end)

    -- Styling
    local gradient = Colors.Gradients.Quests
    local intro = scope:Intro(8)

    scope:Observer(selectedQuest):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function questRow(scope: typeof(scope), entry: QuestEntry, layoutOrder: number)
        local progress, goal = getProgress(entry.Info, entry.Data)
        local isSelected = scope:IsEqual(selectedQuest, entry.Quest)
        local isPinned = entry.Data and type(entry.Data.Pinned) == "number"

        return scope:BlackBlock({
            Size = UDim2.new(1, 0, 0, 104),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),
            LayoutOrder = layoutOrder,

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 12)
                },
                Text = scope:Block({
                    Size = UDim2.fromScale(0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 6),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Title = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                Pin = if isPinned
                                    then scope:Icon_26px({
                                        Size = UDim2.fromOffset(22, 22),
                                        Icon = Images.Icons_26px.Pin,
                                        ImageGradient = gradient
                                    })
                                    else nil,
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = entry.Info.DisplayName or entry.Quest,
                                    TextSize = 22,
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Description = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function()
                                local _, objectiveInfo = next(entry.Info.Objectives or {})
                                return Actions.FormatQuestDescription(
                                    entry.Info.Description or (objectiveInfo and objectiveInfo.Description) or "",
                                    objectiveInfo or {},
                                    nil
                                )
                            end),
                            TextSize = 18,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                            LayoutOrder = 10
                        }),
                        Progress = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 10),
                            LayoutOrder = 20,

                            [Children] = {
                                scope:Bar({
                                    Size = UDim2.new(0, 0, 0, 10),
                                    Progress = progress / math.max(goal, 1),
                                    Color = if entry.Completed then Colors.Gradients.Green else gradient,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = `{Utils.formatNumber(progress)}/{Utils.formatNumber(goal)}`,
                                    TextSize = 18,
                                    LayoutOrder = 10
                                })
                            }
                        })
                    }
                }),
                Rewards = scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = scope:ForPairs(
                        table.move(entry.Info.Rewards or {}, 1, 3, 1, {}),
                        function(use, scope: typeof(scope), index: number, reward: any)
                            return index,
                                scope:RewardSlot({
                                    Size = UDim2.fromOffset(76, 76),
                                    RewardEntry = reward,
                                    Claimed = entry.Claimed,
                                    LayoutOrder = index
                                })
                        end
                    )
                }),
                Status = if entry.Claimable
                    then scope:PrimaryButton({
                        Size = UDim2.fromOffset(120, 52),
                        Text = "Claim",
                        TextSize = 22,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = function()
                            Actions.ClaimQuest(entry.Category, entry.Quest)
                        end
                    })
                    elseif entry.Claimed then scope:DarkTag({
                        Text = "Claimed",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Green,
                        VerticalPadding = UDim.new(0, 6),
                        LayoutOrder = 20
                    })
                    else nil
            },
            Overlay = {
                Selection = scope:Computed(function(use, scope: typeof(scope)): Instance?
                    if not use(isSelected) then
                        return nil
                    end

                    return scope:Stroke({
                        Thickness = 2,
                        Inset = -2,
                        Color = Colors.White,
                        Transparency = 0.25,
                        CornerRadius = Constants.CornerRadius.Block + UDim.new(0, 2)
                    })
                end),
                Input = scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = -1,

                    [OnEvent("Activated")] = function()
                        selectedQuest:set(entry.Quest)
                    end
                }
            }
        })
    end

    return scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(160, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Quests",
        HeaderIcon = Images.MenuIcons.Quests,
        Gradient = gradient,
        Parent = props.Parent,

        OnClose = props.OnClose or function()
            Actions.ToggleMenu("Quests")
        end,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:TextBox({
                        Size = UDim2.fromOffset(0, 44),
                        Text = searchText,
                        TextSize = 20,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(200, 44),
                        Text = "Claim All",
                        TextSize = 20,
                        Icon = Images.Icons_26px.Gift,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            Actions.ClaimAllQuests()
                        end
                    })
                }
            })
        },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Categories = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),
                ZIndex = 50,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:ForPairs(categories, function(use, scope: typeof(scope), index: number, category: string)
                        local states = scope:QuestCategoryProcessor({
                            Category = category,
                            Menu = true
                        })
                        local isSelected = scope:IsEqual(selectedCategory, category)

                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 52),
                                Text = states.DisplayName,
                                TextSize = 22,
                                Icon = Images.Icons_26px[CATEGORY_ICONS[category] or "Quests"],
                                Gradient = scope:Switch(isSelected)({
                                    [true] = gradient,
                                    [false] = Colors.Gradients.DarkGrey
                                }),
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    selectedCategory:set(category)
                                end,

                                [Children] = scope:Computed(function(use, scope: typeof(scope)): Instance?
                                    if not use(states.HasClaimableQuests) then
                                        return nil
                                    end

                                    return scope:NotificationIcon({
                                        ZIndex = 100000
                                    })
                                end)
                            })
                    end)
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    List = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Header = scope:DarkGrayBlock({
                                Size = UDim2.new(1, 0, 0, 56),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Output(string.format, "%s Quests", categoryStates.DisplayName),
                                        TextSize = 26,
                                        TextXAlignment = Enum.TextXAlignment.Left,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Reset = scope:Computed(function(use, scope: typeof(scope)): Instance?
                                        if not use(resetText) then
                                            return nil
                                        end

                                        return scope:DarkTag({
                                            Text = resetText,
                                            TextSize = 18,
                                            VerticalPadding = UDim.new(0, 6),
                                            LayoutOrder = 10
                                        })
                                    end),
                                    scope:DarkTag({
                                        Text = scope:Computed(function(use)
                                            return `{use(categoryStates.CompletedCount) or 0}/{use(
                                                categoryStates.QuestCount
                                            ) or 0} Completed`
                                        end),
                                        TextSize = 18,
                                        Gradient = gradient,
                                        VerticalPadding = UDim.new(0, 6),
                                        LayoutOrder = 20
                                    })
                                }
                            }),
                            Quests = scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                StyledBlockConstructor = Components.DarkGrayBlock,

                                Content = {
                                    scope:ForPairs(
                                        categoryStates.QuestArray,
                                        function(use, scope: typeof(scope), index: number, entry: any)
                                            return index, questRow(scope, entry, index)
                                        end
                                    )
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Preview = scope:Block({
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            Window = scope:PreviewWindow({
                                SubHeaderText = scope:Switch(questStates.HasQuest)({
                                    [true] = scope:Output(
                                        string.format,
                                        "%s Quest",
                                        scope:KeyOf(questStates.CategoryInfo, "DisplayName")
                                    )
                                }),
                                HeaderText = questStates.DisplayName,
                                Gradient = gradient,
                                HidePreview = true,

                                Content = {
                                    Description = scope:BlackBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        LayoutOrder = 10,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = questStates.Description,
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                            })
                                        }
                                    }),
                                    Objectives = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 20,

                                        [Children] = scope:ForPairs(questStates.Objectives, function(
                                            use,
                                            scope: typeof(scope),
                                            objectiveName: string,
                                            objectiveInfo: any
                                        )
                                            local progress = scope:Computed(function(use)
                                                if use(questStates.Completed) then
                                                    return objectiveInfo.Goal
                                                end
                                                local objectiveProgress = use(questStates.ObjectiveProgress) or {}
                                                return math.min(
                                                    objectiveProgress[objectiveName] or 0,
                                                    objectiveInfo.Goal
                                                )
                                            end)

                                            return objectiveName,
                                                scope:BlackBlock({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Padding = UDim.new(0, 6),

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 8),
                                                            PaddingBottom = UDim.new(0, 10),
                                                            PaddingLeft = UDim.new(0, 12),
                                                            PaddingRight = UDim.new(0, 12)
                                                        },
                                                        scope:Block({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            FillDirection = Enum.FillDirection.Horizontal,
                                                            Padding = UDim.new(0, 8),

                                                            [Children] = {
                                                                scope:StyledTextLabel({
                                                                    Size = UDim2.fromScale(0, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    Text = Actions.FormatQuestDescription(
                                                                        objectiveInfo.Description or "",
                                                                        objectiveInfo,
                                                                        nil
                                                                    ),
                                                                    TextSize = 18,
                                                                    TextWrapped = true,
                                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                                    FontFace = Font.fromName(
                                                                        "Montserrat",
                                                                        Enum.FontWeight.Bold
                                                                    ),

                                                                    [Children] = scope:New "UIFlexItem" {
                                                                        FlexMode = Enum.UIFlexMode.Fill
                                                                    }
                                                                }),
                                                                scope:StyledTextLabel({
                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                    Text = scope:Output(function(progress)
                                                                        return `{Utils.formatNumber(progress)}/{Utils.formatNumber(
                                                                            objectiveInfo.Goal
                                                                        )}`
                                                                    end, progress),
                                                                    TextSize = 18,
                                                                    LayoutOrder = 10
                                                                })
                                                            }
                                                        }),
                                                        scope:Bar({
                                                            Size = UDim2.new(1, 0, 0, 10),
                                                            Progress = scope:Output(function(progress)
                                                                return progress / math.max(objectiveInfo.Goal, 1)
                                                            end, progress),
                                                            Color = gradient,
                                                            LayoutOrder = 10
                                                        })
                                                    }
                                                })
                                        end)
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Rewards = scope:DarkGrayVirtualScroller({
                                Size = UDim2.fromScale(1, 0),
                                BackgroundTransparency = 0.5,
                                Rewards = questStates.Rewards,
                                Unmerged = true,
                                Claimed = questStates.Claimed,
                                ScrollingDirection = Enum.ScrollingDirection.X,
                                ScrollingFrameConstructor = Components.RewardScroller,
                                ItemHeight = 96,
                                SlotSize = 96,
                                Intro = intro,
                                LayoutOrder = 10
                            }),
                            Actions = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 20,

                                [Children] = {
                                    Claim = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = scope:Switch(questStates.Claimed)({
                                            [true] = "Claimed",
                                            Default = "Claim"
                                        }),
                                        TextSize = 22,
                                        Gradient = Colors.Gradients.Green,
                                        Disabled = scope:Not(questStates.Claimable),

                                        [OnEvent("Activated")] = function()
                                            Actions.ClaimQuest(peek(questStates.Category), peek(selectedQuest))
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Pin = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(56, 56),
                                        Icon = Images.Icons_26px.Pin,
                                        Gradient = scope:Switch(questStates.Pinned)({
                                            [true] = gradient,
                                            Default = Colors.Gradients.Grey
                                        }),
                                        Disabled = questStates.PinDisabled,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            Actions.PinQuest(peek(questStates.Category), peek(selectedQuest))
                                        end
                                    })
                                }
                            })
                        }
                    })
                }
            })
        }
    })
end
