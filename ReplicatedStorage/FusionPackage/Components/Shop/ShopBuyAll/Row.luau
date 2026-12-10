local Package = script:FindFirstAncestor("FusionPackage")

local Cart = require(script.Parent.Cart)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

export type Properties = {
    Entry: Fusion.UsedAs<Cart.Entry>,
    Choices: Fusion.UsedAs<Cart.Choices>,
    Busy: Fusion.UsedAs<boolean>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    OnChange: (index: number, selected: boolean?, amount: number?) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Selection and Quantity
    local choice = scope:Computed(function(use)
        local entry = use(props.Entry)
        return entry and Cart.GetChoice(entry, use(props.Choices))
    end)
    local selected = scope:KeyOf(choice, "Selected")
    local amount = scope:Fallback(scope:KeyOf(choice, "Amount"), 0)
    local maximum = scope:Fallback(scope:KeyOf(props.Entry, "MaxAmount"), 0)
    local isDisabled = scope:Computed(function(use)
        return use(props.Busy) or use(maximum) <= 0
    end)
    local linePrice = scope:Computed(function(use)
        local entry = use(props.Entry)
        return entry and entry.Price * use(amount) or 0
    end)

    -- Styling
    local rowGradient = scope:Fallback(props.Gradient, Colors.Gradients.BrightBlue)
    local isUnaffordable = scope:Computed(function(use)
        local entry = use(props.Entry)
        return entry and use(linePrice) > entry.Balance or false
    end)

    -- Functions
    local function setAmount(value: number)
        local entry = peek(props.Entry)
        if not entry or peek(isDisabled) then
            return
        end
        props.OnChange(entry.Index, nil, value)
    end

    local function toggleSelected()
        local entry = peek(props.Entry)
        if not entry or peek(isDisabled) then
            return
        end
        props.OnChange(entry.Index, not peek(selected), nil)
    end

    return scope:DarkGrayBlock({
        Name = "ShopBuyAllRow",
        Size = UDim2.new(1, -24, 1, -16),
        Position = UDim2.fromOffset(12, 8),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 14),
        StrokeColor = scope:Computed(function(use)
            return if use(selected) then use(rowGradient).Keypoints[1].Value else Colors.DarkGray
        end),
        StrokeTransparency = scope:Switch(selected)({
            [true] = 0,
            Default = 0.25
        }),
        CornerRadius = UDim.new(0, 8),

        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.White,
            BackgroundTransparency = scope:Switch(selected)({
                [true] = 0.72,
                Default = 1
            }),
            ZIndex = -105,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0, 8)
                },
                scope:New "UIGradient" {
                    Color = rowGradient,
                    Transparency = NumberSequence.new(0.15, 0.85)
                }
            }
        },

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 14)
            },
            Selection = scope:CheckBox({
                Size = UDim2.fromOffset(38, 38),
                Enabled = selected,
                Gradient = rowGradient,
                Interactable = scope:Not(isDisabled),
                LayoutOrder = 1,

                [OnEvent("Activated")] = toggleSelected
            }),
            Asset = scope:New "Frame" {
                Size = UDim2.fromOffset(82, 82),
                BackgroundTransparency = 1,
                LayoutOrder = 2,

                [Children] = scope:Computed(function(use, scope)
                    local entry = use(props.Entry)
                    if not entry then
                        return
                    end

                    return scope:Slot({
                        Size = UDim2.fromScale(1, 1),
                        AssetStates = entry.ItemStates,
                        Asset = entry.Asset,
                        Amount = entry.Amount,
                        DisplayType = "Textless",
                        Selected = selected,
                        PreviewRange = true,

                        [OnEvent("Activated")] = toggleSelected
                    })
                end)
            },
            Details = scope:Block({
                Size = UDim2.fromScale(0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 6),
                LayoutOrder = 3,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Name = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Fallback(scope:KeyOf(props.Entry, "DisplayName"), ""),
                        TextSize = 24,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    Stock = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use)
                            local entry = use(props.Entry)
                            if not entry then
                                return ""
                            end
                            if entry.MaxAmount <= 0 then
                                return "Inventory Full"
                            end

                            local text = `{Utils.formatNumber(entry.Stock)} Left`
                            if entry.Amount > 1 then
                                text ..= `  ·  {Utils.formatNumber(entry.Amount)} Per Purchase`
                            end
                            return text
                        end),
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextTransparency = 0.15,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 1
                    })
                }
            }),
            Price = scope:Block({
                Size = UDim2.fromOffset(146, 60),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 2),
                LayoutOrder = 4,

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Cost",
                        TextSize = 14,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextTransparency = 0.25
                    }),
                    scope:Block({
                        Size = UDim2.fromOffset(0, 34),
                        AutomaticSize = Enum.AutomaticSize.X,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 6),
                        LayoutOrder = 1,

                        [Children] = {
                            scope:AssetIcon({
                                Size = UDim2.fromOffset(30, 30),
                                Asset = scope:KeyOf(props.Entry, "Currency")
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromOffset(0, 30),
                                AutomaticSize = Enum.AutomaticSize.X,
                                Text = scope:Output(Utils.formatNumber, linePrice),
                                TextSize = 22,
                                TextColor3 = scope:Switch(isUnaffordable)({
                                    [true] = Color3.fromRGB(255, 110, 100),
                                    Default = Colors.White
                                }),
                                LayoutOrder = 1
                            })
                        }
                    })
                }
            }),
            Quantity = scope:Block({
                Size = UDim2.fromOffset(260, 44),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),
                LayoutOrder = 5,

                [Children] = {
                    Minus = scope:PrimaryButton({
                        Name = "Decrease",
                        Size = UDim2.fromOffset(40, 40),
                        Text = "−",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,
                        Disabled = scope:Computed(function(use)
                            return use(isDisabled) or use(amount) <= 1
                        end),
                        LayoutOrder = 1,

                        [OnEvent("Activated")] = function()
                            setAmount(peek(amount) - 1)
                        end
                    }),
                    Amount = scope:TextBox({
                        Size = UDim2.fromOffset(72, 40),
                        Text = scope:ToString(amount),
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        HorizontalPadding = UDim.new(0, 4),
                        Interactable = scope:Not(isDisabled),
                        LayoutOrder = 2,

                        OnFocusLost = function(text)
                            local number = tonumber(text)
                            if number and math.isfinite(number) then
                                setAmount(number)
                            end
                            return tostring(peek(amount))
                        end
                    }),
                    Plus = scope:PrimaryButton({
                        Name = "Increase",
                        Size = UDim2.fromOffset(40, 40),
                        Text = "+",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,
                        Disabled = scope:Computed(function(use)
                            return use(isDisabled) or use(amount) >= use(maximum)
                        end),
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            setAmount(peek(amount) + 1)
                        end
                    }),
                    Max = scope:PrimaryButton({
                        Name = "Max",
                        Size = UDim2.fromOffset(66, 40),
                        Text = "Max",
                        TextSize = 18,
                        Gradient = rowGradient,
                        Disabled = isDisabled,
                        LayoutOrder = 4,

                        [OnEvent("Activated")] = function()
                            setAmount(peek(maximum))
                        end
                    })
                }
            })
        }
    })
end
