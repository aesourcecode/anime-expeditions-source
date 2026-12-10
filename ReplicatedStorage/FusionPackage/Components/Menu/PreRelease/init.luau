local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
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

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    InnerGlowBlock = require(Package.Components.Base.StyledBlock.InnerGlow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    LockCamera = require(Package.Components.Camera.LockCamera),
    Checkered = require(Package.Components.Patterns.Checkered),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    RewardProcessor = require(Package.Components.Processors.Reward),
    EventProcessor = require(Package.Components.Processors.Event),
    AFKChamberProcessor = require(Package.Components.Processors.AFKChamber),
    GamepassButton = require(Package.Components.Menu.Store.GamepassButton),
    PremiumButton = require(Package.Components.Menu.Store.PremiumButton),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EarlyAccessButton = require(script.EarlyAccessButton),
    RewardButton = require(script.RewardButton)
}

type Properties = {
    Parent: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local osTime = scope:ServerTime()
    local sessionData = scope:KeyOf(Dependencies.SessionData, "PreReleaseChamber")
    local eventStates = scope:EventProcessor({ EventId = "PreRelease" })
    local baseInterval = scope:KeyOf(eventStates.Info, "RewardInterval")

    local afkStates = scope:AFKChamberProcessor()
    local chamberStates = Utils.merge(afkStates, {
        GainedRewards = scope:KeyOf(sessionData, "Rewards"),
        StartTime = scope:KeyOf(sessionData, "StartTime"),

        Milestones = scope:KeyOf(eventStates.Info, "Milestones"),
        BaseRewards = scope:KeyOf(eventStates.Info, "BaseRewards"),
        RewardInterval = scope:Computed(function(use, scope: typeof(scope))
            local chamberBoost = use(afkStates.ChamberBoost) or 0
            local baseInterval = use(baseInterval) or 1
            return baseInterval * (1 - chamberBoost)
        end),

        -- Release Time (Based on EA or not)
        ReleaseTime = scope:KeyOf(eventStates.Info, "ReleaseTime"),
        EarlyAccessTime = scope:KeyOf(eventStates.Info, "EarlyAccessTime"),
        EarlyAccessPlusTime = scope:KeyOf(eventStates.Info, "EarlyAccessPlusTime")
    })

    local hasEarlyAccess = scope:IsValid(scope:KeyOf(Dependencies.TitleData, "EarlyAccessTitle"))
    local hasEarlyAccessPlus = scope:IsValid(scope:KeyOf(Dependencies.TitleData, "EarlyAccessPlusTitle"))

    local playerAccessTime = scope:Computed(function(use, scope: typeof(scope))
        local dateKey = "ReleaseTime"

        local hasEarlyAccessPlus = use(hasEarlyAccessPlus)
        local hasEarlyAccess = use(hasEarlyAccess)

        if hasEarlyAccessPlus then
            dateKey = "EarlyAccessPlusTime"
        elseif hasEarlyAccess then
            dateKey = "EarlyAccessTime"
        end
        return use(chamberStates[dateKey])
    end)

    -- Removes entries with Chance & marks as "RandomItem"
    local displayedBaseRewards = scope:Computed(function(use, scope: typeof(scope))
        local baseRewards = use(chamberStates.BaseRewards) or {}
        local guaranteed = {}
        local totalChance, totalEntries = 0, {}

        for _, entry in baseRewards do
            if entry.Chance then
                totalChance += entry.Chance
                table.insert(totalEntries, entry)
            else
                table.insert(guaranteed, entry)
            end
        end

        if totalChance > 0 then
            table.insert(guaranteed, {
                Asset = "RandomItem",
                Amount = 1,
                Chance = totalChance,
                Entries = totalEntries
            })
        end

        return guaranteed
    end)

    local savedTime = scope:KeyOf(eventStates.PlayerData, "TotalTime")
    local timeAccumulated = scope:Computed(function(use, scope: typeof(scope))
        local startTime = use(chamberStates.StartTime) or 0
        local savedTime = use(savedTime) or 0
        local osTime = use(osTime) or 0
        return savedTime + (osTime - startTime)
    end)

    local timeUntilAccess = scope:Computed(function(use, scope: typeof(scope))
        local accessTime = use(playerAccessTime)
        if not accessTime then
            return math.huge
        end

        local osTime = use(osTime) or os.time()
        return accessTime - osTime
    end)
    local hasAccess = scope:IsLessThan(timeUntilAccess, 1)

    local timeUntilEarlyAccess = scope:Computed(function(use, scope: typeof(scope))
        local accessTime = use(chamberStates.EarlyAccessTime)
        if not accessTime then
            return math.huge
        end

        local osTime = use(osTime) or os.time()
        return accessTime - osTime
    end)
    local isEarlyAccessPurchasable = scope:IsLessThan(timeUntilEarlyAccess, 1)

    scope:LockCamera()

    -- Styling
    local intro = scope:Intro(12)
    local component = scope:Value()
    local inputPosition = scope:InputPosition(component)
    local deviceScale = scope:DeviceScale(nil, 1)

    local gradient = Colors.Gradients.YutaMagenta
    local textGradient = Colors.Gradients.YutaMagentaWhite

    -- Functions
    local function onEnterGame()
        Actions.AFKChamber_ReturnToLobby()
    end

    scope:ViewportGui({
        Transparency = 0,
        Brightness = 2,
        Distance = 10,

        [Children] = {
            scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = "rbxassetid://128187011659459",
                ImageTransparency = 0.85,
                BackgroundColor3 = Colors.DarkerGray,
                BackgroundTransparency = 0,
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = -100
            }),
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                ZIndex = -90,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            }),
            scope:Checkered({
                ImageColor3 = Colors.White,
                ImageTransparency = 0.8,

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            }),
            scope:Shine({
                Size = scope:Lerp(UDim2.fromScale(2, 2), UDim2.fromScale(2, 2), intro),
                Position = UDim2.fromScale(0.5, 0.0),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Transparency = scope:Lerp(1, 0.75, intro),
                Gradient = gradient,
                ZIndex = 10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            Layer1 = scope:New "Frame" {
                Size = UDim2.fromScale(1.1, 1.1),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(2, 1, intro)
                    },
                    scope:Frame({
                        Size = UDim2.new(0, 640, 1.5, 0),
                        Rotation = 45,
                        Position = UDim2.fromScale(0.05, 0.1),
                        AnchorPoint = Vector2.new(0.5, 0.6),
                        BackgroundTransparency = scope:Lerp(1, 0.75, intro),
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    }),
                    scope:Frame({
                        Size = UDim2.new(0, 640, 1.5, 0),
                        Rotation = -45,
                        Position = UDim2.fromScale(0.95, 0.1),
                        AnchorPoint = Vector2.new(0.5, 0.6),
                        BackgroundTransparency = scope:Lerp(1, 0.75, intro),
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    })
                }
            },
            Layer2 = scope:New "Frame" {
                Size = UDim2.fromScale(1.05, 1.05),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.025, 0.5 + inputPosition.Y * 0.025)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.5, 1, intro)
                    },
                    scope:Frame({
                        Size = UDim2.new(0, 640, 1.5, 0),
                        Rotation = 30,
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.6),
                        BackgroundTransparency = scope:Lerp(1, 0.75, intro),
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    }),
                    scope:Frame({
                        Size = UDim2.new(0, 640, 1.5, 0),
                        Rotation = -30,
                        Position = UDim2.fromScale(1, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.6),
                        BackgroundTransparency = scope:Lerp(1, 0.75, intro),
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    })
                }
            },
            scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = Images.VignetteOverlay,
                ImageColor3 = Colors.Black,
                ZIndex = 100
            })
        }
    })

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,

        [Children] = component:set(scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Padding = UDim.new(0, 24),
            Parent = props.Parent,

            Content = {
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 64)
                        },
                        scope:LogoVector({
                            Size = UDim2.fromOffset(640, 640),
                            Position = UDim2.fromScale(0.5, 0.4),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageTransparency = 0,
                            ImageGradient = gradient,
                            GradientRotation = 90
                        })
                    }
                }),
                Text = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    LayoutOrder = 10,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "[Pre-Release Event]",
                            TextSize = 40,
                            TextGradient = textGradient,
                            LayoutOrder = 10
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Earn FREE rewards while you wait for release!\nThe longer you AFK, the more rewards you’ll earn!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            LayoutOrder = 20
                        })
                    }
                }),
                Release = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    LayoutOrder = 15,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Timer = scope:Computed(function(use, scope: typeof(scope))
                            if not use(hasAccess) then
                                return scope:StyledBlock({
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, -2),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 6),
                                            PaddingBottom = UDim.new(0, 6),
                                            PaddingLeft = UDim.new(0, 64),
                                            PaddingRight = UDim.new(0, 64)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use)
                                                local hasEarlyAccessPlus = use(hasEarlyAccessPlus)
                                                local hasEarlyAccess = use(hasEarlyAccess)

                                                if hasEarlyAccessPlus then
                                                    return "Your Early Access Plus begins in:"
                                                elseif hasEarlyAccess then
                                                    return "Your Early Access begins in:"
                                                end
                                                return "Game Release in:"
                                            end),
                                            TextSize = 24,
                                            TextWrapped = true,
                                            TextGradient = textGradient,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local timeUntilAccess = use(timeUntilAccess) or 1

                                                if timeUntilAccess == math.huge then
                                                    return "..."
                                                end

                                                if timeUntilAccess > 0 then
                                                    return Utils.formatTime(timeUntilAccess, 3)
                                                end
                                                return "Released!"
                                            end),

                                            TextSize = 36,
                                            LayoutOrder = 10
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 0.75,

                                            [Children] = scope:New "UIGradient" {
                                                Color = gradient,
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 1),
                                                    NumberSequenceKeypoint.new(0.2, 0),
                                                    NumberSequenceKeypoint.new(0.8, 0),
                                                    NumberSequenceKeypoint.new(1, 1)
                                                })
                                            }
                                        },
                                        BuyEarlyAccess = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(isEarlyAccessPurchasable) then
                                                return
                                            end

                                            return scope:EarlyAccessButton({
                                                Position = UDim2.fromScale(1, 0.5),
                                                AnchorPoint = Vector2.new(0, 0.5),

                                                OnPurchase = Actions.StorePurchaseProduct
                                            })
                                        end)
                                    }
                                })
                            end
                        end),
                        Enter = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasAccess) then
                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(320, 80),
                                    Text = "Enter Game",
                                    TextSize = 32,
                                    Gradient = Colors.Gradients.Green,
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = onEnterGame
                                })
                            end
                        end)
                    }
                }),
                Footer = scope:StyledBlock({
                    Size = UDim2.new(1, 0, 0, 540),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 20,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 16),
                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), true),
                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 16), true)
                        },
                        Content = scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 16),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Stats = scope:Block({
                                    Size = UDim2.new(1, 0, 0, 56),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                    Padding = UDim.new(0, 24),

                                    [Children] = {
                                        scope:InnerGlowBlock({
                                            Size = UDim2.fromScale(1, 1),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            Gradient = gradient,
                                            LayoutOrder = -10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 24),
                                                    PaddingRight = UDim.new(0, 24)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = `Total Time`,
                                                    TextSize = 24,
                                                    TextTransparency = 0.25,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                    LayoutOrder = 10,

                                                    [Children] = scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    }
                                                }),
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local timeAccumulated = use(timeAccumulated) or 0
                                                        return Utils.transparency(
                                                            Utils.formatTimeHMS(timeAccumulated),
                                                            0
                                                        )
                                                    end),
                                                    TextSize = 32,
                                                    TextGradient = textGradient,
                                                    TextTransparency = 0.25,
                                                    TextXAlignment = Enum.TextXAlignment.Right,
                                                    LayoutOrder = 10
                                                })
                                            }
                                        }),
                                        scope:ForPairs(
                                            scope:StableKeys(displayedBaseRewards),
                                            function(use, scope: typeof(scope), index: number)
                                                local baseEntry = scope:KeyOf(displayedBaseRewards, index)
                                                local gainedEntry = scope:KeyOf(chamberStates.GainedRewards, index)

                                                local baseStates = scope:RewardProcessor(baseEntry)
                                                local _gainedStates = scope:RewardProcessor(gainedEntry)
                                                local itemStates = scope:ItemProcessor(baseStates)

                                                local isRandomItem = scope:IsEqual(baseStates.Asset, "RandomItem")

                                                return index,
                                                    scope:InnerGlowBlock({
                                                        Size = UDim2.fromScale(1, 1),
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        Padding = UDim.new(0, 8),
                                                        Gradient = gradient,
                                                        LayoutOrder = index,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 48),
                                                                PaddingRight = UDim.new(0, 24)
                                                            },
                                                            scope:StyledTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    if use(isRandomItem) then
                                                                        return ""
                                                                    end
                                                                    local amount = use(itemStates.OwnedAmount) or 0
                                                                    return Utils[amount > 9_999 and "convertNumber" or "formatNumber"](
                                                                        amount,
                                                                        2
                                                                    )
                                                                end),
                                                                TextSize = 32,
                                                                TextGradient = textGradient,
                                                                -- TextWrapped = true,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                LayoutOrder = 10,

                                                                [Children] = scope:New "UIFlexItem" {
                                                                    FlexMode = Enum.UIFlexMode.Fill
                                                                }
                                                            }),
                                                            scope:StyledTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local chance = use(baseStates.Chance)
                                                                    local amount = use(baseStates.Amount)
                                                                    local rewardInterval =
                                                                        use(chamberStates.RewardInterval)
                                                                    local formattedTime =
                                                                        Utils.formatTime(rewardInterval, 2, "Short")
                                                                    local formattedAmount = Utils.transparency(
                                                                        Utils.weight(amount, "ExtraBold"),
                                                                        0
                                                                    )
                                                                    local formattedChance = Utils.transparency(
                                                                        Utils.weight(chance, "ExtraBold"),
                                                                        0
                                                                    )

                                                                    if use(isRandomItem) then
                                                                        return `{formattedChance}% every {formattedTime}`
                                                                    end

                                                                    return `+{formattedAmount} every {formattedTime}`
                                                                end),
                                                                TextSize = 24,
                                                                TextTransparency = 0.25,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.Bold
                                                                ),
                                                                LayoutOrder = 10
                                                            })
                                                        },
                                                        Overlay = {
                                                            scope:AssetIcon({
                                                                Size = UDim2.fromScale(1.4, 1.4),
                                                                Position = UDim2.fromScale(0, 0.5),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                Asset = baseStates.Asset
                                                            }),
                                                            Tooltip = scope:Frame({
                                                                Size = UDim2.fromScale(1.25, 1.25),
                                                                Position = UDim2.fromScale(0.5, 0.5),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                BackgroundTransparency = 1,

                                                                [Keys.Tooltip] = scope:AssetTooltip({
                                                                    AssetStates = itemStates,
                                                                    Asset = baseStates.Asset,
                                                                    Data = baseEntry
                                                                })
                                                            })
                                                        }
                                                    })
                                            end
                                        )
                                    }
                                }),
                                Rewards = scope:StyledVirtualScroller({
                                    Size = UDim2.fromScale(1, 0),
                                    Gradient = gradient,
                                    LayoutOrder = 10,

                                    ItemCount = scope:Length(chamberStates.Milestones),
                                    ItemHeight = 280,
                                    ItemPadding = 12,
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    UIScale = deviceScale,

                                    PaddingTop = UDim.new(0, 16),
                                    PaddingBottom = UDim.new(0, 16),
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16),
                                    StyledBlockConstructor = Components.InnerGlowBlock,

                                    RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                        local scope = innerScope(scope, Fusion, State, Components)

                                        local rewardInfo = scope:KeyOf(chamberStates.Milestones, index)
                                        local timeRequired = scope:KeyOf(rewardInfo, "Time")
                                        local rewardEntry = scope:KeyOf(rewardInfo, "Reward")

                                        local timeLeft = scope:Computed(function(use, scope: typeof(scope))
                                            local timeAccumulated = use(timeAccumulated) or 0
                                            local timeRequired = use(timeRequired) or 0
                                            return timeRequired - timeAccumulated
                                        end)
                                        local isLocked = scope:Computed(function(use)
                                            return not use(hasEarlyAccessPlus) and use(timeLeft) > 0
                                        end)

                                        local claimedKey = scope:Output(tostring, index)
                                        local isClaimed = scope:IsValid(
                                            scope:KeyOf(eventStates.PlayerData, "ClaimedMilestones", claimedKey)
                                        )

                                        return scope:RewardButton({
                                            Size = UDim2.new(0, 280, 1, 0),
                                            Title = scope:Computed(function(use, scope: typeof(scope))
                                                local timeRequired = use(timeRequired) or 0
                                                return `{Utils.formatTime(timeRequired, 2, "Short")} Reward`
                                            end),

                                            Subtitle = "PRE-RELEASE REWARD",
                                            TitleGradient = textGradient,
                                            Gradient = gradient,
                                            Reward = rewardEntry,
                                            Claimed = isClaimed,
                                            Locked = isLocked,
                                            LockedText = scope:Computed(function(use, scope: typeof(scope))
                                                local timeLeft = use(timeLeft) or 0
                                                if timeLeft > 0 then
                                                    return Utils.formatTimeHMS(timeLeft)
                                                end
                                                return ""
                                            end),

                                            [OnEvent("Activated")] = function()
                                                if peek(isLocked) then
                                                    return
                                                end
                                                Actions.PreRelease_ClaimMilestone(peek(index))
                                            end
                                        })
                                    end,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        }),
                        Right = scope:Block({
                            Size = UDim2.new(0, 480, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            VerticalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 16),
                            LayoutOrder = 20,

                            [Children] = {
                                VIP = scope:Computed(function(use, scope: typeof(scope))
                                    local productStates = scope:ProductProcessor({
                                        Asset = "VipGamepass"
                                    })
                                    local chamberBoost = scope:KeyOf(productStates.Effects, "AFKChamberBoost")

                                    return scope:GamepassButton({
                                        Size = UDim2.new(1, 0, 0, 0),
                                        ProductStates = productStates,
                                        Tag = scope:Output(string.format, "Earn rewards %i%% faster!", chamberBoost),
                                        Shining = true
                                    })
                                end),
                                Premium = scope:Computed(function(use, scope: typeof(scope))
                                    local productStates = scope:ProductProcessor({
                                        Asset = "RobloxPremium"
                                    })
                                    local chamberBoost = scope:KeyOf(productStates.Effects, "AFKChamberBoost")

                                    return scope:PremiumButton({
                                        Size = UDim2.new(1, 0, 0, 0),
                                        Tag = scope:Output(string.format, "Earn rewards %i%% faster!", chamberBoost),
                                        Shining = true,
                                        LayoutOrder = 10
                                    })
                                end)
                            }
                        })
                    },
                    Styling = {
                        scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.1,
                            BackgroundColor3 = Colors.Black,

                            [Children] = scope:New "UIGradient" {
                                Rotation = 90
                            }
                        }),
                        scope:UnitViewportDisplay({
                            Size = UDim2.fromOffset(640, 640),
                            Position = UDim2.new(0, 96, 0.5, 0),
                            AnchorPoint = Vector2.new(0, 1),
                            Asset = "YutaEVO",
                            OutlineTransparency = 0,
                            OutlineColor = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                            LightColor = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                            RarityAuraEnabled = false,
                            Distance = 5,
                            Scale = 0.5,
                            MaxScale = 0.5
                        })
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        }
                    }
                })
            },
            Styling = {
                scope:DirectionalSpecks({
                    Gradient = scope:Output(Utils.overlay, gradient),
                    Direction = Vector2.yAxis,
                    Transparency = 0,
                    Count = 24,
                    ClipsDescendants = true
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
        }))
    })
end
