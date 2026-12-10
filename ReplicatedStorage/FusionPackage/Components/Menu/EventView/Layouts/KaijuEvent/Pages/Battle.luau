local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)
local Layout = UI.Layout
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Block = require(Package.Components.Base.Block),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
}

export type Properties = {
    EventStates: EventProcessor.State,
    Data: {
        Kafka: string,
        Edward: string,
        Alphonse: string,
        Result: string,
        Capsule: string,
        MapPreview: Fusion.UsedAs<string?>?
    },
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>?,
    Preview: boolean?,
    Navigate: (pageKey: string) -> (),
    Request: (actionName: string, callback: (() -> ())?) -> ()
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = innerScope(parentScope, Fusion, State, UI, Components)

    -- Event States
    local eventStates = props.EventStates
    local previewImage = scope:Computed(function(use)
        local suppliedImage = use(props.Data.MapPreview)
        if typeof(suppliedImage) == "string" and suppliedImage ~= "" then
            return suppliedImage
        end
        local map = eventStates.Map
        local mapImage = map and use(map.PreviewImage)
        if typeof(mapImage) == "string" and mapImage ~= "" then
            return mapImage
        end
        return nil
    end)
    local disabled = scope:Computed(function(use)
        return use(eventStates.IsInactive) == true or use(eventStates.HasStages) ~= true
    end)
    local stageName = scope:Computed(function(use)
        local map = eventStates.Map
        local displayName = map and use(map.DisplayName)
        return displayName or "Event Battle"
    end)
    local battleDetails = scope:Computed(function(use)
        local queue = use(eventStates.QueueData) or {}
        local parts = {}
        if queue.Difficulty then
            table.insert(parts, queue.Difficulty)
        end
        if queue.MaxPlayers then
            table.insert(parts, `Up to {queue.MaxPlayers} Players`)
        end
        return if #parts > 0 then table.concat(parts, " · ") else "Battle Briefing"
    end)
    local availability = scope:Computed(function(use)
        if use(eventStates.IsInactive) then
            return "Event Unavailable"
        elseif not use(eventStates.HasStages) then
            return "Stages Unavailable"
        end
        return "Ready to Choose a Stage"
    end)
    local stageStates = scope:Computed(function(use, scope: typeof(scope))
        if use(eventStates.HasStages) then
            return scope:QueueDataProcessor(eventStates.QueueData)
        end
    end)
    local rewards = scope:MergedRewards(scope:KeyOf(stageStates, "Rewards"))
    local rewardCount = scope:Length(rewards)
    local hasRewards = scope:Computed(function(use)
        return use(rewardCount) > 0
    end)

    -- Layout States
    local statusHeight = 44
    local actionWidth = (Layout.LeftWidth - Layout.Gap) / 2
    local footerHeight = statusHeight + 12 + Layout.ButtonHeight
    local briefingHeight = Layout.Bottom - Layout.Top - footerHeight - Layout.Gap

    -- Styling States
    local intro = scope:Intro(12)
    local availabilityIcon = scope:Switch(disabled)({
        [true] = Images.Icons_26px.Blocked,
        [false] = Images.Icons_26px.Check
    })

    -- Callbacks
    local function onChooseStage()
        if peek(disabled) then
            return
        end

        props.Request("Choose Stage", Actions.PromptEventStages)
    end

    return scope:New "Frame" {
        Name = "Battle",
        Size = UDim2.fromOffset(Layout.PageWidth, Layout.PageHeight),
        Position = scope:Lerp(UDim2.fromOffset(0, 24), UDim2.new(), intro),
        BackgroundTransparency = 1,
        [Children] = {
            Kafka = scope:StageUnit({
                Asset = props.Data.Kafka,
                Position = UDim2.fromOffset(Layout.RightX + Layout.RightWidth / 2, 310),
                Size = UDim2.fromOffset(620, 620),
                UIScale = props.UIScale,
                Distance = 6.7,
                Rotation = -0.22,
                Scale = 0.88
            }),
            Briefing = scope:Tray({
                Name = "BattleBriefing",
                Position = UDim2.fromOffset(Layout.Margin, Layout.Top),
                Size = UDim2.fromOffset(Layout.LeftWidth, briefingHeight),
                Gradient = props.Gradient,

                Content = scope:New "ScrollingFrame" {
                    Name = "BriefingScroller",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 6,
                    [Children] = {
                        scope:New "UIListLayout" { SortOrder = Enum.SortOrder.LayoutOrder },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, Layout.Inset),
                            PaddingRight = UDim.new(0, Layout.Inset + 6),
                            PaddingTop = UDim.new(0, Layout.Inset),
                            PaddingBottom = UDim.new(0, Layout.Inset)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, Layout.Gap),
                            [Children] = {
                                Header = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 8),
                                    [Children] = {
                                        Identity = scope:Identity({
                                            Title = stageName,
                                            Subtitle = battleDetails,
                                            Size = UDim2.fromScale(1, 0),
                                            TopAligned = true,
                                            TitleSize = 30
                                        }),
                                        Description = scope:EventDescription({
                                            EventStates = eventStates,
                                            Size = UDim2.fromScale(1, 0),
                                            LayoutOrder = 10,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextSize = 20,
                                            TextTransparency = 0.08,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                            Padding = UDim.new(0, 10)
                                        })
                                    }
                                }),
                                Map = scope:Computed(function(use, scope: typeof(scope))
                                    local image = use(previewImage)
                                    if not image then
                                        return nil
                                    end
                                    return scope:New "ImageLabel" {
                                        Name = "MapArtwork",
                                        Size = UDim2.new(1, 0, 0, 236),
                                        LayoutOrder = 10,
                                        BackgroundTransparency = 1,
                                        Image = image,
                                        ImageTransparency = 0.08,
                                        ScaleType = Enum.ScaleType.Crop,
                                        [Children] = scope:New "UICorner" { CornerRadius = UDim.new(0, 8) }
                                    }
                                end),
                                Rewards = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(hasRewards) then
                                        return nil
                                    end
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        LayoutOrder = 20,
                                        Padding = UDim.new(0, 4),
                                        [Children] = {
                                            scope:Copy({
                                                Text = "Rewards",
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Weight = Enum.FontWeight.Bold,
                                                Body = true,
                                                TextSize = 20
                                            }),
                                            scope:RewardScroller({
                                                Size = UDim2.new(1, 0, 0, 124),
                                                LayoutOrder = 10,
                                                Rewards = rewards,
                                                Unmerged = true,
                                                UIScale = props.UIScale,
                                                ItemHeight = 96,
                                                SlotSize = 96,
                                                ItemPadding = 12,
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                ScrollBarThickness = 4,
                                                [Children] = scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12)
                                                }
                                            })
                                        }
                                    })
                                end)
                            }
                        })
                    }
                }
            }),
            Footer = scope:Block({
                Size = UDim2.fromOffset(Layout.LeftWidth, 0),
                Position = UDim2.fromOffset(Layout.Margin, Layout.Bottom - footerHeight),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 12),
                [Children] = {
                    Availability = scope:StyledIconLabel({
                        Name = "BattleAvailability",
                        Size = UDim2.fromOffset(0, statusHeight),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Theme = "Black",
                        BackgroundTransparency = 0.1,
                        StrokeTransparency = 1,
                        Icon = availabilityIcon,
                        Text = availability,
                        TextSize = 22,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        Padding = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 16)
                    }),
                    Enter = scope:Action({
                        Name = "ChooseStage",
                        Text = "Play · Choose Stage",
                        LayoutOrder = 10,
                        Size = UDim2.fromOffset(actionWidth, Layout.ButtonHeight),
                        Gradient = Colors.Gradients.Green,
                        Disabled = disabled,
                        OnActivated = onChooseStage
                    })
                }
            }),
            UnitName = scope:Tray({
                Position = UDim2.fromOffset(Layout.RightX, Layout.Bottom - 86),
                Size = UDim2.fromOffset(Layout.RightWidth, 86),
                Neutral = true,
                Content = scope:AssetIdentity({
                    Asset = props.Data.Kafka,
                    Position = UDim2.fromOffset(Layout.Inset, 12),
                    Size = UDim2.new(1, -2 * Layout.Inset, 0, 0)
                })
            })
        }
    }
end
