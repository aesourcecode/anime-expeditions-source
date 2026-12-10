local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

type Properties = PromptWindow.Properties & {
    BannerName: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Rates: Fusion.UsedAs<Types.BannerRates?>,
    Settings: Fusion.UsedAs<{}>,
    OnChange: (rarity: string, isShiny: boolean, newValue: boolean) -> nil,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 0),
    Padding = UDim.new(0, 12),
    HideCloseButton = true,
    NextStackOrder = true
}
local BLACKLISTED_RARITIES = {
    Secret = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            Header = scope:PromptHeader({
                Text = "Banner Settings",

                [Children] = {
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local bannerName = use(props.BannerName)
                            return `{bannerName} Banner`
                        end),
                        TextSize = 20,
                        TextGradient = props.Gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                -- Size = UDim2.new(1, 0, 0, 400), BackgroundTransparency = 1,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        { false, true },
                        function(use, scope: typeof(scope), index: number, isShiny: boolean)
                            return index,
                                {
                                    Label = scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Switch(isShiny)({
                                            [false] = "Unit Auto Sell",
                                            [true] = "Shiny Auto Sell"
                                        }),
                                        TextSize = 20,
                                        TextGradient = props.Gradient,
                                        GradientRotation = 90,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = index * 10
                                    }),
                                    Rarities = scope:StyledBlock({
                                        Size = UDim2.new(1, 0, 0, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Top,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        Padding = UDim.new(0, 8),
                                        Wraps = true,
                                        LayoutOrder = index * 10 + 1,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 12),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:ForPairs(
                                                scope:Fallback(props.Rates, {}),
                                                function(use, scope: typeof(scope), rarity: string)
                                                    return rarity,
                                                        scope:Computed(function(use, scope: typeof(scope))
                                                            if not BLACKLISTED_RARITIES[rarity] then
                                                                local settingKey = if isShiny
                                                                    then `{rarity}Shiny`
                                                                    else rarity
                                                                local isSelected =
                                                                    scope:KeyOf(props.Settings, settingKey)

                                                                return scope:PrimaryButton({
                                                                    Size = UDim2.new(0.5, -4, 0, 48),
                                                                    Text = rarity,
                                                                    Color = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if not use(isSelected) then
                                                                            return Colors.Gray
                                                                        end
                                                                        return Colors.Red
                                                                    end),
                                                                    TextSize = 22,
                                                                    LayoutOrder = Constants.OrderedRarities[rarity]
                                                                        or 0,

                                                                    [Keys.Tooltip] = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        local label = if use(isSelected)
                                                                            then "Enabled"
                                                                            else "Disabled"
                                                                        return `Auto Sell {rarity} {Utils.transparency(
                                                                            `({label})`,
                                                                            0.5
                                                                        )}`
                                                                    end),

                                                                    [OnEvent("Activated")] = function()
                                                                        props.OnChange(
                                                                            rarity,
                                                                            isShiny,
                                                                            not peek(isSelected)
                                                                        )
                                                                    end
                                                                })
                                                            end
                                                        end)
                                                end
                                            )
                                        },
                                        Styling = {
                                            Fill = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundTransparency = 0,
                                                BackgroundColor3 = Colors.DarkerGray,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = UDim.new(0, 8)
                                                    }
                                                }
                                            },
                                            scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                Color = Colors.DarkGray,
                                                CornerRadius = UDim.new(0, 8),
                                                ZIndex = 10
                                            })
                                        }
                                    })
                                }
                        end
                    )
                }
            }),
            Footer = scope:PromptFooter({
                Content = scope:PrimaryButton({
                    Size = UDim2.fromOffset(200, 56),
                    Text = "Close",
                    Color = Colors.Gray,
                    TextSize = 22,
                    LayoutOrder = 3,

                    [OnEvent("Activated")] = function()
                        scope:doCleanup()
                    end
                })
            })
        }
    }))
    return scope
end
