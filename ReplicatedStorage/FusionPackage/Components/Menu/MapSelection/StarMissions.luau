local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    Block = Block,
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    StageStar = require(Package.Components.Decals.StageStar),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayLabel = require(Package.Components.Labels.GrayLabel),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

type Properties = Block.Properties & {
    MapStates: MapProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local mapStates: MapProcessor.State = props.MapStates

    -- States
    local hasStars = scope:IsGreaterThan(mapStates.StarMissionCount, 0)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasStars) then
            local starTable = scope:Output(table.create, mapStates.StarMissionCount, true)

            -- Styling
            local intro = scope:Intro(12)

            return scope:Block(Utils.merge(props, {
                Size = props.Size or UDim2.fromScale(1, 0),
                AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None,

                [Children] = {
                    props[Children],

                    StarMissions = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Star Missions",
                                TextGradient = Colors.Gradients.BrightYellow,
                                TextSize = 24
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:ForPairs(starTable, function(use, scope: typeof(scope), index: number)
                                        local questKey =
                                            scope:Output(string.format, `%s%i`, mapStates.StarMissionKey, index)
                                        local questStates = scope:QuestDataProcessor({
                                            Quest = questKey,
                                            Category = "Star"
                                        })

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(questStates.HasQuest) then
                                                    return scope:DarkGrayBlock({
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        Padding = UDim.new(0, 16),
                                                        LayoutOrder = index,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 16),
                                                                PaddingRight = UDim.new(0, 16),
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12)
                                                            },
                                                            scope:SplitTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = questStates.Description,
                                                                TextSize = 18,
                                                                TextTransparency = 0.25,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.Bold
                                                                ),
                                                                TextWrapped = true,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                Processors = TextProcessors.Quest,
                                                                LayoutOrder = -10,

                                                                [Children] = scope:New "UIFlexItem" {
                                                                    FlexMode = Enum.UIFlexMode.Fill
                                                                }
                                                            }),
                                                            scope:StageStar({
                                                                Filled = false,

                                                                [Children] = {
                                                                    scope:Computed(function(use, scope: typeof(scope))
                                                                        if use(questStates.Completed) then
                                                                            local delayTime = (index - 1) * 0.2
                                                                            local intro =
                                                                                scope:Intro(12, 0.4, delayTime)
                                                                            local selectedActIndex =
                                                                                use(mapStates.ActIndex)
                                                                            local selectedDifficulty =
                                                                                use(mapStates.Difficulty)

                                                                            return {
                                                                                scope:StageStar({
                                                                                    Position = UDim2.fromScale(
                                                                                        0.5,
                                                                                        0.5
                                                                                    ),
                                                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                                                    ImageTransparency = scope:Lerp(
                                                                                        1,
                                                                                        0,
                                                                                        intro
                                                                                    ),
                                                                                    Filled = true,

                                                                                    [Children] = {
                                                                                        scope:New "UIScale" {
                                                                                            Scale = intro
                                                                                        }
                                                                                    }
                                                                                }),
                                                                                scope:SparkleRing({
                                                                                    Size = UDim2.fromScale(2, 2),
                                                                                    Gradient = Colors.Gradients.Yen,
                                                                                    Delay = delayTime
                                                                                })
                                                                            }
                                                                        end
                                                                    end)
                                                                }
                                                            })
                                                        }
                                                    })
                                                end
                                            end)
                                    end)
                                }
                            })
                        }
                    }),
                    StarRewards = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 0.65,
                        BackgroundColor3 = Colors.Black,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Star Rewards",
                                TextGradient = Colors.Gradients.BrightYellow,
                                TextSize = 24
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),
                                ZIndex = 10,

                                [Children] = {
                                    scope:ForPairs(starTable, function(use, scope: typeof(scope), index: number)
                                        -- States
                                        local questKey =
                                            scope:Output(string.format, `%s%i`, mapStates.StarMissionKey, index)
                                        local questStates = scope:QuestDataProcessor({
                                            Quest = questKey,
                                            Category = "Star"
                                        })

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                -- Styling
                                                local delayTime = (index - 1) * 0.2
                                                local intro = scope:Intro(12, 0.5, delayTime)

                                                if use(questStates.HasQuest) then
                                                    return scope:New "Frame" {
                                                        Size = UDim2.new(0.33333, -8, 1, 0),
                                                        BackgroundTransparency = 1,

                                                        [Children] = {
                                                            scope:New "UIAspectRatioConstraint" {},
                                                            scope:RewardSlot({
                                                                Size = UDim2.fromScale(1, 1),
                                                                Position = UDim2.fromScale(0.5, 0.5),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                RewardEntry = scope:KeyOf(questStates.Rewards, 1),
                                                                Claimed = questStates.Claimed,
                                                                Shining = questStates.Claimable,
                                                                Disabled = scope:Not(questStates.Claimable),

                                                                Inputs = scope:Switch(questStates.Claimable)({
                                                                    [true] = {
                                                                        MouseLeftButton = "Claim Reward"
                                                                    }
                                                                }),

                                                                [OnEvent("Activated")] = scope:Switch(
                                                                    questStates.Claimable
                                                                )({
                                                                    [true] = function()
                                                                        Actions.ClaimQuestCategory(
                                                                            peek(questStates.Category)
                                                                        )
                                                                    end
                                                                }),

                                                                [Children] = scope:New "UIScale" {
                                                                    Scale = intro
                                                                }
                                                            })
                                                        }
                                                    }
                                                end
                                            end)
                                    end)
                                }
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),

                                [Children] = {
                                    scope:ForPairs(starTable, function(use, scope: typeof(scope), index: number)
                                        return index,
                                            scope:GrayLabel({
                                                Size = UDim2.fromOffset(0, 32),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Padding = UDim.new(0, -2),

                                                [Children] = {
                                                    scope:ForPairs(starTable, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        starIndex: number
                                                    )
                                                        return starIndex,
                                                            scope:StageStar({
                                                                Size = UDim2.fromOffset(24, 24),
                                                                Filled = starIndex == index
                                                            })
                                                    end)
                                                }
                                            })
                                    end)
                                }
                            })
                        }
                    })
                }
            }))
        end
    end)
end
