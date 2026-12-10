local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ButtonBase = require(Package.Components.Base.Button),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PinButton = require(Package.Components.Menu.Quests.PinButton),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    PaperDecal = require(Package.Components.Decals.Paper),
    StarIcon = require(Package.Components.Decals.StarIcon),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst),
    QuestInfoProcessor = require(Package.Components.Processors.QuestInfo),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>,
    Index: Fusion.UsedAs<number>?,
    RerollCost: Fusion.UsedAs<number>?,
    [any]: any
}

local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(200, 256),
    AnchorPoint = Vector2.zero,
    CornerRadius = UDim.new()
}
const BACKGROUND_IMAGES = { -- 360x360
    [1] = "rbxassetid://116929805750018",
    [2] = "rbxassetid://139397263477050"
    -- [3] = "rbxassetid://78628084172233",
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local questStates = props.QuestStates
    local osTime = scope:ServerTime()
    local hasRewards = scope:IsFilled(questStates.Rewards)
    local description = scope:Switch(questStates.Claimed)({
        Default = questStates.Description,
        [true] = "Quest Claimed!"
    })
    local questRarity = scope:KeyOf(questStates.Info, "Rarity")
    local starCount = scope:Switch(questRarity)({
        Default = 1,
        Epic = 2,
        Legendary = 3,
        Mythic = 4
    })
    local _claimedAmount = scope:KeyOf(Dependencies.PlayerData, "QuestData", script.Name, "ClaimedAmount")

    -- Styling
    local intro = scope:Intro(8)
    local isXMirrored = math.random() > 0.5
    local isYMirrored = math.random() > 0.5
    local imageVariant = math.random(#BACKGROUND_IMAGES)
    local imageScale = scope:Lerp(0.6, 0.5, intro)
    local rarityGradient = scope:Switch(questRarity)(Colors.Gradients, Colors.Gradients.Rare)
    local brightGradient = scope:Output(Utils.overlay, rarityGradient)

    local effectTime = scope:Value()
    local effectParent = scope:Value()

    -- Functions
    local function promptRerollConfirmation(): boolean
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Reroll Confirmation",
            Icon = Images.Icons_26px.Change,
            Text = "Are you sure you would like to reroll this Mythic-rarity bounty?",
            SubText = "This is the highest rarity you can roll!",
            DelayTime = 0.5,

            AcceptText = "Reroll Bounty",
            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function rerollBounty(): boolean
        local skipMythic = false

        if peek(questRarity) == "Mythic" then
            skipMythic = promptRerollConfirmation()
            if not skipMythic then
                return
            end
        end

        Actions.BountyBoard_RerollQuest(peek(questStates.Quest), skipMythic)
    end
    local function rerollEffect()
        intro:setPosition(1)
        intro:addVelocity(-20)
        effectTime:set(os.clock())
        scope:PlaySound("RerollBounty", 0.1)

        scope:Burst({
            Size = UDim2.fromScale(4, 4),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = brightGradient,
            Count = 4,
            Lifetime = 2,
            Parent = effectParent
        })
    end

    scope:Observer(questStates.Quest):onChange(rerollEffect)

    return scope:Frame(Utils.merge(props, {
        Rotation = 0,
        Interactable = scope:Not(questStates.Locked),

        [Children] = {
            props[Children],

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 4),

                Content = {
                    Filled = scope:Computed(function(use, scope: typeof(scope))
                        if not use(questStates.HasQuest) then
                            return
                        end

                        return {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 40)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Vertical,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    DisplayName = scope:Block({
                                        Size = UDim2.new(1, 48, 0, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Rotation = props.Rotation,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 4),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local questCategory = use(questStates.Category)
                                                    local name = use(questStates.DisplayName)
                                                    local category = Constants.CategoryDisplayNames[questCategory]
                                                    local text = if name then name else `{category} Quest`

                                                    if use(questStates.Claimed) then
                                                        text = Utils.strikethrough(text)
                                                    end
                                                    return text
                                                end),
                                                TextSize = 24,
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Center
                                            }),
                                            Completed = scope:Computed(function(use, scope: typeof(scope))
                                                if use(questStates.Completed) then
                                                    return scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Check,
                                                        LayoutOrder = 10,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = Colors.Gradients.Green,
                                                            Rotation = 90
                                                        }
                                                    })
                                                end
                                            end)
                                        }
                                    }),
                                    scope:StyledScrollingFrame({
                                        Size = UDim2.new(1, 24, 1, 0),
                                        ScrollBarImageColor3 = Colors.Black,
                                        LayoutOrder = 20,

                                        Content = {
                                            Objectives = scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Rotation = props.Rotation,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:ForPairs(questStates.Objectives, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        objectiveName: string,
                                                        objectiveInfo
                                                    )
                                                        return objectiveName,
                                                            scope:ObjectiveLabel({
                                                                Objective = objectiveName,
                                                                QuestStates = questStates,
                                                                Gradient = questStates.Gradient,
                                                                BackgroundTransparency = 1
                                                            })
                                                    end)
                                                }
                                            })
                                        },
                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            }),
                            Rewards = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasRewards) then
                                    return scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Rotation = props.Rotation,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:ForPairs(
                                                scope:StableKeys(questStates.Rewards),
                                                function(use, scope: typeof(scope), index: number)
                                                    local rewardEntry = scope:KeyOf(questStates.Rewards, index)

                                                    return index,
                                                        scope:RewardSlot({
                                                            Size = UDim2.fromOffset(56, 56),
                                                            RewardEntry = rewardEntry,
                                                            DisplayType = "Textless",
                                                            LayoutOrder = index,

                                                            [Children] = scope:New "UIScale" {
                                                                Scale = 36 / 48
                                                            }
                                                        })
                                                end
                                            )
                                        }
                                    })
                                end
                            end)
                        }
                    end)
                },
                Styling = scope:Computed(function(use, scope: typeof(scope))
                    if not use(questStates.HasQuest) then
                        return
                    end

                    return scope:Frame({
                        Size = scope:Lerp(UDim2.new(1, 32, 1, 32), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),

                        [Children] = {
                            Rarity = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0.75),
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                ZIndex = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        table.create(4, true),
                                        function(use, scope: typeof(scope), index: number)
                                            return index,
                                                scope:StarIcon({
                                                    Size = UDim2.fromOffset(24, 24),
                                                    Filled = scope:IsLessThan(index - 1, starCount)
                                                })
                                        end
                                    )
                                }
                            }),
                            Paper = scope:PaperDecal({
                                ImageVariant = imageVariant,
                                ImageScale = imageScale,
                                MirrorXAxis = isXMirrored,
                                MirrorYAxis = isYMirrored,
                                ZIndex = -10
                            }),
                            scope:Stroke({
                                Inset = -4,
                                Thickness = 6,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius,
                                LineJoinMode = Enum.LineJoinMode.Miter,
                                ZIndex = 5,

                                [Children] = scope:New "UIGradient" {
                                    Color = Colors.Gradients.WoodBrown,
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 0),
                                        NumberSequenceKeypoint.new(0.5, 0.75),
                                        NumberSequenceKeypoint.new(1, 0)
                                    }),
                                    Rotation = 90
                                }
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius,
                                LineJoinMode = Enum.LineJoinMode.Miter,
                                ZIndex = 5,

                                [Children] = scope:New "UIGradient" {
                                    Color = Colors.Gradients.WoodBrown,
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 0),
                                        NumberSequenceKeypoint.new(0.5, 0.75),
                                        NumberSequenceKeypoint.new(1, 0)
                                    }),
                                    Rotation = 90
                                }
                            })
                        }
                    })
                end),
                Overlay = {
                    effectParent:set(scope:Frame({
                        Size = UDim2.fromScale(1, 1),
                        ZIndex = 100,

                        [Children] = {
                            scope:SparkleRing({
                                Size = UDim2.fromScale(1.5, 1.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Gradient = brightGradient,
                                StartTime = effectTime,
                                Cleanup = false
                            })
                        }
                    })),

                    Actions = scope:Block({
                        Size = UDim2.new(1, 24, 0, 40),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.new(0.5, 0, 1, -8),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 20,

                        [Children] = {
                            Pin = scope:PrimaryButton({
                                Size = UDim2.fromOffset(40, 40),
                                Icon = Images.Icons_26px.Pin,
                                Gradient = scope:Switch(questStates.Pinned)({
                                    Default = Colors.Gradients.Grey,
                                    [true] = questStates.Gradient
                                }),
                                Disabled = questStates.Claimed,
                                LayoutOrder = 5,

                                [Keys.Tooltip] = scope:Switch(questStates.Pinned)({
                                    Default = "Pin Quest",
                                    [true] = "Unpin Quest"
                                }),

                                [OnEvent("Activated")] = function()
                                    Actions.PinQuest(peek(questStates.Category), peek(questStates.Quest))
                                end
                            }),
                            Guide = scope:Computed(function(use, scope: typeof(scope))
                                if use(questStates.HasGuideAction) and not use(questStates.Claimed) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(40, 40),
                                        Icon = Images.Icons_26px.RightArrow,
                                        Gradient = Colors.Gradients.Yellow,
                                        LayoutOrder = 10,

                                        [Keys.Tooltip] = "Go to Quest",

                                        [OnEvent("Activated")] = function()
                                            local guideAction = peek(questStates.GuideAction)
                                            local guideArguments = peek(questStates.GuideArguments) or {}
                                            return Actions[guideAction](table.unpack(guideArguments))
                                        end
                                    })
                                end
                            end),
                            Claim = scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 40),
                                Icon = scope:Computed(function(use, scope: typeof(scope))
                                    if use(questStates.Claimed) or use(questStates.Claimable) then
                                        return Images.Icons_26px.Check
                                    end
                                    return Images.Icons_26px.Close
                                end),
                                Gradient = Colors.Gradients.Green,
                                Disabled = scope:Or(questStates.Claimed, scope:Not(questStates.Completed)),
                                LayoutOrder = 20,

                                [OnEvent("Activated")] = function()
                                    Actions.ClaimQuest(peek(questStates.Category), peek(questStates.Quest))
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Reroll = scope:Computed(function(use, scope: typeof(scope))
                                if (use(props.RerollCost) or 0) <= 0 then
                                    return
                                end

                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(40, 40),
                                    Icon = Images.Icons_26px.Change,
                                    Gradient = Colors.Gradients.Yellow,
                                    Disabled = questStates.Claimed,
                                    LayoutOrder = 30,

                                    [Keys.Tooltip] = function(scope: Fusion.Scope)
                                        local scope = innerScope(scope, Fusion, State, Components)

                                        return scope:CurrencyDisplay({
                                            Size = UDim2.fromOffset(0, 32),
                                            Currency = "Gold",
                                            Amount = props.RerollCost,
                                            TextSize = 22,
                                            BackgroundTransparency = 0.25
                                        })
                                    end,
                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                    [OnEvent("Activated")] = rerollBounty
                                })
                            end)
                        }
                    }),

                    IntroFade = scope:PaperDecal({
                        Rotation = props.Rotation,
                        ImageVariant = imageVariant,
                        ImageScale = imageScale,
                        ImageColor3 = Colors.Black,
                        ImageTransparency = intro,
                        MirrorXAxis = isXMirrored,
                        MirrorYAxis = isYMirrored,
                        ZIndex = 10
                    }),
                    Claimed = scope:Computed(function(use, scope: typeof(scope))
                        if use(questStates.HasQuest) and not use(questStates.Claimed) then
                            return
                        end

                        return scope:PaperDecal({
                            Rotation = props.Rotation,
                            ImageVariant = imageVariant,
                            ImageScale = imageScale,
                            ImageColor3 = Colors.Black,
                            ImageTransparency = 0.25,
                            MirrorXAxis = isXMirrored,
                            MirrorYAxis = isYMirrored,
                            ZIndex = 10
                        })
                    end),
                    Empty = scope:Computed(function(use, scope: typeof(scope))
                        if use(questStates.HasQuest) then
                            return
                        end

                        return scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            ZIndex = 10,

                            [Children] = {
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Text = "No Quest",
                                    TextSize = 32,
                                    TextColor3 = Colors.LightGray,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local osTime = use(osTime) or os.time()
                                        local day = 24 * 60 * 60
                                        local timeElapsed = osTime % day
                                        local timeLeft = day - timeElapsed
                                        local formattedTime = Utils.formatTimeHMS(timeLeft)
                                        return `New quest in {formattedTime}`
                                    end),
                                    TextSize = 20,
                                    TextColor3 = Colors.Gray,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    LayoutOrder = 10,
                                    ZIndex = 10
                                })
                            }
                        })
                    end)
                }
            })
        }
    }))
end
