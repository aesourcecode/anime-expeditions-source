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
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ChainDecal = require(Package.Components.Decals.Chain),
    PaperDecal = require(Package.Components.Decals.Paper),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag),
    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonHighlight2Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight2Text),
    DragonTextBanner = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTextBanner),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    DragonShine = require(Package.Components.Effects.DragonShine),
    DragonPrimaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryButton),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton),
    DragonWishQuest = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonWishQuest),
    WishUnitPrompt = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.WishUnitPrompt)
}

type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local osTime = scope:ServerTime()
    local selectedChapter = scope:Value(1)
    local totalWishOrbs = scope:TKeyOf(eventStates.Info, { "MaxChapter" }, 1)

    local questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
    local categoryStates = scope:QuestCategoryProcessor({
        Category = questCategory,
        Unsorted = true
    })
    local chapters = scope:Computed(function(use)
        local quests = use(categoryStates.CategoryQuests) or {}
        local output = {}

        for _, questInfo in quests do
            local chapter = questInfo.Chapter
            if not chapter or table.find(output, chapter) then
                continue
            end
            table.insert(output, chapter)
        end
        table.sort(output)
        return output
    end)

    -- Quest entries split by chapter
    local sortedChapterQuests = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(categoryStates.QuestArray) or {}
        local output = {}

        for _, arrayData in categoryQuests do
            local questInfo = arrayData.Info or {}
            if not questInfo.Chapter then
                continue
            end

            local chapterQuests = output[questInfo.Chapter]
            if not chapterQuests then
                chapterQuests = {}
                output[questInfo.Chapter] = chapterQuests
            end
            table.insert(chapterQuests, arrayData)
        end
        return output
    end)

    -- Filtered to only show selected chapter's quests
    local filteredQuestArray = scope:Computed(function(use, scope: typeof(scope))
        local categoryQuests = use(categoryStates.QuestArray) or {}
        local selectedChapter = use(selectedChapter)
        local output = {}

        for _, arrayData in categoryQuests do
            local questInfo = arrayData.Info or {}

            if questInfo.Chapter == selectedChapter then
                table.insert(output, arrayData)
            end
        end
        return output
    end)

    local wishOrbsLeft = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info)
        if eventInfo.GetWishOrbsLeft then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:GetWishOrbsLeft(playerData)
        end
        return 0
    end)
    local isWishAvailable = scope:IsLessThan(wishOrbsLeft, 1)
    local wishClaimTime = scope:KeyOf(eventStates.PlayerData, "ClaimedWish")
    local isWishClaimed = scope:IsValid(wishClaimTime, "number")

    -- Styling
    local intro = scope:Intro(6)
    local transitionIntro = scope:Intro(6)
    local osClock = scope:OsClock(1 / 45)
    local _deviceScale = scope:DeviceScale()
    local _primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

    local uiAssets = scope:ComputedAsync(nil, function(use)
        local assets = Actions.GetUIAsset("ShenronEvent")
        if assets then
            local clone = assets:Clone()
            table.insert(scope, clone)
            return clone
        end
    end)

    scope:Observer(selectedChapter):onChange(function()
        transitionIntro:setPosition(0)
    end)

    -- Functions
    local function selectChapter(index: number)
        selectedChapter:set(index)
    end
    local function claimWish()
        scope:WishUnitPrompt({
            OnConfirm = function(unitId: string)
                Actions.FireEventReplica(peek(eventStates.EventId), "Wish", unitId)
            end
        })
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 12),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 12), true),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = UDim.new(0, 48)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 48),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:DragonOutlinedLabel({
                                Text = eventStates.TimerText,
                                Icon = Images.Icons_26px.Clock
                            }),
                            Title = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,
                                ZIndex = -10,

                                Content = {
                                    scope:DragonHighlight1Text({
                                        Text = eventStates.DisplayName,
                                        TextSize = 88,
                                        ZIndex = 10
                                    })
                                },
                                Styling = scope:DragonShine({
                                    Size = UDim2.fromOffset(360, 360),
                                    Position = UDim2.fromScale(0.35, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageTransparency = 0.25
                                })
                            }),
                            scope:DragonTextBanner({
                                Position = UDim2.fromScale(0, 0.5),
                                AnchorPoint = Vector2.new(0, 0.5),
                                LayoutOrder = 30,

                                TextLabels = {
                                    {
                                        Text = "Collect all 7 Orbs to obtain an",
                                        Component = "DragonPrimaryText"
                                    },
                                    {
                                        Text = "Unbound Trait",
                                        Component = "DragonHighlight1Text"
                                    },
                                    {
                                        Text = "for any",
                                        Component = "DragonPrimaryText"
                                    },
                                    {
                                        Text = "Dragon",
                                        Component = "DragonHighlight2Text"
                                    },
                                    {
                                        Text = "unit, and the exclusive",
                                        Component = "DragonPrimaryText"
                                    },
                                    {
                                        Text = "Fierce Dragon",
                                        Component = "DragonHighlight1Text"
                                    },
                                    {
                                        Text = "flying mount!",
                                        Component = "DragonPrimaryText"
                                    }
                                }
                            })
                        }
                    }),
                    Right = scope:Frame({
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 64)
                            },
                            Orbs = scope:Block({
                                Position = UDim2.fromScale(1, 0),
                                AnchorPoint = Vector2.new(1, 0),
                                Rotation = scope:Computed(function(use)
                                    local osClock = use(osClock)
                                    return osClock % 360 * 8
                                end),
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                [Children] = scope:ForPairs({ { 1, 2 }, { 6, 7, 3 }, { 5, 4 } }, function(
                                    use,
                                    scope: typeof(scope),
                                    rowIndex: number,
                                    indexes
                                )
                                    return rowIndex,
                                        scope:Block({
                                            FillDirection = Enum.FillDirection.Horizontal,

                                            [Children] = {
                                                scope:ForPairs(indexes, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    columnIndex: number,
                                                    orbIndex: number
                                                )
                                                    local model = scope:ChildOf(uiAssets, `WishOrb{orbIndex}`)

                                                    local chapterQuests = scope:KeyOf(sortedChapterQuests, orbIndex)

                                                    local isChapterAvailable = scope:Computed(function(use)
                                                        local eventInfo = use(eventStates.Info) or {}
                                                        if eventInfo.IsChapterUnlocked then
                                                            local osTime = use(osTime)
                                                            return eventInfo:IsChapterUnlocked(
                                                                orbIndex,
                                                                osTime,
                                                                Dependencies.Information.Update
                                                            )
                                                        end
                                                        return false
                                                    end)
                                                    local isChapterComplete = scope:Computed(function(use)
                                                        local isChapterAvailable = use(isChapterAvailable)
                                                        if not isChapterAvailable then
                                                            return false
                                                        end

                                                        local chapterQuests = use(chapterQuests) or {}
                                                        for _, questEntry in chapterQuests do
                                                            if not questEntry.Claimed then
                                                                return false
                                                            end
                                                        end
                                                        return true
                                                    end)

                                                    return columnIndex,
                                                        scope:ViewportModel({
                                                            Size = UDim2.fromOffset(128, 128),
                                                            Model = model,
                                                            CameraOffset = CFrame.fromOrientation(
                                                                0,
                                                                3 * math.pi / 2,
                                                                0
                                                            ),
                                                            OutlineColor = Colors.Black,
                                                            OutlineTransparency = scope:Switch(isChapterComplete)({
                                                                Default = 0,
                                                                [true] = 1
                                                            }),
                                                            FillColor = Colors.Black,
                                                            FillTransparency = scope:Switch(isChapterComplete)({
                                                                Default = 0.25,
                                                                [true] = 1
                                                            }),
                                                            Distance = 12,
                                                            DisableEffects = scope:Not(isChapterComplete)
                                                        })
                                                end)
                                            }
                                        })
                                end)
                            })
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Chapters = scope:StyledScrollingFrame({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        ScrollBarThickness = 4,
                        StyledBlockConstructor = Components.ThemedBlock,
                        Theme = "Ink",

                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),

                        Content = {
                            scope:ForPairs(
                                scope:Output(table.create, totalWishOrbs, true),
                                function(use, scope: typeof(scope), index: number)
                                    -- States
                                    local isSelected = scope:IsEqual(selectedChapter, index)
                                    local unlockTime = scope:Computed(function(use)
                                        local eventInfo = use(eventStates.Info)
                                        if eventInfo.GetChapterUnlockTime then
                                            local osTime = peek(osTime)
                                            return eventInfo:GetChapterUnlockTime(
                                                index,
                                                osTime,
                                                Dependencies.Information.Update
                                            )
                                        end
                                        return 0
                                    end)
                                    local isLocked = scope:Computed(function(use)
                                        local unlockTime = use(unlockTime)
                                        local osTime = use(osTime)
                                        return osTime < unlockTime
                                    end)

                                    -- Notification
                                    local chapterQuests = scope:KeyOf(sortedChapterQuests, index)
                                    local hasClaimableQuests = scope:Computed(function(use, scope: typeof(scope))
                                        local chapterQuests = use(chapterQuests) or {}

                                        for _, questValues in chapterQuests do
                                            local isClaimable = questValues.Claimable
                                            if isClaimable then
                                                return true
                                            end
                                        end
                                        return false
                                    end)

                                    return index,
                                        scope:DragonPrimaryButton({
                                            Text = `#{index}`,
                                            Tag = scope:Computed(function(use)
                                                if use(isLocked) then
                                                    local unlockTime = use(unlockTime)
                                                    local osTime = use(osTime)
                                                    local timeLeft = unlockTime - osTime
                                                    return Utils.formatTimeHMS(timeLeft)
                                                end
                                                if use(isSelected) then
                                                    return "ORB"
                                                end
                                            end),
                                            ImageColor3 = scope:Switch(isLocked)({
                                                Default = Colors.DragonBlue,
                                                [true] = Colors.Gray:Lerp(Colors.LightGray, 0.5)
                                            }),
                                            Selected = isSelected,
                                            Disabled = isLocked,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                selectChapter(index)
                                            end,

                                            [Children] = {
                                                Notification = scope:Computed(function(use, scope: typeof(scope))
                                                    if
                                                        use(isLocked)
                                                        or use(isSelected)
                                                        or not use(hasClaimableQuests)
                                                    then
                                                        return
                                                    end
                                                    return scope:DragonTag({})
                                                end)
                                            }
                                        })
                                end
                            )
                        }
                    }),
                    Missions = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Theme = "Ink",
                        LayoutOrder = 10,

                        Content = {
                            scope:StyledVirtualScroller({
                                Size = UDim2.fromScale(1, 1),
                                ScrollBarThickness = 4,
                                ScrollingDirection = Enum.ScrollingDirection.X,
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 24),

                                ItemCount = scope:Length(filteredQuestArray),
                                ItemHeight = 280,
                                ItemPadding = 24,
                                RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    local questName = scope:KeyOf(filteredQuestArray, index, "Quest")
                                    local questStates = scope:QuestDataProcessor({
                                        Quest = questName,
                                        Category = questCategory
                                    })

                                    return scope:DragonWishQuest({
                                        Size = UDim2.new(0, 280, 1, 0),
                                        QuestStates = questStates,
                                        Index = index
                                    })
                                end
                            })
                        },
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(math.huge, 400)
                            }
                        }
                    })
                }
            }),
            Footer = scope:EventActions({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                EventStates = eventStates,
                Padding = UDim.new(0, -16),
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                ButtonComponent = Components.DragonPrimaryButton,
                NotificationIconComponent = Components.DragonTag,
                LayoutOrder = 100,
                ZIndex = 100,

                Content = {
                    ClaimWish = scope:DragonPrimaryButton({
                        Size = UDim2.fromOffset(280, 64),
                        Text = `Redeem Wish`,
                        TextSize = 24,
                        Tag = scope:Computed(function(use)
                            local isWishClaimed = use(isWishClaimed)
                            if isWishClaimed then
                                return
                            end

                            local wishOrbsLeft = use(wishOrbsLeft)
                            if wishOrbsLeft > 0 then
                                local totalWishOrbs = use(totalWishOrbs)
                                local totalCollected = totalWishOrbs - wishOrbsLeft
                                return `{totalCollected}/{totalWishOrbs} Orbs`
                            end

                            local isWishAvailable = use(isWishAvailable)
                            if isWishAvailable then
                                return "Wish!"
                            end
                        end),
                        Gradient = Colors.Gradients.Green,
                        Disabled = scope:Or(isWishClaimed, scope:Not(isWishAvailable)),
                        LayoutOrder = -100,

                        [OnEvent("Activated")] = claimWish
                    })
                }
            })
        },
        Overlay = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = intro,
                ZIndex = 10
            },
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
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
