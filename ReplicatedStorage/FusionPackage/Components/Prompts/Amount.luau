local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    SliderControls = require(Package.Components.Base.Slider.Controls),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

export type Properties = PromptWindow.Properties & {
    Min: Fusion.UsedAs<number>,
    Max: Fusion.UsedAs<number>,
    Value: Fusion.Value<number>?,
    Price: Fusion.Value<number>?,
    Currency: Fusion.Value<string>?,
    CurrencyAmount: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Title: Fusion.UsedAs<string>,
    Icon: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    SubText: Fusion.UsedAs<string>?,
    BuyText: Fusion.UsedAs<string>?,
    AcceptText: Fusion.UsedAs<string>?,
    DeclineText: Fusion.UsedAs<string>?,
    CancelText: Fusion.UsedAs<string>?,
    Navigation: Fusion.UsedAs<boolean>?,
    AutoAcceptSingle: boolean?,

    OnAccept: (() -> nil)?,
    OnDecline: (() -> nil)?,
    OnCancel: (() -> nil)?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(640, 0),
    HideCloseButton = true,
    StackOrder = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local hasText = scope:IsValid(props.Text, "string")
    local hasSubText = scope:IsValid(props.SubText, "string")
    local amount = props.Value or scope:Value(peek(props.Min) or 0)
    local primaryButton = scope:Value()

    local hasCurrency = scope:IsValid(props.Currency)
    local currencyAmount =
        scope:Fallback(props.CurrencyAmount, scope:KeyOf(Dependencies.ItemData, props.Currency, "Amount"))
    local max = scope:Computed(function(use, scope: typeof(scope))
        local hasCurrency = use(hasCurrency)
        local max = use(props.Max) or 1

        if hasCurrency then
            local currencyAmount = use(currencyAmount) or 0
            local price = use(props.Price) or 1
            return math.max(math.min(max, math.floor(currencyAmount / price)), 1)
        end
        return max
    end)

    if props.AutoAcceptSingle then
        local min = peek(props.Min) or 1
        local max = peek(max) or 1

        if min == 1 and max == 1 then
            props.OnAccept(min)
            promptScope:doCleanup()
            return
        end
    end

    scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            Navigation = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Navigation) then
                    return
                end

                scope:HighlightInput({
                    GuiObjects = { primaryButton },
                    StackOrder = props.StackOrder + 1
                })
            end),

            Header = scope:PromptHeader({
                Text = scope:Fallback(props.Title, "Amount Input"),
                Icon = props.Icon,
                Gradient = props.Gradient
            }),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 4),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasText) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                Text = props.Text,
                                TextColor3 = Colors.White,
                                TextSize = 22,
                                TextTransparency = 0.1,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        end
                    end),
                    SubText = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubText) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.SubText,
                                TextColor3 = Colors.White,
                                TextSize = 20,
                                TextTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        end
                    end),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 30,
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8)
                            },
                            scope:SliderControls({
                                Value = amount,
                                Min = props.Min,
                                Max = max,
                                Gradient = props.Gradient
                            })
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Gradient = props.Gradient,
                ContentPadding = UDim.new(0, 8),

                Content = {
                    Accept = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnAccept and not use(props.Currency) then
                            return primaryButton:set(scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Fallback(props.AcceptText, "Confirm"),
                                TextSize = 22,
                                Color = Colors.Green,

                                [OnEvent("Activated")] = function()
                                    props.OnAccept()
                                    promptScope:doCleanup()
                                end
                            }))
                        end
                    end),
                    Purchase = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnAccept and use(props.Currency) then
                            return primaryButton:set(scope:BuyButton({
                                Size = UDim2.fromOffset(0, 56),
                                BuyAmount = amount,
                                BuyText = props.BuyText,
                                Price = props.Price,
                                Currency = props.Currency,
                                CurrencyAmount = props.CurrencyAmount,
                                Color = Colors.Green,
                                TextSize = 22,
                                Alignment = "Sides",

                                [OnEvent("Activated")] = function()
                                    props.OnAccept(peek(amount))
                                    promptScope:doCleanup()
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }))
                        end
                    end),
                    Decline = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnDecline then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Fallback(props.DeclineText, "Decline"),
                                TextSize = 22,
                                Color = Colors.Red,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = function()
                                    props.OnDecline()
                                    promptScope:doCleanup()
                                end
                            })
                        end
                    end),
                    Cancel = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnCancel then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Fallback(props.CancelText, "Cancel"),
                                TextSize = 22,
                                Color = Colors.Gray,
                                LayoutOrder = 20,

                                [OnEvent("Activated")] = function()
                                    props.OnCancel()
                                    promptScope:doCleanup()
                                end
                            })
                        end
                    end)
                }
            })
        }
    }))
    return scope
end
