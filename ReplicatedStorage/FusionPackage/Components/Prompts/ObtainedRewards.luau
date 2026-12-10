local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    AssetViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Asset),
    EmoteViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Emote),
    MountViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Mount),
    PortalViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Portal),
    PayloadViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Payload),
    EquipmentViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Equipment),
    AccessoryViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Accessory),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    LockCamera = require(Package.Components.Camera.LockCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    RewardProcessor = require(Package.Components.Processors.Reward),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetHeader = require(Package.Components.Prompts.ViewAsset.Header),
    GreenScreenLighting = require(Package.Components.Prompts.ViewAsset.GreenScreenLighting),
    RewardWindow = require(Package.Components.Prompts.ObtainedRewardSlots.RewardWindow),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip)
}
local DisplayConstructors = {
    Unit = Components.UnitViewportDisplay,
    Skin = Components.UnitViewportDisplay,
    Emote = Components.EmoteViewportDisplay,
    Mount = Components.MountViewportDisplay,
    Portal = Components.PortalViewportDisplay,
    Equipment = Components.EquipmentViewportDisplay,
    Accessory = Components.AccessoryViewportDisplay,
    Payload = Components.PayloadViewportDisplay,
    Default = Components.AssetViewportDisplay
}

export type Properties = {
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }>,
    Unsorted: boolean?,
    OnClose: (() -> ())?
}

local Parameters = {
    InitialRotation = math.pi / 2,
    Offset = Vector3.zero,
    Distance = 5.5,
    Scale = 0.1,
    IntroScale = 0.005
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        SinkInput = false,
        LockCamera = true,
        StackOrder = 5,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local rewardIndex = scope:Value(1)
            local selectedIndex = scope:Value(1)

            local rewards = scope:Computed(function(use)
                local rawRewards = use(props.Rewards) or {}
                local isUnsorted = use(props.Unsorted)
                if isUnsorted then
                    return rawRewards
                end
                local mergedRewards = Dependencies.Information:MergeRewardEntries(rawRewards, true)
                return Dependencies.Information:StackSkinRewards(mergedRewards)
            end)
            local sortedRewards = scope:AssetSorter({
                Assets = rewards,
                Sorter = "Rewards",
                Disabled = props.Unsorted
            })
            local sortedSelectedIndex = scope:KeyOf(sortedRewards, selectedIndex)
            local rewardEntry = scope:KeyOf(rewards, sortedSelectedIndex)
            local rewardCount = scope:Length(rewards)
            local rewardStates = scope:RewardProcessor(rewardEntry)
            local hasNextReward = scope:IsLessThan(rewardIndex, rewardCount)
            local showScroller = scope:IsGreaterThan(rewardCount, 1)

            local viewedRewards = scope:Computed(function(use, scope: typeof(scope))
                local sortedRewards = use(sortedRewards) or {}
                local rewards = use(rewards) or {}
                local rewardIndex = use(rewardIndex)
                local output = {}

                for index = 1, rewardIndex do
                    local sortedIndex = sortedRewards[index]
                    local rewardEntry = rewards[sortedIndex]
                    table.insert(output, rewardEntry)
                end
                return output
            end)

            local isDestroying = scope:Value(false)
            local isScreenDimDisabled = scope:GetState("ScreenDimDisabled")
            local toggledBillboards = Actions.ToggleBillboards(false)

            isScreenDimDisabled:set(true)
            scope:DisableDepthOfField()

            table.insert(scope, Actions.ToggleControls(false))
            table.insert(scope, function()
                isScreenDimDisabled:set(false)
                Actions.ToggleBillboards(true, toggledBillboards)

                if props.OnClose then
                    props.OnClose()
                end
            end)

            -- Styling
            local intro = scope:Intro(10, 0.6)
            local transitionIntro = scope:Intro(10, 0.6)
            local rotationIntro = scope:Intro(8, 0.75)
            local _smoothIntro = scope:Intro(12)
            local outro = scope:Intro(25, nil, nil, isDestroying)

            local deviceScale = scope:DeviceScale()
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)
            local transitionAlpha = scope:Lerp(0, scope:Lerp(1, 0, outro), transitionIntro)

            local brightGradient = scope:Output(Utils.overlay, rewardStates.Gradient)
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = brightGradient,
                StepTime = 1 / 30
            })

            scope:Observer(isDestroying):onChange(function()
                task.delay(0.1, function()
                    promptScope:doCleanup()
                end)
            end)
            scope:Observer(selectedIndex):onBind(function()
                transitionIntro:setPosition(0)
                rotationIntro:setPosition(0)
                scope:PlaySound("ShowReward", 0.1)
            end)

            -- Additional Components
            local displayConstructor = scope:Switch(rewardStates.Type)(DisplayConstructors)

            local background = scope:ViewportGui({
                Distance = 4,

                [Children] = {
                    Dim = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = scope:Lerp(1, 0.35, alpha)
                    },
                    Vignette = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = Images.VignetteOverlay,
                        ImageColor3 = Colors.White,
                        ImageTransparency = scope:Lerp(1, 0.75, transitionAlpha),
                        ZIndex = 10,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = 45
                        }
                    }
                }
            })
            local displayContent = scope:Computed(function(use, scope: typeof(scope))
                local constructor = use(displayConstructor)
                if constructor then
                    local success, result = pcall(
                        constructor,
                        scope,
                        Utils.merge(props, {
                            Size = scope:Lerp(UDim2.fromOffset(0, 0), UDim2.fromOffset(720, 720), rotationIntro),
                            Position = UDim2.fromScale(0.5, 0.525),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0.5,
                            AssetStates = rewardStates,
                            Offset = scope:Computed(function(use, scope: typeof(scope))
                                local transitionAlpha = use(transitionAlpha)
                                local intro = use(rotationIntro)
                                local rotationIntro = (1 - intro) * Parameters.InitialRotation
                                local rotationCFrame = CFrame.fromOrientation(0, rotationIntro, 0)
                                return CFrame.new(Parameters.Offset * transitionAlpha) * rotationCFrame
                            end),
                            Scale = scope:Lerp(Parameters.IntroScale, Parameters.Scale, transitionAlpha),
                            MaxScale = Parameters.Scale,
                            Distance = Parameters.Distance,

                            Overlay = {
                                AutoSold = scope:Computed(function(use, scope: typeof(scope))
                                    if use(rewardStates.Sold) then
                                        return scope:StyledBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12)
                                                },
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Auto Sold",
                                                    TextSize = 44
                                                })
                                            },
                                            Styling = {
                                                scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundColor3 = Colors.DeepRed,
                                                    BackgroundTransparency = 0.5,

                                                    [Children] = scope:New "UIGradient" {
                                                        Transparency = NumberSequence.new({
                                                            NumberSequenceKeypoint.new(0, 1),
                                                            NumberSequenceKeypoint.new(0.25, 0),
                                                            NumberSequenceKeypoint.new(0.75, 0),
                                                            NumberSequenceKeypoint.new(1, 1)
                                                        })
                                                    }
                                                }
                                            },
                                            [Children] = scope:New "UIScale" {
                                                Scale = transitionAlpha
                                            }
                                        })
                                    end
                                end)
                            },

                            OnModelCreated = function(scope: Fusion.Scope, model: Model)
                                if constructor == DisplayConstructors.Default then
                                    return
                                end

                                local intro = scope:Intro(6)
                                local color = scope:Switch(rewardStates.Sold)({
                                    Default = Colors.White,
                                    [true] = Colors.Black
                                })
                                local fillTransparency = scope:Switch(rewardStates.Sold)({
                                    Default = 1,
                                    [true] = 0.25
                                })
                                local outlineTransparency = scope:Switch(rewardStates.Sold)({
                                    Default = 1,
                                    [true] = 0
                                })

                                scope:Hydrate(model) {
                                    [Children] = scope:New "Highlight" {
                                        FillColor = color,
                                        OutlineColor = color,
                                        FillTransparency = scope:Lerp(0, fillTransparency, intro),
                                        OutlineTransparency = scope:Lerp(0, outlineTransparency, intro)
                                    }
                                }
                            end
                        })
                    )
                    if not success then
                        warn(result)
                        return
                    end
                    return result
                end
            end)

            table.insert(scope, props.OnClose)

            return {
                scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = -100,

                    [OnEvent("Activated")] = function()
                        if peek(transitionIntro) < 0.975 then
                            return
                        end
                        if peek(hasNextReward) then
                            local nextIndex = peek(rewardIndex) + 1
                            rewardIndex:set(nextIndex)
                            selectedIndex:set(nextIndex)
                        else
                            isDestroying:set(true)
                        end
                    end,

                    [Children] = {
                        scope:New "UIListLayout" {},
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 32),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = scope:Switch(showScroller)({
                                        [false] = UDim.new(0, 48),
                                        [true] = UDim.new(0, 24)
                                    }),
                                    PaddingBottom = UDim.new(0, 64)
                                },
                                Rewards = scope:Computed(function(use, scope: typeof(scope))
                                    if use(showScroller) then
                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,

                                            [Children] = {
                                                scope:RewardWindow({
                                                    Size = UDim2.fromOffset(640, 0),
                                                    Alpha = alpha,

                                                    Content = scope:StyledVirtualScroller({
                                                        Rewards = viewedRewards,
                                                        ItemHeight = 88,
                                                        SlotSize = 88,
                                                        HorizontalPadding = UDim.new(0, 12),
                                                        VerticalPadding = UDim.new(0, 12),
                                                        ScrollBarImageColor3 = Colors.White,
                                                        ScrollBarThickness = 6,
                                                        SelectedIndex = selectedIndex,
                                                        Unsorted = props.Unsorted,
                                                        AutoScrollToEnd = true,
                                                        HidePreview = true,
                                                        HideChance = true,
                                                        Unmerged = true,
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        ScrollingFrameConstructor = Components.RewardScroller,
                                                        LayoutOrder = 10,

                                                        [Keys.TooltipPosition] = Vector2.new(0.5, 1),

                                                        OnSlotActivated = function(index: number)
                                                            selectedIndex:set(index)
                                                        end
                                                    })
                                                })
                                            }
                                        })
                                    end
                                end),
                                Header = scope:AssetHeader({
                                    AssetStates = rewardStates,
                                    Intro = transitionAlpha,
                                    LayoutOrder = 10
                                }),
                                RewardDisplay = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 16),
                                    LayoutOrder = 50,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }
                                }),
                                Footer = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 100,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 96),
                                            PaddingBottom = scope:Lerp(UDim.new(0, 32), UDim.new(), alpha)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local rewardCount = use(rewardCount)
                                                local rewardIndex = use(rewardIndex)
                                                local hasNextReward = use(hasNextReward)
                                                local amountText = if rewardCount > 1
                                                    then ` [{rewardIndex}/{rewardCount}]`
                                                    else ""

                                                if hasNextReward then
                                                    return `(Click anywhere to continue){amountText}`
                                                end
                                                return `(Click anywhere to close){amountText}`
                                            end),
                                            TextSize = 24,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            LayoutOrder = 10
                                        })
                                    }
                                })
                            },
                            Overlay = {
                                displayContent,

                                Tooltip = scope:AssetTooltip({
                                    Position = scope:Lerp(
                                        UDim2.new(1.25, 0, 0.5, 0),
                                        UDim2.new(1, -80, 0.5, 0),
                                        rotationIntro
                                    ),
                                    AnchorPoint = Vector2.new(1, 0.5),
                                    AssetStates = rewardStates,
                                    HidePreview = true,
                                    TooltipAlignment = Enum.HorizontalAlignment.Left,
                                    UIScale = 1
                                })
                            },
                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = deviceScale
                                },
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill,
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            }
                        })
                    }
                }
            }
        end
    })

    return promptScope
end
