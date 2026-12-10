local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map),
    ChallengeProcessor = require(Package.Components.Processors.Map.Challenge),
    ChallengeButton = require(Package.Components.Menu.Challenge.ChallengeButton),
    ChallengeTypeButton = require(Package.Components.Menu.Challenge.ChallengeTypeButton),
    GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo),
    StageHeader = require(Package.Components.Menu.MapSelection.StageHeader),
    SelectButton = require(Package.Components.Menu.MapSelection.SelectButton),
    BossPreview = require(Package.Components.Menu.MapSelection.BossPreview),
    MapPreview = require(Package.Components.Menu.MapSelection.MapPreview),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _intro = scope:Intro(12)
    local actIntro = scope:Intro(12)

    local viewingGamemode = scope:GetState("ViewingGamemode")
    local selectedType = scope:GetState("Challenge_SelectedType", "Regular")
    local selectedIndex = scope:GetState("Challenge_SelectedIndex")

    local _isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
    local _isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")

    local challengeStates = scope:ChallengeProcessor({
        ChallengeType = selectedType,
        ChallengeIndex = selectedIndex
    })
    local canScroll = scope:Value(false)
    local isIndexSelected = scope:IsValid(selectedIndex)

    table.insert(
        scope,
        scope:Observer(selectedType):onChange(function()
            actIntro:setPosition(0)
        end)
    )
    table.insert(
        scope,
        scope:Observer(selectedIndex):onChange(function()
            actIntro:setPosition(0)
        end)
    )

    return scope:Menu({
        Size = UDim2.fromOffset(1280, 720),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Challenges",
        Gradient = challengeStates.Gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            viewingGamemode:set(nil)
        end,

        HeaderChildren = {},

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 12)
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 320, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    ChallengeTypes = scope:ForPairs({ "Regular", "Daily", "Weekly" }, function(
                        use,
                        scope: typeof(scope),
                        index: number,
                        challengeType: string
                    )
                        local isSelected = scope:IsEqual(selectedType, challengeType)

                        return index,
                            scope:ChallengeTypeButton({
                                Type = challengeType,
                                Selected = isSelected,
                                LayoutOrder = index,
                                ZIndex = -index,

                                [OnEvent("Activated")] = function()
                                    selectedType:set(challengeType)
                                    selectedIndex:set(nil)
                                end
                            })
                    end)
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,
                    BackgroundTransparency = 0.5,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(0, 1)
                })
            }),
            Content = scope:Computed(function(use, scope: typeof(scope))
                if use(isIndexSelected) then
                    return scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 12),
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Content = scope:MapPreview({
                                Size = UDim2.fromScale(1, 1),
                                MapStates = challengeStates,
                                Gradient = challengeStates.Gradient,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Actions = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 30,

                                [Children] = {
                                    Back = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(160, 72),
                                        Text = "Back",
                                        TextSize = 24,
                                        Gradient = Colors.Gradients.Grey,

                                        [OnEvent("Activated")] = function()
                                            selectedIndex:set()
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.None
                                        }
                                    }),
                                    Select = scope:Computed(function(use, scope: typeof(scope))
                                        if props.OnSelect then
                                            return scope:SelectButton({
                                                MapStates = challengeStates,
                                                Text = scope:Switch(challengeStates.Available)({
                                                    [false] = scope:Computed(function(use)
                                                        local timeUntilReset = use(challengeStates.TimeUntilReset) or 0
                                                        local formattedTime = Utils.formatTimeHMS(timeUntilReset)
                                                        return `Available in {formattedTime}`
                                                    end)
                                                }),
                                                Disabled = scope:Not(challengeStates.Available),
                                                OnSelect = props.OnSelect,
                                                LayoutOrder = 10
                                            })
                                        end
                                    end),
                                    Matchmake = scope:Computed(function(use, scope: typeof(scope))
                                        if props.OnMatchmake then
                                            return scope:MatchmakingButton({
                                                MapStates = challengeStates,
                                                Disabled = scope:Not(challengeStates.Available),
                                                OnMatchmake = props.OnMatchmake,
                                                LayoutOrder = 20
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    })
                else
                    return {
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 4),
                            ZIndex = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12)
                                },
                                scope:VirtualScroller({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    ScrollBarImageColor3 = scope:KeyOf(
                                        challengeStates.Gradient,
                                        "Keypoints",
                                        1,
                                        "Value"
                                    ),
                                    ScrollBarThickness = 8,
                                    CanScroll = canScroll,
                                    LayoutOrder = 10,

                                    ItemHeight = 200,
                                    ItemPadding = 12,
                                    ItemCount = challengeStates.TotalCount,

                                    RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                        local scope = innerScope(scope, Fusion, State, Components)

                                        return scope:ChallengeButton({
                                            Type = selectedType,
                                            Index = index,

                                            [OnEvent("Activated")] = function()
                                                selectedIndex:set(index)
                                            end
                                        })
                                    end,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingTop = scope:Lerp(UDim.new(0, 96), UDim.new(0, 32 + 8), actIntro),
                                            PaddingBottom = UDim.new(0, 16),
                                            PaddingLeft = UDim.new(0, 4),
                                            PaddingRight = scope:Spring(
                                                scope:Switch(canScroll)({
                                                    [false] = UDim.new(0, 4),
                                                    [true] = UDim.new(0, 16)
                                                }),
                                                15
                                            )
                                        }
                                    }
                                })
                            },
                            Overlay = {
                                Label = scope:StyledBlock({
                                    Size = UDim2.new(1, 0, 0, 32),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Position = UDim2.fromOffset(0, 8),
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),

                                    Content = {
                                        scope:Icon_26px({
                                            Icon = Images.Icons_26px.Gift,
                                            ImageTransparency = 0.5
                                        }),
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Output(
                                                string.format,
                                                "You can complete all available challenges of this type before the next reset!",
                                                scope:Output(string.lower, challengeStates.Type)
                                            ),
                                            TextTransparency = 0.5,
                                            TextSize = 22,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true,
                                            LayoutOrder = 10,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                    },
                                    Styling = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,

                                        [Children] = scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(0, 1),
                                            Rotation = 90
                                        }
                                    }
                                }),
                                Overlay = {
                                    Transition = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = actIntro,
                                        ZIndex = 10
                                    }
                                }
                            },
                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                end
            end)
        }
    })
end
