local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    OnDonate: () -> (),
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)
    local guildStates = props.GuildStates

    -- States
    local itemStates = scope:ItemProcessor({
        Asset = "Gold"
    })
    local hasInsufficientGold = scope:Computed(function(use, scope: typeof(scope))
        local ownedGold = use(itemStates.OwnedAmount) or 0
        local minimum = use(guildStates.MinimumDonationAmount)
        return ownedGold < minimum
    end)

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 120),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            Balance = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, -6),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 24),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Vault Balance",
                        TextSize = 24,
                        TextGradient = Colors.Gradients.Gold,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        ZIndex = 10
                    }),
                    scope:ItemLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local gold = use(guildStates.VaultGold) or 0

                            if gold > 999_999 then
                                return Utils.convertNumber(gold, 3)
                            end

                            return Utils.formatNumber(gold)
                        end),
                        TextSize = 40,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        Item = "Gold",
                        IconSize = UDim2.fromOffset(48, 48),
                        LayoutOrder = 10
                    })
                }
            }),
            Content = scope:StyledBlock({
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24),
                        PaddingTop = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 24)
                    },
                    Donated = scope:StyledBlock({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, -2),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "You've donated",
                                TextSize = 22,
                                TextGradient = Colors.Gradients.Gold,
                                GradientRotation = 90,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                GlowTransparency = 0.75,
                                ZIndex = 10
                            }),
                            scope:ItemLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local gold = use(guildStates.LocalMemberStates.Gold) or 0

                                    if gold > 999_999 then
                                        return Utils.convertNumber(gold, 3)
                                    end

                                    return Utils.formatNumber(gold)
                                end),
                                TextSize = 28,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                Item = "Gold",
                                IconSize = UDim2.fromOffset(28, 28),
                                LayoutOrder = 10
                            })
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.25,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = UDim.new(0, 6)
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Transparency = 0.25,
                                CornerRadius = UDim.new(0, 6)
                            })
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(0, 240, 1, 0),
                        Text = scope:Switch(hasInsufficientGold)({
                            [false] = "Donate Gold",
                            [true] = scope:Computed(function(use, scope: typeof(scope))
                                local minimum = use(guildStates.MinimumDonationAmount)
                                local displayName = use(itemStates.Name)
                                return `Minimum {Utils.formatNumber(minimum)} {displayName}`
                            end)
                        }),
                        TextSize = 24,
                        Gradient = Colors.Gradients.Gold,
                        Disabled = hasInsufficientGold,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = props.OnDonate
                    })
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.new(1, -4, 1, -4),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = 0.5,
                    CornerRadius = props.CornerRadius,
                    CornerPosition = Vector2.new(1, 0.5)
                })
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = Colors.Gradients.Legendary
                    },
                    scope:Shine({
                        Size = UDim2.fromOffset(560, 560),
                        Position = UDim2.fromScale(0.2, 0),
                        AnchorPoint = Vector2.new(0.5, 0.65),
                        Gradient = Colors.Gradients.Legendary,
                        GradientRotation = -90
                    }),
                    scope:DirectionalSpecks({
                        Size = UDim2.fromScale(1, 1),
                        Gradient = Colors.Gradients.Legendary,
                        Direction = Vector2.xAxis,
                        Count = 24,
                        ClipsDescendants = true,
                        ZIndex = 10
                    })
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Transparency = 0.5,
                Color = Colors.White,
                CornerRadius = props.CornerRadius,

                [Children] = scope:New "UIGradient" {
                    Color = Colors.Gradients.Legendary
                }
            })
        },
        Overlay = {
            scope:ShineSwipe({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,
                Gradient = Colors.Gradients.Legendary,
                Rotation = -90,
                Lifetime = 1,
                CornerRadius = props.CornerRadius
            })
        }
    })
end
