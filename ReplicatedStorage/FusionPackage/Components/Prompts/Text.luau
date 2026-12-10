local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Input: Fusion.Value<string>?,
    PlaceholderText: Fusion.UsedAs<string>?,
    Price: Fusion.Value<number>?,
    Currency: Fusion.Value<string>?,
    CurrencyAmount: Fusion.Value<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Title: Fusion.UsedAs<string>,
    Icon: Fusion.UsedAs<string>?,
    Tag: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    SubText: Fusion.UsedAs<string>?,
    AcceptText: Fusion.UsedAs<string>?,
    DeclineText: Fusion.UsedAs<string>?,
    CancelText: Fusion.UsedAs<string>?,
    Disabled: Fusion.UsedAs<boolean>?,
    AutoFocus: boolean?,

    OnAccept: ((text: string) -> nil)?,
    OnDecline: ((text: string) -> nil)?,
    OnCancel: (() -> nil)?,

    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    local _intro = scope:Intro(12)
    local textInput = props.Input or scope:Value()
    local hasText = scope:IsValid(props.Text, "string")
    local hasSubText = scope:IsValid(props.SubText, "string")
    local _hasCurrency = scope:IsValid(props.Currency)

    scope:PromptWindow({
        Size = props.Size or UDim2.fromOffset(640, 0),
        -- Gradient = props.Gradient,
        StackOrder = props.StackOrder,
        HideCloseButton = true,

        [Children] = {
            Header = scope:PromptHeader({
                Text = scope:Fallback(props.Title, "Text Input"),
                Icon = props.Icon,
                Gradient = props.Gradient
            }),
            Content = scope:Block({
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
                            scope:TextBox({
                                Size = UDim2.new(1, 0, 0, 48),
                                Text = textInput,
                                Tag = props.Tag,
                                PlaceholderText = scope:Fallback(props.PlaceholderText, "Text"),
                                TextSize = 22,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                AutoFocus = props.AutoFocus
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
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Fallback(props.AcceptText, "Confirm"),
                                TextSize = 22,
                                Color = Colors.Green,
                                Disabled = props.Disabled,

                                [OnEvent("Activated")] = function()
                                    props.OnAccept(peek(textInput))
                                    promptScope:doCleanup()
                                end
                            })
                        end
                    end),
                    Purchase = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnAccept and use(props.Currency) then
                            return scope:BuyButton({
                                Size = UDim2.fromOffset(0, 56),
                                Price = props.Price,
                                Currency = props.Currency,
                                CurrencyAmount = props.CurrencyAmount,
                                Color = Colors.Green,
                                TextSize = 22,
                                Alignment = "Sides",
                                Disabled = props.Disabled,

                                [OnEvent("Activated")] = function()
                                    props.OnAccept(peek(textInput))
                                    promptScope:doCleanup()
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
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
                                    props.OnDecline(peek(textInput))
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
    })
    return scope
end
