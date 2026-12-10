local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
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
    Value: Fusion.UsedAs<number>,
    Rewards: Fusion.UsedAs<{
        [number]: { Types.RewardEntry }
    }>,
    ClaimedRewards: Fusion.UsedAs<{
        [string]: true
    }>,

    ItemWidth: Fusion.UsedAs<number>?,
    SlotSize: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    OnClaim: (milestone: number) -> (),
    OnClaimAll: () -> ()
}
local DefaultProperties: Properties = {
    Value = 0,
    Rewards = {},
    ClaimedRewards = {},

    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    ScrollBarThickness = 8,
    ScrollingDirection = Enum.ScrollingDirection.X,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    Padding = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8),

    ItemWidth = 280,
    SlotSize = 100,
    Gradient = Colors.Gradients.BrightBlue
}

local function fixConvertedRewards(rewards: { [number | string]: any }): { [number]: any }
    local output = {}

    for key, value in rewards do
        if type(key) == "string" then
            key = tonumber(key)
        end
        if not key then
            warn(`invalid key {key}`)
            continue
        end
        output[key] = value
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local convertedRewards = scope:Output(fixConvertedRewards, props.Rewards)
    local orderedMilestones = scope:OrderedKeys(convertedRewards)
    local milestoneCount = scope:Length(convertedRewards)

    local currentIndex = scope:Computed(function(use)
        local orderedMilestones = use(orderedMilestones) or {}
        local value = use(props.Value) or 0

        for index, requiredValue in orderedMilestones do
            if value < requiredValue then
                return index - 1
            end
        end
        return #orderedMilestones
    end)
    local progress = scope:Computed(function(use)
        local orderedMilestones = use(orderedMilestones) or {}
        local currentIndex = use(currentIndex) or 0
        local value = use(props.Value) or 0
        local nextIndex = currentIndex + 1
        local nextValue = orderedMilestones[nextIndex]

        if nextValue then
            local previousValue = orderedMilestones[currentIndex] or 0
            local milestoneProgress = (value - previousValue) / (nextValue - previousValue)
            return (currentIndex + milestoneProgress)
                / #orderedMilestones
                / ((#orderedMilestones + 1) / #orderedMilestones)
        end
        return 1
    end)
    local hasClaimableRewards = scope:Computed(function(use)
        local claimedRewards = use(props.ClaimedRewards) or {}
        local currentIndex = use(currentIndex) or 0

        if currentIndex > 0 then
            for milestoneIndex = 1, currentIndex do
                if not claimedRewards[tostring(milestoneIndex)] then
                    return true
                end
            end
        end
        return false
    end)

    -- Styling
    local gradient = props.Gradient
    local deviceScale = scope:DeviceScale()
    local color = scope:KeyOf(gradient, "Keypoints", 1, "Value")
    local absoluteSize = scope:Value()
    local offsetWidth = props.ItemWidth

    props.Gradient = nil
    return scope:StyledScrollingFrame(Utils.merge(
        props,
        {
            BackgroundTransparency = 0,

            ScrollBarImageColor3 = color,
            PaddingRight = scope:Computed(function(use)
                local paddingRight = use(props.PaddingRight) or UDim.new()
                local offsetWidth = use(offsetWidth) or 1
                local deviceScale = use(deviceScale)
                return paddingRight + UDim.new(0, -offsetWidth / 2 * deviceScale)
            end),

            [Out("AbsoluteSize")] = absoluteSize,

            Content = {
                props.Content,

                scope:StyledBlock({
                    Size = scope:Computed(function(use)
                        local milestoneCount = use(milestoneCount) or 0
                        local offsetWidth = use(offsetWidth) or 1
                        return UDim2.fromOffset(offsetWidth * (milestoneCount + 0.5), 0)
                    end),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 12),

                    Content = {
                        scope:StyledBlock({
                            Size = scope:Computed(function(use)
                                local offsetWidth = use(offsetWidth)
                                return UDim2.new(1, -offsetWidth / 2, 0, 0)
                            end),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                            LayoutOrder = 5,

                            Content = {
                                scope:ForPairs(
                                    scope:StableKeys(convertedRewards),
                                    function(use, scope: typeof(scope), requiredValue: number)
                                        local rewards = scope:KeyOf(convertedRewards, requiredValue)
                                        local isClaimed = scope:KeyOf(props.ClaimedRewards, tostring(requiredValue))
                                        local isLocked = scope:IsGreaterThan(requiredValue, props.Value)

                                        return requiredValue,
                                            scope:Block({
                                                Size = UDim2.fromOffset(2, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                LayoutOrder = requiredValue,

                                                [Children] = {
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
                                                                Text = Utils.convertNumber(requiredValue),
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
                            Size = scope:Computed(function(use)
                                local offsetWidth = use(offsetWidth)
                                return UDim2.new(1, -offsetWidth / 2, 0, 10)
                            end),
                            Gradient = gradient,
                            Progress = progress,
                            Divisions = milestoneCount,
                            BackgroundColor = Colors.DarkerGray,
                            LayoutOrder = 10
                        }),
                        scope:StyledBlock({
                            Size = scope:Computed(function(use)
                                local offsetWidth = use(offsetWidth)
                                return UDim2.new(1, -offsetWidth / 2, 0, 0)
                            end),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                            LayoutOrder = 20,

                            Content = {
                                scope:ForPairs(
                                    scope:StableKeys(convertedRewards),
                                    function(use, scope: typeof(scope), requiredValue: number)
                                        local rewards = scope:KeyOf(convertedRewards, requiredValue)
                                        local isClaimed = scope:KeyOf(props.ClaimedRewards, tostring(requiredValue))
                                        local isLocked = scope:IsGreaterThan(requiredValue, props.Value)

                                        return requiredValue,
                                            scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = requiredValue,

                                                [Children] = {
                                                    scope:ForPairs(scope:Fallback(rewards, {}), function(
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
                                                                Size = scope:Computed(function(use)
                                                                    local slotSize = use(props.SlotSize) or 80
                                                                    return UDim2.fromOffset(slotSize, slotSize)
                                                                end),
                                                                BackgroundTransparency = 1,

                                                                [Children] = {
                                                                    -- scope:New
                                                                    -- "UIAspectRatioConstraint"
                                                                    -- {},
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
                                                                                props.OnClaim(requiredValue)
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
