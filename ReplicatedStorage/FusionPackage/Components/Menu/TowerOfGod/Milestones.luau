local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing)
}

type Properties = StyledScrollingFrame.Properties & {
    TournamentStates: TournamentProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 190),
    BackgroundTransparency = 1,
    ScrollBarThickness = 8,
    ScrollingDirection = Enum.ScrollingDirection.X,
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    Padding = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8),

    MilestoneWidth = 160,
    MilestonePadding = 12
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local tournamentStates = props.TournamentStates
    local clearedFloor = tournamentStates.HighestScore

    local claimedMilestones = scope:TKeyOf(tournamentStates.SeasonData, { "ClaimedMilestones" }, {})
    local milestoneRewards = scope:TKeyOf(tournamentStates.Data, { "Milestones" }, {})
    local milestoneCount = scope:Length(milestoneRewards)

    local milestoneScores = scope:Computed(function(use)
        local milestones = use(milestoneRewards) or {}
        local scores = {}
        for index, milestone in milestones do
            scores[index] = milestone.Floor
        end
        return scores
    end)
    local currentIndex = scope:Computed(function(use)
        local milestoneScores = use(milestoneScores) or {}
        local clearedFloor = use(clearedFloor) or 0

        for index, floor in milestoneScores do
            if clearedFloor < floor then
                return index - 1
            end
        end
        return #milestoneScores
    end)
    local progress = scope:Computed(function(use)
        local milestoneScores = use(milestoneScores) or {}
        local clearedFloor = use(clearedFloor) or 0
        local currentIndex = use(currentIndex) or 0
        local nextIndex = currentIndex + 1
        local nextFloor = milestoneScores[nextIndex]

        if nextFloor then
            local previousFloor = milestoneScores[currentIndex] or 0
            local milestoneProgress = (clearedFloor - previousFloor) / (nextFloor - previousFloor)
            return (currentIndex + milestoneProgress) / #milestoneScores
        end
        return 1
    end)
    local hasClaimableRewards = scope:Computed(function(use)
        local claimedMilestones = use(claimedMilestones) or {}
        local currentIndex = use(currentIndex) or 0

        if currentIndex > 0 then
            for milestoneIndex = 1, currentIndex do
                if not claimedMilestones[tostring(milestoneIndex)] then
                    return true
                end
            end
        end
        return false
    end)

    -- Styling
    local gradient = props.Gradient
    local color = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    -- Functions
    local function onClaimMilestoneReward(milestone: number)
        Actions.ExpeditionBuilding_ClaimMilestoneReward(milestone)
    end
    local function onClaimAllMilestoneRewards()
        Actions.ExpeditionBuilding_ClaimAllMilestoneRewards()
    end

    props.Gradient = nil
    return scope:StyledScrollingFrame(Utils.merge(
        props,
        {
            ScrollBarImageColor3 = color,
            -- PaddingRight = scope:Computed(function(use) local paddingRight =
            -- use(props.PaddingRight) or UDim.new() return paddingRight + UDim.new(0,
            -- -DefaultProperties.MilestoneWidth/2 - DefaultProperties.MilestonePadding)
            -- end),

            Content = {
                props.Content,

                scope:StyledBlock({
                    Size = scope:Computed(function(use)
                        local milestoneCount = use(milestoneCount) or 0
                        return UDim2.new(0, DefaultProperties.MilestoneWidth * (milestoneCount + 1), 1, 0)
                    end),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, DefaultProperties.MilestonePadding),

                    Content = {
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 32),
                            LayoutOrder = 5,

                            Content = {
                                scope:New "Frame" {
                                    LayoutOrder = -100,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = 1
                                    }
                                },
                                scope:New "Frame" {
                                    LayoutOrder = 100,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = 1
                                    }
                                },
                                scope:ForPairs(
                                    milestoneRewards,
                                    function(use, scope: typeof(scope), index: number, milestone)
                                        local floor = milestone.Floor
                                        local rewards = milestone.Rewards
                                        local isClaimed = scope:KeyOf(claimedMilestones, tostring(floor))
                                        local isLocked = scope:IsGreaterThan(floor, clearedFloor)

                                        return floor,
                                            scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                LayoutOrder = floor,

                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Custom,
                                                        GrowRatio = 2
                                                    },
                                                    scope:DarkGrayBlock({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        Padding = UDim.new(0, 8),

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 8),
                                                                PaddingRight = UDim.new(0, 8),
                                                                PaddingTop = UDim.new(0, 4),
                                                                PaddingBottom = UDim.new(0, 4)
                                                            },
                                                            scope:StyledTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = floor,
                                                                TextSize = 20,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            })
                                                        }
                                                    })
                                                }
                                            })
                                    end
                                )
                            }
                        }),
                        scope:Bar({
                            Size = UDim2.new(1, 0, 0, 10), --UDim2.new(1, -DefaultProperties.MilestoneWidth, 0, 10),
                            Gradient = gradient,
                            Progress = progress,
                            Divisions = scope:Computed(function(use)
                                local milestoneCount = use(milestoneCount) or 1
                                return milestoneCount - 1
                            end),
                            BackgroundColor = Colors.DarkerGray,
                            LayoutOrder = 10
                        }),
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 32),
                            LayoutOrder = 20,

                            Content = {
                                scope:New "Frame" {
                                    LayoutOrder = -100,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = 1
                                    }
                                },
                                scope:New "Frame" {
                                    LayoutOrder = 100,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = 1
                                    }
                                },
                                scope:ForPairs(
                                    milestoneRewards,
                                    function(use, scope: typeof(scope), index: number, milestone)
                                        local floor = milestone.Floor
                                        local rewards = milestone.Rewards
                                        local isClaimed = scope:KeyOf(claimedMilestones, tostring(floor))
                                        local isLocked = scope:IsGreaterThan(floor, clearedFloor)

                                        return floor,
                                            scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = floor,

                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Custom,
                                                        GrowRatio = 2
                                                    },
                                                    scope:ForPairs(rewards, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        rewardEntry
                                                    )
                                                        local slot = scope:Value()
                                                        local effectTime = scope:Value()
                                                        local claimSpring = scope:Spring(scope:Value(1), 12, 0.5)

                                                        scope:Observer(isClaimed):onChange(function()
                                                            if peek(isClaimed) then
                                                                claimSpring:addVelocity(10)
                                                                effectTime:set(os.clock())
                                                            end
                                                        end)

                                                        return index,
                                                            scope:New "Frame" {
                                                                Size = UDim2.fromOffset(64, 64),
                                                                BackgroundTransparency = 1,

                                                                [Children] = {
                                                                    scope:New "UIAspectRatioConstraint" {},
                                                                    slot:set(
                                                                        scope:RewardSlot({
                                                                            Size = UDim2.fromScale(1, 1),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                                            RewardEntry = rewardEntry,
                                                                            DisplayType = "Textless",
                                                                            Claimed = isClaimed,
                                                                            Disabled = isLocked,
                                                                            LayoutOrder = index,

                                                                            [OnEvent("Activated")] = function()
                                                                                if
                                                                                    peek(isClaimed) or peek(isLocked)
                                                                                then
                                                                                    return
                                                                                end
                                                                                onClaimMilestoneReward(floor)
                                                                            end,

                                                                            [Children] = {
                                                                                scope:New "UIScale" {
                                                                                    Scale = claimSpring
                                                                                },
                                                                                scope:SparkleRing({
                                                                                    Size = UDim2.fromScale(1.75, 1.75),
                                                                                    Position = UDim2.fromScale(
                                                                                        0.5,
                                                                                        0.5
                                                                                    ),
                                                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                                                    Gradient = gradient,
                                                                                    StartTime = effectTime,
                                                                                    Cleanup = false,
                                                                                    ZIndex = 20
                                                                                })
                                                                            }
                                                                        })
                                                                    )
                                                                }
                                                            }
                                                    end)
                                                }
                                            })
                                    end
                                )
                            }
                        })
                    }
                })
            }
        } :: Properties
    ))
end
