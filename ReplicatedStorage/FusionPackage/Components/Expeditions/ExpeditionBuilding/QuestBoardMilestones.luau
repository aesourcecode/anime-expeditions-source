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

local DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local QuestBoardProcessor = require(Package.Components.Processors.Expeditions.QuestBoard)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing)
}

type Properties = DarkGrayScrollingFrame.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    QuestBoardStates: QuestBoardProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 212),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local questBoardStates: QuestBoardProcessor.State = props.QuestBoardStates
    local currentMilestone = questBoardStates.CurrentMilestone

    local progress = scope:Computed(function(use)
        local totalExp = use(questBoardStates.TotalExp) or 0
        local totalMaxExp = use(questBoardStates.TotalMaxExp) or 1
        return totalExp / totalMaxExp / 1.1
    end)
    local hasClaimableRewards = scope:Computed(function(use)
        local claimedMilestones = use(questBoardStates.ClaimedMilestones) or {}
        local currentMilestone = use(currentMilestone) or 0
        local unlockedMilestoneCount = math.min(currentMilestone, questBoardStates.MilestoneCount)

        for milestoneIndex = 1, unlockedMilestoneCount do
            local dataKey = `Milestone{milestoneIndex}`
            if not claimedMilestones[dataKey] then
                return true
            end
        end
        return false
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onClaimMilestoneReward(milestone: number)
        Actions.ExpeditionBuilding_ClaimMilestoneReward(milestone)
    end
    local function onClaimAllMilestoneRewards()
        Actions.ExpeditionBuilding_ClaimAllMilestoneRewards()
    end

    props.Gradient = nil
    return scope:Block(Utils.merge(
        props,
        {
            [Children] = {
                props[Children],

                Header = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, -2),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Computed(function(use)
                                        local totalExp = use(questBoardStates.TotalExp) or 0
                                        local totalMaxExp = use(questBoardStates.TotalMaxExp) or 1
                                        local formattedExp = Utils.formatNumber(totalExp)
                                        local formattedMaxExp = Utils.formatNumber(totalMaxExp)
                                        return `{formattedExp} {Utils.transparency(`/ {formattedMaxExp} EXP`, 0.5)}`
                                    end),
                                    TextSize = 32,
                                    TextGradient = gradient,
                                    TextXAlignment = Enum.TextXAlignment.Left
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Weekly Milestone EXP",
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 56),
                            Text = "Claim All",
                            TextSize = 22,
                            Gradient = Colors.Gradients.Green,
                            Disabled = scope:Not(hasClaimableRewards),
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = onClaimAllMilestoneRewards
                        })
                    },
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = 0.5,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 6)
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0, 1)
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkerGray,
                                CornerRadius = UDim.new(0, 6),

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 1)
                                }
                            })
                        }
                    }
                }),
                scope:DarkGrayScrollingFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    AutomaticCanvasSize = Enum.AutomaticSize.X,
                    Padding = UDim.new(0, 8),
                    CornerRadius = UDim.new(0, 8),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12),
                    LayoutOrder = 10,

                    Content = {
                        scope:StyledBlock({
                            Size = UDim2.new(0, 180 * questBoardStates.MilestoneCount, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),

                            Content = {
                                scope:Bar({
                                    Size = UDim2.new(1, 0, 0, 10),
                                    Gradient = gradient,
                                    Progress = progress,
                                    Divisions = questBoardStates.MilestoneCount,
                                    BackgroundColor = Colors.DarkerGray,
                                    LayoutOrder = 10
                                }),
                                scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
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
                                            table.create(questBoardStates.MilestoneCount, true),
                                            function(use, scope: typeof(scope), milestone: number)
                                                local rewards = questBoardStates.MilestoneRewards[milestone]
                                                local isClaimed = scope:KeyOf(
                                                    questBoardStates.ClaimedMilestones,
                                                    `Milestone{milestone}`
                                                )
                                                local isLocked = scope:IsGreaterThan(milestone, currentMilestone)

                                                return milestone,
                                                    scope:DarkGrayBlock({
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = milestone,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 8),
                                                                PaddingRight = UDim.new(0, 8),
                                                                PaddingTop = UDim.new(0, 8),
                                                                PaddingBottom = UDim.new(0, 8)
                                                            },
                                                            scope:ForPairs(rewards, function(
                                                                use,
                                                                scope: typeof(scope),
                                                                index: number,
                                                                rewardEntry
                                                            )
                                                                local slot = scope:Value()
                                                                local effectTime = scope:Value()
                                                                local claimSpring =
                                                                    scope:Spring(scope:Value(1), 12, 0.5)

                                                                scope:Observer(isClaimed):onChange(function()
                                                                    if peek(isClaimed) then
                                                                        claimSpring:addVelocity(10)
                                                                        effectTime:set(os.clock())
                                                                    end
                                                                end)

                                                                return index,
                                                                    scope:New "Frame" {
                                                                        Size = UDim2.fromOffset(60, 60),
                                                                        BackgroundTransparency = 1,

                                                                        [Children] = {
                                                                            scope:New "UIAspectRatioConstraint" {},
                                                                            slot:set(
                                                                                scope:RewardSlot({
                                                                                    Size = UDim2.fromScale(1, 1),
                                                                                    Position = UDim2.fromScale(
                                                                                        0.5,
                                                                                        0.5
                                                                                    ),
                                                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                                                    RewardEntry = rewardEntry,
                                                                                    DisplayType = "Textless",
                                                                                    Claimed = isClaimed,
                                                                                    Disabled = isLocked,
                                                                                    LayoutOrder = index,

                                                                                    [OnEvent("Activated")] = function()
                                                                                        if
                                                                                            peek(isClaimed)
                                                                                            or peek(isLocked)
                                                                                        then
                                                                                            return
                                                                                        end
                                                                                        onClaimMilestoneReward(
                                                                                            milestone
                                                                                        )
                                                                                    end,

                                                                                    [Children] = {
                                                                                        scope:New "UIScale" {
                                                                                            Scale = claimSpring
                                                                                        },
                                                                                        scope:SparkleRing({
                                                                                            Size = UDim2.fromScale(
                                                                                                1.75,
                                                                                                1.75
                                                                                            ),
                                                                                            Position = UDim2.fromScale(
                                                                                                0.5,
                                                                                                0.5
                                                                                            ),
                                                                                            AnchorPoint = Vector2.new(
                                                                                                0.5,
                                                                                                0.5
                                                                                            ),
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
                                                        },
                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Custom,
                                                            GrowRatio = 2
                                                        }
                                                    })
                                            end
                                        )
                                    },
                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        })
                    },
                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            }
        } :: Properties
    ))
end
