local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    StyledVirtualGrid = require(Package.Components.Base.VirtualGrid.StyledBase),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    RewardProcessor = require(Package.Components.Processors.Reward),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    RewardWindow = require(Package.Components.Prompts.ObtainedRewardSlots.RewardWindow)
}

type Properties = Prompt.Properties & {
    Title: Fusion.UsedAs<string>?,
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }>,
    Animated: boolean?,
    Muted: boolean?,
    Unsorted: boolean?,
    OnCleanup: (() -> nil)?
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 0.5,
    HideUI = true,
    StackOrder = 5
}
local Parameters = {
    SlotSize = 120,
    SlotScale = 120 / 100,
    SlotPadding = 12,
    SlotsPerRow = 5,
    MaxRows = 3,
    IntroSize = UDim2.new(1, 160, 1, 48),
    ContentPadding = 18,
    Delay = 0.05
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local deviceScale = scope:DeviceScale()

            -- States
            local isCompleted = scope:Value(false)
            local isClosing = scope:Value(false)

            local rewards = scope:Computed(function(use)
                local rawRewards = use(props.Rewards) or {}
                local isUnsorted = use(props.Unsorted)
                if isUnsorted then
                    return rawRewards
                end
                local mergedRewards = Dependencies.Information:MergeRewardEntries(rawRewards, true)
                return Dependencies.Information:StackSkinRewards(mergedRewards)
            end)
            local rewardCount = scope:Length(rewards)
            local isScrollable = scope:IsGreaterThan(rewardCount, Parameters.SlotsPerRow * Parameters.MaxRows)
            local sortedRewards = scope:AssetSorter({
                Assets = rewards,
                Sorter = "Rewards",
                Disabled = props.Unsorted
            })

            -- Styling
            local intro = scope:Intro(12)
            local outro = scope:Intro(25, nil, nil, isClosing)
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)
            local gradient = Utils.overlay(Colors.Gradients.Yen, Colors.Black, 0.75)

            if props.Animated ~= false then
                table.insert(
                    scope,
                    task.delay(peek(rewardCount) * Parameters.Delay, function()
                        isCompleted:set(true)
                    end)
                )
            else
                isCompleted:set(true)
            end

            scope:Observer(isClosing):onChange(function()
                task.delay(0.1, function()
                    promptScope:doCleanup()

                    if props.OnCleanup then
                        props.OnCleanup()
                    end
                end)
            end)

            return scope:New "TextButton" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [OnEvent("Activated")] = function()
                    if not peek(isCompleted) then
                        isCompleted:set(true)
                    else
                        isClosing:set(true)
                    end
                end,

                [Children] = {
                    props[Children],

                    Vignette = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = Images.VignetteOverlay,
                        ImageColor3 = Colors.White,
                        ImageTransparency = scope:Lerp(1, 0.5, alpha),
                        ZIndex = 10,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = gradient
                            }),
                            Rotation = 45
                        }
                    },
                    scope:Burst({
                        Size = UDim2.fromScale(3, 3),
                        Gradient = gradient,
                        Count = 6,
                        Lifetime = 2,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    }),
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:RewardWindow({
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local contentPadding = Parameters.ContentPadding
                                    local slotPadding = Parameters.SlotPadding
                                    local slotSize = Parameters.SlotSize
                                    local slotsPerRow = Parameters.SlotsPerRow
                                    local maxRows = Parameters.MaxRows
                                    local rewardCount = use(rewardCount)
                                    local isScrollable = use(isScrollable)

                                    local columns = math.min(slotsPerRow, rewardCount)
                                    local rows = math.min(math.ceil(rewardCount / slotsPerRow), maxRows)
                                    local x = slotSize * columns + slotPadding * (columns - 1)
                                    local y = slotSize * rows + slotPadding * (rows - 1)

                                    if isScrollable then
                                        x += 10
                                        y += 8
                                    end
                                    return UDim2.fromOffset(x + contentPadding * 2, y + contentPadding * 2)
                                end),
                                AutomaticSize = scope:Switch(isScrollable)({
                                    [false] = Enum.AutomaticSize.Y,
                                    [true] = Enum.AutomaticSize.None
                                }),
                                VerticalAlignment = Enum.VerticalAlignment.Top,
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Alpha = alpha,

                                Content = {
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(isScrollable) then
                                            local intro = scope:Intro(15, 0.5, nil, scope:Not(isClosing))

                                            return {
                                                scope:StyledVirtualGrid({
                                                    Rewards = rewards,
                                                    SlotSize = Parameters.SlotSize / Parameters.SlotScale,
                                                    ItemHeight = Parameters.SlotSize,
                                                    ItemPadding = Parameters.SlotPadding,
                                                    ScrollBarImageColor3 = Colors.White,
                                                    ScrollBarThickness = 6,
                                                    ScrollBarImageTransparency = scope:Lerp(1, 0, intro),
                                                    HorizontalPadding = UDim.new(0, Parameters.ContentPadding),
                                                    VerticalPadding = UDim.new(0, Parameters.ContentPadding),
                                                    Alpha = intro,
                                                    Throttled = true,
                                                    Unmerged = true,
                                                    HideChance = true,
                                                    ScrollingFrameConstructor = Components.RewardGrid
                                                })
                                            }
                                        end

                                        return {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, Parameters.ContentPadding),
                                                PaddingRight = UDim.new(0, Parameters.ContentPadding),
                                                PaddingTop = UDim.new(0, Parameters.ContentPadding),
                                                PaddingBottom = UDim.new(0, Parameters.ContentPadding)
                                            },
                                            scope:ForPairs(sortedRewards, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                rewardIndex: number
                                            )
                                                -- States
                                                local rewardEntry = scope:KeyOf(rewards, rewardIndex)
                                                local rewardStates = scope:RewardProcessor(rewardEntry)

                                                -- Styling
                                                local slot = scope:Value()
                                                local delayTime = index * Parameters.Delay
                                                local intro = scope:Intro(15, 0.5, delayTime, scope:Not(isClosing))
                                                local isVisible = scope:IsGreaterThan(intro, 0)
                                                local gradient = scope:Output(Utils.overlay, rewardStates.Gradient)

                                                if props.Animated ~= false then
                                                    table.insert(
                                                        scope,
                                                        task.delay(delayTime, function()
                                                            scope:PlaySound("ShowReward", 0.1)
                                                            scope:Burst({
                                                                Size = UDim2.fromScale(4, 4),
                                                                Position = UDim2.fromScale(0.5, 0.5),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                Gradient = gradient,
                                                                Enabled = true,
                                                                Count = 3,
                                                                ZIndex = 10,
                                                                Parent = slot
                                                            })
                                                        end)
                                                    )
                                                else
                                                    intro:setPosition(1)
                                                end

                                                return index,
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        if use(isVisible) then
                                                            return slot:set(
                                                                scope:New "Frame" {
                                                                    Size = UDim2.fromOffset(
                                                                        Parameters.SlotSize,
                                                                        Parameters.SlotSize
                                                                    ),
                                                                    BackgroundTransparency = 1,
                                                                    LayoutOrder = index,

                                                                    [Children] = {
                                                                        scope:RewardSlot({
                                                                            Size = UDim2.fromOffset(
                                                                                Parameters.SlotSize
                                                                                    / Parameters.SlotScale,
                                                                                Parameters.SlotSize
                                                                                    / Parameters.SlotScale
                                                                            ),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                                            RewardStates = rewardStates,
                                                                            HideChance = true,

                                                                            [Children] = {
                                                                                scope:New "UIScale" {
                                                                                    Scale = scope:Lerp(
                                                                                        0,
                                                                                        Parameters.SlotScale,
                                                                                        intro
                                                                                    )
                                                                                }
                                                                            }
                                                                        }),
                                                                        scope:SparkleRing({
                                                                            Size = UDim2.fromScale(1.5, 1.5),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                                            Gradient = gradient,
                                                                            GradientRotation = 45,
                                                                            ZIndex = 100
                                                                        })
                                                                    }
                                                                }
                                                            )
                                                        end
                                                    end)
                                            end)
                                        }
                                    end)
                                },
                                Styling = {
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Position = scope:Lerp(
                                            UDim2.new(0.5, 0, 0, -120),
                                            UDim2.new(0.5, 0, 0, -80),
                                            alpha
                                        ),
                                        AnchorPoint = Vector2.new(0.5, 0),
                                        Text = scope:Fallback(props.Title, "Obtained Rewards"),
                                        TextSize = 48,
                                        TextTransparency = scope:Lerp(1, 0, alpha),
                                        StrokeTransparency = scope:Lerp(1, 0, alpha),
                                        TextGradient = gradient,
                                        GradientRotation = 90,
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Position = scope:Lerp(
                                            UDim2.new(0.5, 0, 1, 96),
                                            UDim2.new(0.5, 0, 1, 64),
                                            alpha
                                        ),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Text = "(Click anywhere to close)",
                                        TextSize = 24,
                                        TextTransparency = scope:Lerp(1, 0.25, alpha),
                                        StrokeTransparency = scope:Lerp(1, 0, alpha),
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    }
                }
            }
        end
    }))
end
