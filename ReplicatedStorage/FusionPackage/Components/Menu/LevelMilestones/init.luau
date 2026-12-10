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
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    LevelMilestoneProcessor = require(Package.Components.Processors.LevelMilestone),
    LevelMilestone = require(Package.Components.Menu.LevelMilestones.LevelMilestone)
}

type Properties = StyledBlock.Properties & {
    ItemWidth: Fusion.UsedAs<number>?,
    ItemPadding: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundTransparency = 0.5,
    BackgroundColor3 = Colors.Black,
    Active = true,
    ItemWidth = 320,
    ItemPadding = 160
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local canvasPosition = scope:Value(Vector2.zero)
    local viewportSize = scope:ViewportSize()
    local _viewportInset = scope:ViewportInset()
    local selectedIndex = scope:Value(1)

    local milestoneStates = scope:LevelMilestoneProcessor({
        Index = selectedIndex
    })
    local hasClaimableMilestone = scope:Computed(function(use, scope: typeof(scope))
        local milestoneCount = use(milestoneStates.MilestoneCount) or 1
        local levelsPerMilestone = use(milestoneStates.LevelsPerMilestone) or 5
        local playerLevel = use(milestoneStates.PlayerLevel) or 0
        local claimedMilestones = use(milestoneStates.ClaimedMilestones) or {}
        local unlockedCount = math.min(playerLevel // levelsPerMilestone, milestoneCount)

        for level = levelsPerMilestone, unlockedCount * levelsPerMilestone, levelsPerMilestone do
            local dataKey = `Level{level}`
            if not claimedMilestones[dataKey] then
                return true
            end
        end
        return false
    end)

    -- Styling
    local intro = scope:Intro(12)
    local _guiInset = scope:GuiInset()
    local deviceScale = scope:DeviceScale()
    local gradient = Colors.Gradients.Gold

    -- Functions
    local function getFocusedIndex()
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        local currentPosition = peek(canvasPosition) or Vector2.zero
        local currentX = currentPosition.X

        return math.round(currentX / (itemWidth + itemPadding) / deviceScale)
    end
    local function getIndexPosition(index: number): number
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        return index * (itemWidth + itemPadding) * deviceScale
    end
    local function getVisibleItemCount()
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local viewportSize = peek(viewportSize) or Vector2.zero
        local deviceScale = peek(deviceScale)
        return math.floor(viewportSize.X / (itemWidth + itemPadding) / deviceScale) - 2
    end
    local function incrementIndex(increment: number)
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        local currentIndex = getFocusedIndex()
        local milestoneCount = peek(milestoneStates.MilestoneCount)
        local x = math.clamp(
            getIndexPosition(currentIndex + increment),
            0,
            getIndexPosition(milestoneCount - getVisibleItemCount() / 2)
        )
        canvasPosition:set(Vector2.new(x, 0))
    end
    local function setFocusedIndex(index: number)
        local x = getIndexPosition(index)
        canvasPosition:set(Vector2.new(x, 0))
    end
    local function getFirstUnclaimedMilestone()
        local playerData = peek(Dependencies.PlayerData) or {}
        local milestoneData = playerData.LevelMilestones or {}
        local claimedMilestones = milestoneData.Claimed or {}
        local levelsPerMilestone = peek(milestoneStates.LevelsPerMilestone)
        local milestoneCount = peek(milestoneStates.MilestoneCount)

        for milestoneIndex = 1, milestoneCount do
            local requiredLevel = milestoneIndex * levelsPerMilestone

            if not claimedMilestones[`Level{requiredLevel}`] then
                return milestoneIndex
            end
        end
        return milestoneCount
    end

    local isLeftButtonVisible = scope:Computed(function(use, scope: typeof(scope))
        local canvasPosition = use(canvasPosition) or Vector2.zero
        return getFocusedIndex() ~= 0
    end)
    local isRightButtonVisible = scope:Computed(function(use, scope: typeof(scope))
        local canvasPosition = use(canvasPosition) or Vector2.zero
        local milestoneCount = use(milestoneStates.MilestoneCount)
        local visibleItemCount = getVisibleItemCount()
        return getFocusedIndex() ~= (milestoneCount - visibleItemCount / 2)
    end)

    setFocusedIndex(math.max(getFirstUnclaimedMilestone() - 1, 0))
    scope:PlaySound("OpenMilestones")

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,

        [Children] = {
            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = scope:Lerp(1, props.BackgroundTransparency, intro),

                Content = {
                    Content = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        Content = {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    Milestones = scope:VirtualScroller({
                                        Size = UDim2.new(1, 0, 1, 0),
                                        BackgroundTransparency = 1,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                        ScrollBarThickness = 16,
                                        ClipsDescendants = false,
                                        CanvasPosition = canvasPosition,

                                        ItemHeight = props.ItemWidth,
                                        ItemPadding = props.ItemPadding,
                                        ItemCount = milestoneStates.MilestoneCount,

                                        RenderItem = function(scope: typeof(scope), index: number)
                                            local intro = scope:Intro(12)
                                            local milestoneStates = scope:LevelMilestoneProcessor({
                                                Index = index
                                            })

                                            scope:Observer(milestoneStates.Claimed):onChange(function()
                                                setFocusedIndex(index)
                                            end)

                                            return scope:New "Frame" {
                                                Size = UDim2.new(0, 320, 1, 0),
                                                BackgroundTransparency = 1,

                                                [Children] = {
                                                    scope:LevelMilestone({
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        MilestoneStates = milestoneStates,
                                                        Gradient = gradient,

                                                        OnClaim = function()
                                                            Actions.ClaimLevelMilestone(
                                                                peek(milestoneStates.RequiredLevel)
                                                            )
                                                        end
                                                    })
                                                }
                                            }
                                        end,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = scope:Computed(function(use, scope: typeof(scope))
                                                    local viewportSize = use(viewportSize) or Vector2.zero
                                                    local deviceScale = use(deviceScale)
                                                    return UDim.new(
                                                        0,
                                                        viewportSize.X * 0.5 / deviceScale - (160 * deviceScale)
                                                    )
                                                end),
                                                PaddingRight = scope:Computed(function(use, scope: typeof(scope))
                                                    local viewportSize = use(viewportSize) or Vector2.zero
                                                    local deviceScale = use(deviceScale)
                                                    return UDim.new(
                                                        0,
                                                        viewportSize.X * 0.5 / deviceScale - (160 * deviceScale)
                                                    )
                                                end)
                                            }
                                        }
                                    })
                                }
                            }),
                            Footer = scope:ScreenFooter({
                                Actions = {
                                    Back = {
                                        Text = "Close",
                                        ContentType = "LeftContent",

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("LevelMilestones")
                                        end
                                    },
                                    ClaimAll = {
                                        Text = "Claim All",
                                        Gradient = Colors.Gradients.Green,
                                        Disabled = scope:Not(hasClaimableMilestone),
                                        ContentType = "RightContent",

                                        [OnEvent("Activated")] = function()
                                            Actions.ClaimLevelMilestone()
                                        end
                                    }
                                }
                            })
                        },
                        Overlay = {
                            Left = scope:Computed(function(use, scope: typeof(scope))
                                if use(isLeftButtonVisible) then
                                    return scope:Block({
                                        Position = UDim2.fromScale(0, 0.5),
                                        AnchorPoint = Vector2.new(0, 0.5),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 48), true)
                                            },
                                            scope:PrimaryButton({
                                                Size = UDim2.fromOffset(64, 64),
                                                Color = Colors.Gray,
                                                Icon = Images.Icons_26px.RightArrow,
                                                IconMirrorXAxis = true,

                                                [OnEvent("Activated")] = function()
                                                    incrementIndex(-1)
                                                end
                                            })
                                        }
                                    })
                                end
                            end),
                            Right = scope:Computed(function(use, scope: typeof(scope))
                                if use(isRightButtonVisible) then
                                    return scope:Block({
                                        Position = UDim2.fromScale(1, 0.5),
                                        AnchorPoint = Vector2.new(1, 0.5),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
                                            },
                                            scope:PrimaryButton({
                                                Size = UDim2.fromOffset(64, 64),
                                                Color = Colors.Gray,
                                                Icon = Images.Icons_26px.RightArrow,

                                                [OnEvent("Activated")] = function()
                                                    incrementIndex(1)
                                                end
                                            })
                                        }
                                    })
                                end
                            end)
                        }
                    })
                },
                Overlay = {
                    scope:New "UIPadding" {
                        PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                    },
                    Header = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        ZIndex = 100,

                        [Children] = {
                            scope:MenuHeader({
                                Text = "Level Milestones",
                                Gradient = gradient
                            })
                        }
                    }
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
            }))
        }
    })
end
