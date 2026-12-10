local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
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
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CherryBlossomDecal = require(Package.Components.Decals.CherryBlossom),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    BingoBoard = require(Package.Components.Menu.EventView.Layouts.BingoEvent.BingoBoard)
}

type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

local function getWarningText(unreceivableAssets: { string })
    local concatNames = table.concat(unreceivableAssets, ", ")
    local formattedNames = Utils.weight(Utils.transparency(concatNames, 0), "ExtraBold")
    return Utils.transparency(
        `You've reached the inventory limit for:\n{formattedNames}\n \nWould you like to continue anyways?`,
        0.25
    )
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local stampAsset = scope:KeyOf(eventStates.Info, "StampAsset")

    -- Styling
    local intro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value")
    local brightGradient = scope:Output(Utils.overlay, eventStates.Gradient)

    -- Functions
    local isIgnoringLimits = false

    local function confirmIgnoreLimits(unreceivableAssets: { string })
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Inventory Limit Reached",
            Icon = Images.Icons_26px.Warning,
            Text = getWarningText(unreceivableAssets),
            SubText = Utils.transparency(
                Utils.color("Rewards that exceed their inventory limits will be LOST!", Colors.Red),
                0
            ),
            DelayTime = 1,
            UniqueID = "QuickOpenLootboxConfirmation",

            AcceptText = "Continue",
            OnAccept = function()
                isIgnoringLimits = true
                coroutine.resume(thread)
            end,
            OnCancel = function()
                isIgnoringLimits = false
                coroutine.resume(thread)
            end
        })
        coroutine.yield(thread)
        return isIgnoringLimits
    end

    local function spendStamp()
        local toCheck = { "SparkleBingoReward", "SparkleBingoSpecialReward" }
        local totalUnreceivableAssets = {}

        for _, lootbox in toCheck do
            local _, unreceivableAssets = Actions.CanReceiveAssetRewards(lootbox)
            for _, assetName in unreceivableAssets do
                if not table.find(totalUnreceivableAssets, assetName) then
                    table.insert(totalUnreceivableAssets, assetName)
                end
            end
        end

        if #totalUnreceivableAssets > 0 and not isIgnoringLimits then
            if not confirmIgnoreLimits(totalUnreceivableAssets) then
                return
            end
        end

        Actions.FireEventReplica(peek(eventStates.EventId), "SpendStamps", 1, isIgnoringLimits)
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 64),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 64),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(960, 960)
                            },
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    Timer = scope:EventTimer({
                                        EventStates = eventStates
                                    }),
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = eventStates.DisplayName,
                                        TextSize = 80,
                                        TextGradient = eventStates.ActiveGradient,
                                        GradientRotation = 90,
                                        LayoutOrder = 10,

                                        [Children] = scope:Sizeless({
                                            [Children] = {
                                                scope:CherryBlossomDecal({
                                                    Position = UDim2.new(0, -16, 0.5),
                                                    AnchorPoint = Vector2.new(1, 0.5),
                                                    Rotation = -15,
                                                    ImageGradient = brightGradient
                                                }),
                                                scope:CherryBlossomDecal({
                                                    Position = UDim2.new(1, 16, 0.5),
                                                    AnchorPoint = Vector2.new(0, 0.5),
                                                    Rotation = 15,
                                                    ImageGradient = brightGradient,
                                                    MirrorXAxis = true,
                                                    Type = "Outline"
                                                })
                                            }
                                        })
                                    })
                                }
                            }),
                            scope:BingoBoard({
                                EventStates = eventStates,
                                Gradient = eventStates.Gradient,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            })
                        }
                    }),
                    scope:StyledBlock({
                        Size = UDim2.new(0, 460, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 24),

                        Content = {
                            scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 16),
                                Theme = "Ink",

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 32),
                                        PaddingBottom = UDim.new(0, 24)
                                    },
                                    Progress = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(eventStates.HasSubFooter) then
                                            return
                                        end

                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            Padding = UDim.new(0, 12),
                                            ZIndex = 10,

                                            [Children] = {
                                                ProgressDisplay = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(eventStates.ProgressDisplay) == "Progress" then
                                                        return scope:ProgressDisplay(Utils.merge(props, {
                                                            Size = UDim2.new(1, 0, 0, 20)
                                                        }))
                                                    end
                                                end),
                                                RemainingDisplay = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(eventStates.ProgressDisplay) == "Remaining" then
                                                        return scope:RemainingDisplay(Utils.merge(props, {
                                                            Size = UDim2.fromScale(1, 0)
                                                        }))
                                                    end
                                                end)
                                            }
                                        })
                                    end),
                                    scope:EventDescription({
                                        Size = UDim2.fromScale(1, 0),
                                        EventStates = eventStates,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        LayoutOrder = 10
                                    })
                                }
                            }),

                            Actions = scope:EventActions({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                EventStates = eventStates,
                                ButtonSize = UDim2.fromOffset(220, 64),
                                PaddingLeft = UDim.new(),
                                PaddingRight = UDim.new(),
                                Theme = "Ink",
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Wraps = true,
                                LayoutOrder = 100,

                                Content = {
                                    SpendStamp = scope:Computed(function(use, scope: typeof(scope))
                                        return scope:BuyButton({
                                            Size = UDim2.fromOffset(220, 64),
                                            BuyText = "Use Stamp",
                                            Currency = stampAsset,
                                            Price = 1,
                                            TextSize = 24,
                                            Theme = "Fishing",
                                            HasDecal = true,
                                            Gradient = eventStates.Gradient,
                                            LayoutOrder = 1000,
                                            ZIndex = 10,

                                            [OnEvent("Activated")] = spendStamp
                                        })
                                    end)
                                }
                            })
                        },
                        Styling = {
                            scope:ViewportModel({
                                Size = UDim2.fromOffset(320, 320),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Model = eventStates.Model,
                                Offset = scope:Computed(function(use, scope: typeof(scope))
                                    local intro = use(intro)
                                    local yPos = 0 + (1 - intro) * -1
                                    local introRotation = (1 - intro) * 1
                                    local rotation = CFrame.fromOrientation(0, 0.25 + introRotation, 0)
                                    return CFrame.new(0, yPos, 0) * rotation
                                end),
                                OutlineColor = primaryColor,
                                OutlineTransparency = 0,
                                FillColor = primaryColor,
                                FillTransparency = scope:Lerp(0, 1, intro),
                                Distance = scope:Lerp(4.5, 5, intro)
                            })
                        }
                    })
                }
            })
        },
        Styling = {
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
