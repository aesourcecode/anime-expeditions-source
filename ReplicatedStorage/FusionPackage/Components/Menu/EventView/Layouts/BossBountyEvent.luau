local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    GameEnemyProcessor = require(Package.Components.Processors.GameEnemy),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    VirtualRewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    BossHealthBar = require(Package.Components.Base.Bar.BossHealth),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    Shine = require(Package.Components.Effects.Shine),
    StarIcon = require(Package.Components.Decals.StarIcon),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    GamemodeBannerButton = require(Package.Components.Menu.PartyView.GamemodeBanner.Button),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),

    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonHighlight2Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight2Text),
    DragonTextBanner = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTextBanner),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    DragonShine = require(Package.Components.Effects.DragonShine),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag),
    DragonPrimaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryButton),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton)
}

type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local osTime = scope:ServerTime()
    local enemyData = scope:KeyOf(eventStates.PlayerData, "Boss")
    local queueData = scope:KeyOf(eventStates.PlayerData, "QueueData")
    local totalClears = scope:TKeyOf(Dependencies.PlayerData, { "Stats", script.Name .. "Bosses" }, 0)

    local hasBounty = scope:Computed(function(use)
        return use(enemyData) ~= nil and use(queueData) ~= nil
    end)
    local canRoll = scope:Computed(function(use)
        local remainingProgress = use(eventStates.RemainingProgress) or 0
        return remainingProgress > 0 and not use(hasBounty)
    end)

    local difficultyLevel = scope:TKeyOf(enemyData, { "Difficulty" }, 1)
    local difficultyName = scope:Switch(difficultyLevel)({
        Default = "Rare",
        [2] = "Legendary",
        [3] = "Secret"
    })

    local difficultyRewards = scope:TKeyOf(eventStates.Info, { "Difficulties", difficultyLevel, "Rewards" }, {})
    local rerollPrice = scope:TKeyOf(eventStates.Info, { "RerollCost" }, 5_000)

    local mapStates = scope:QueueDataProcessor(queueData)
    local enemyStates = scope:EnemyProcessor({ Asset = scope:TKeyOf(enemyData, { "ModelName" }, "Template") })

    local healthBarData = scope:Computed(function(use)
        local enemyData = use(enemyData) or {}
        local health = enemyData.Health or 1
        local difficulty = enemyData.Difficulty or 1
        local output = table.clone(enemyData)

        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.GetBossMaxHealth then
            output.MaxHealth = eventInfo:GetBossMaxHealth(enemyData)
            output.Health = eventInfo:GetBossHealth(enemyData)
        end

        output.Name = "Health"
        return output
    end)

    -- Styling
    local intro = scope:Intro(6)
    local _osClock = scope:OsClock(false)
    local primaryColor = Colors.DragonYellow

    local difficultyGradient = scope:Switch(difficultyName)(Colors.Gradients)
    local difficultyColor = scope:TKeyOf(difficultyGradient, { "Keypoints", 1, "Value" }, Colors.White)
    local fillTransparency = scope:Spring(scope:Value(1), 4)
    local gradient = difficultyGradient

    table.insert(
        scope,
        task.spawn(function()
            while true do
                fillTransparency:setPosition(1)
                fillTransparency:addVelocity(-3)
                task.wait(2)
            end
        end)
    )
    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function promptRerollConfirmation(): boolean
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Reroll Confirmation",
            Icon = Images.Icons_26px.Change,
            Text = "Are you sure you would like to reroll this Secret-rarity bounty?",
            SubText = "This is the highest rarity you can roll!",
            DelayTime = 0.5,

            AcceptText = "Reroll Bounty",
            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function rollBounty()
        Actions.FireEventReplica(peek(eventStates.EventId), "Roll")
    end

    local function rerollBounty(): boolean
        local skipSecret = false

        if peek(difficultyName) == "Secret" then
            skipSecret = promptRerollConfirmation()
            if not skipSecret then
                return
            end
        end

        Actions.FireEventReplica(peek(eventStates.EventId), "Reroll", skipSecret)
    end
    local function viewGamemode()
        Actions.ViewGamemode(peek(mapStates.Gamemode), peek(mapStates.MapName), peek(mapStates.ActName))
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, -64), UDim.new(0, 64), intro),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 16),

                Content = {
                    Title = scope:Block({
                        Padding = UDim.new(0, 16),
                        ZIndex = 10,

                        [Children] = {
                            scope:DragonHighlight2Text({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = eventStates.DisplayName,
                                TextSize = 96,
                                HasDecal = true,
                                LayoutOrder = 10,
                                ZIndex = 10
                            }),
                            Timer = scope:EventTimer({
                                EventStates = eventStates,
                                TextSize = 32,
                                FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
                            })
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if not use(eventStates.HasDescriptions) then
                            return
                        end

                        return scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Theme = eventStates.Frame,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 16),
                                    PaddingBottom = UDim.new(0, 16)
                                },
                                scope:EventDescription({
                                    EventStates = eventStates,
                                    TextSize = 26,
                                    TextTransparency = 0,
                                    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left
                                }),
                                Labels = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 64),

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 32),
                                            PaddingRight = UDim.new(0, 32)
                                        },
                                        Timer = scope:ThemedBlock({
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, -4),
                                            BackgroundColor3 = primaryColor,
                                            BackgroundTransparency = 0.75,
                                            Theme = eventStates.Frame,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 6),
                                                    PaddingBottom = UDim.new(0, 6)
                                                },
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Resets In",
                                                    TextSize = 26,
                                                    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
                                                }),
                                                scope:DragonPrimaryText({
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local osTime = use(osTime) or os.time()
                                                        local day = 24 * 60 * 60
                                                        local timeElapsed = osTime % day
                                                        local timeLeft = day - timeElapsed
                                                        local formattedTime = Utils.formatTimeHMS(timeLeft)
                                                        return formattedTime
                                                    end),
                                                    TextSize = 36,
                                                    LayoutOrder = 10
                                                })
                                            }
                                        }),
                                        Progress = scope:ThemedBlock({
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, -4),
                                            BackgroundColor3 = primaryColor,
                                            BackgroundTransparency = 0.75,
                                            Theme = eventStates.Frame,
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 6),
                                                    PaddingBottom = UDim.new(0, 6)
                                                },
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Bounties Left",
                                                    TextSize = 26,
                                                    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
                                                }),
                                                scope:DragonPrimaryText({
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local remainingProgress = use(eventStates.RemainingProgress)
                                                            or 1
                                                        local maxProgress = use(eventStates.MaxProgress) or 1
                                                        return Utils.transparency(
                                                            Utils.formatNumber(remainingProgress),
                                                            0
                                                        ) .. ` / {Utils.formatNumber(
                                                            maxProgress
                                                        )}`
                                                    end),
                                                    TextSize = 36,
                                                    LayoutOrder = 10
                                                })
                                            }
                                        }),
                                        Total = scope:ThemedBlock({
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, -4),
                                            BackgroundColor3 = primaryColor,
                                            BackgroundTransparency = 0.75,
                                            Theme = eventStates.Frame,
                                            LayoutOrder = 20,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 6),
                                                    PaddingBottom = UDim.new(0, 6)
                                                },
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Total Cleared",
                                                    TextSize = 26,
                                                    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
                                                }),
                                                scope:DragonPrimaryText({
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local totalClears = use(totalClears) or 0
                                                        return Utils.formatNumber(totalClears)
                                                    end),
                                                    TextSize = 36,
                                                    LayoutOrder = 10
                                                })
                                            }
                                        })
                                    }
                                })
                            },
                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(560, math.huge)
                                }
                            }
                        })
                    end)
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Content = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasBounty) then
                    return
                end
                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 24),
                    LayoutOrder = 10,
                    ZIndex = 10,

                    [Children] = {
                        Stage = scope:Block({
                            Size = UDim2.fromScale(0.45, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 24),

                            [Children] = {
                                BossInfo = scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    BottomLeftRadius = UDim.new(),
                                    BottomRightRadius = UDim.new(),
                                    TopLeftRadius = Constants.CornerRadius.Block,
                                    TopRightRadius = Constants.CornerRadius.Block,
                                    Padding = UDim.new(0, 12),
                                    LayoutOrder = 10,

                                    Content = {
                                        Name = scope:DragonHighlight1Text({
                                            Text = enemyStates.DisplayName,
                                            TextSize = 64,
                                            LayoutOrder = 10
                                        }),
                                        Rarity = scope:ThemedBlock({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Theme = "Ink",

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 6),
                                                    PaddingBottom = UDim.new(0, 6)
                                                },
                                                scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = scope:Output(string.format, "%s Boss", difficultyName),
                                                    TextSize = 36,
                                                    TextGradient = scope:Switch(difficultyName)(Colors.Gradients),
                                                    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
                                                })
                                            }
                                        })
                                    }
                                }),
                                scope:BossHealthBar({
                                    Size = UDim2.fromScale(1, 0),
                                    EnemyStates = scope:GameEnemyProcessor({ Data = healthBarData }),
                                    TextSize = 18,
                                    BarHeight = 10,
                                    ShieldIconHeight = 48,
                                    HidePreviewIcon = true,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    LayoutOrder = 20,

                                    [Keys.Tooltip] = false,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                        },
                                        scope:New "UIScale" {
                                            Scale = 1.3
                                        }
                                    }
                                })
                            }
                        }),
                        Footer = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 128),

                            [Children] = {
                                Location = scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                    Padding = UDim.new(0, 12),
                                    Theme = eventStates.Frame,
                                    LayoutOrder = 30,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 2),
                                            PaddingBottom = UDim.new(0, 12)
                                        },
                                        Header = scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            BottomLeftRadius = UDim.new(),
                                            BottomRightRadius = UDim.new(),
                                            TopLeftRadius = Constants.CornerRadius.Block,
                                            TopRightRadius = Constants.CornerRadius.Block,
                                            Theme = eventStates.Frame,
                                            BackgroundColor3 = primaryColor,
                                            BackgroundTransparency = 0.75,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:DragonPrimaryText({
                                                    Text = "Spawn Location",
                                                    TextSize = 32
                                                })
                                            }
                                        }),
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:GamemodeBannerButton({
                                                    MapStates = mapStates,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    DisplayType = "Compact",

                                                    [OnEvent("Activated")] = viewGamemode
                                                })
                                            }
                                        })
                                    },
                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Rewards = scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    Padding = UDim.new(0, 12),
                                    Theme = eventStates.Frame,
                                    LayoutOrder = 30,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 2),
                                            PaddingBottom = UDim.new(0, 12)
                                        },
                                        Header = scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            BottomLeftRadius = UDim.new(),
                                            BottomRightRadius = UDim.new(),
                                            TopLeftRadius = Constants.CornerRadius.Block,
                                            TopRightRadius = Constants.CornerRadius.Block,
                                            Theme = eventStates.Frame,
                                            BackgroundColor3 = primaryColor,
                                            BackgroundTransparency = 0.75,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:DragonPrimaryText({
                                                    Text = "Defeat Rewards",
                                                    TextSize = 32
                                                })
                                            }
                                        }),
                                        scope:StyledVirtualScroller({
                                            Size = UDim2.fromScale(1, 0),
                                            ScrollingDirection = Enum.ScrollingDirection.X,
                                            Theme = "Black",
                                            LayoutOrder = 50,

                                            Rewards = difficultyRewards,
                                            ItemHeight = 64,
                                            SlotSize = 64,
                                            FillFromEnd = true,

                                            ScrollingFrameConstructor = Components.VirtualRewardScroller,
                                            StyledBlockConstructor = Components.ThemedBlock
                                        })
                                    },
                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill,
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    }
                                })
                            }
                        })
                    }
                })
            end),
            Actions = scope:EventActions({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                EventStates = eventStates,
                Padding = UDim.new(0, -16),
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                ButtonComponent = Components.DragonPrimaryButton,
                NotificationIconComponent = Components.DragonTag,
                LayoutOrder = 100,

                Content = {
                    Reroll = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasBounty) then
                            return
                        end

                        return scope:BuyButton({
                            Size = UDim2.fromOffset(280, 64),
                            BuyText = "Reroll",
                            TextSize = 24,
                            Currency = "Gold",
                            Price = rerollPrice,
                            Gradient = eventStates.Gradient,
                            PaddingLeft = UDim.new(0, 32),
                            PaddingRight = UDim.new(0, 32),
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            ButtonComponent = Components.DragonPrimaryButton,
                            LayoutOrder = 1000,
                            ZIndex = 10,

                            [OnEvent("Activated")] = rerollBounty
                        })
                    end),

                    Roll = scope:Computed(function(use, scope: typeof(scope))
                        if not use(canRoll) then
                            return
                        end

                        return scope:DragonPrimaryButton({
                            Size = UDim2.fromOffset(320, 80),
                            Text = "Roll Bounty",
                            TextSize = 26,
                            Gradient = eventStates.Gradient,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            Tag = "Click Here!",
                            LayoutOrder = 1000,
                            ZIndex = 10,

                            [OnEvent("Activated")] = rollBounty
                        })
                    end)
                }
            })
        },
        Styling = {
            Model = scope:Frame({
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.8, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                [Children] = scope:ViewportModel({
                    Size = UDim2.new(1, 24, 1, 24),
                    Model = enemyStates.Model,
                    Offset = scope:Computed(function(use, scope: typeof(scope))
                        local intro = use(intro)
                        local yPos = (1 - intro) * -1
                        local introRotation = (1 - intro) * 1
                        local rotation = CFrame.fromOrientation(0, -0.25 + introRotation, 0)
                        return CFrame.new(0, yPos, 0) * rotation
                    end),
                    OutlineColor = scope:Switch(hasBounty)({
                        Default = Colors.Gray,
                        [true] = difficultyColor
                    }),
                    OutlineTransparency = 0,
                    FillColor = scope:Switch(hasBounty)({
                        Default = Colors.Black,
                        [true] = difficultyColor
                    }),
                    FillTransparency = scope:Switch(hasBounty)({
                        Default = 0,
                        [true] = fillTransparency
                    }),
                    Distance = scope:Lerp(5.5, 4.5, intro),

                    [Keys.Parallax] = true
                })
            }),
            scope:Shine({
                Size = UDim2.fromScale(2.5, 2.5),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.25,
                ZIndex = -10,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            }),
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = difficultyColor,
                BackgroundTransparency = 0.85,
                ZIndex = -5,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            })
        },
        Overlay = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = intro,
                ZIndex = 10
            },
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
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
