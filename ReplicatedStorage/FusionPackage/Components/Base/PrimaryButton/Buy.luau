local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = {
    Active: index<PrimaryButton.Properties, "Active">,
    AnchorPoint: index<PrimaryButton.Properties, "AnchorPoint">,
    AutomaticSize: index<PrimaryButton.Properties, "AutomaticSize">,
    BackgroundColor3: index<PrimaryButton.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<PrimaryButton.Properties, "BackgroundTransparency">,
    ButtonStates: index<PrimaryButton.Properties, "ButtonStates">,
    ClickSound: index<PrimaryButton.Properties, "ClickSound">,
    ClipsDescendants: index<PrimaryButton.Properties, "ClipsDescendants">,
    Color: index<PrimaryButton.Properties, "Color">,
    ContentChildren: index<PrimaryButton.Properties, "ContentChildren">,
    CornerRadius: index<PrimaryButton.Properties, "CornerRadius">,
    DisableScaling: index<PrimaryButton.Properties, "DisableScaling">,
    GradientRotation: index<PrimaryButton.Properties, "GradientRotation">,
    HoverSound: index<PrimaryButton.Properties, "HoverSound">,
    Icon: index<PrimaryButton.Properties, "Icon">,
    IconMirrorXAxis: index<PrimaryButton.Properties, "IconMirrorXAxis">,
    IconMirrorYAxis: index<PrimaryButton.Properties, "IconMirrorYAxis">,
    IconSize: index<PrimaryButton.Properties, "IconSize">,
    InnerChildren: index<PrimaryButton.Properties, "InnerChildren">,
    Interactable: index<PrimaryButton.Properties, "Interactable">,
    Label: index<PrimaryButton.Properties, "Label">,
    LabelSize: index<PrimaryButton.Properties, "LabelSize">,
    LayoutOrder: index<PrimaryButton.Properties, "LayoutOrder">,
    LockRepeatActivation: index<PrimaryButton.Properties, "LockRepeatActivation">,
    Name: index<PrimaryButton.Properties, "Name">,
    OnActivated: index<PrimaryButton.Properties, "OnActivated">,
    Outlined: index<PrimaryButton.Properties, "Outlined">,
    Position: index<PrimaryButton.Properties, "Position">,
    RepeatActivationDelay: index<PrimaryButton.Properties, "RepeatActivationDelay">,
    RepeatActivationInterval: index<PrimaryButton.Properties, "RepeatActivationInterval">,
    RepeatActivationKey: index<PrimaryButton.Properties, "RepeatActivationKey">,
    Rotation: index<PrimaryButton.Properties, "Rotation">,
    ScaleFactor: index<PrimaryButton.Properties, "ScaleFactor">,
    Selected: index<PrimaryButton.Properties, "Selected">,
    Size: index<PrimaryButton.Properties, "Size">,
    SpringDamping: index<PrimaryButton.Properties, "SpringDamping">,
    StrokeThickness: index<PrimaryButton.Properties, "StrokeThickness">,
    Text: index<PrimaryButton.Properties, "Text">,
    TextGradient: index<PrimaryButton.Properties, "TextGradient">,
    TextSize: index<PrimaryButton.Properties, "TextSize">,
    TextStrokeThickness: index<PrimaryButton.Properties, "TextStrokeThickness">,
    TextTransparency: index<PrimaryButton.Properties, "TextTransparency">,
    TextTruncate: index<PrimaryButton.Properties, "TextTruncate">,
    TextWrapped: index<PrimaryButton.Properties, "TextWrapped">,
    TextXAlignment: index<PrimaryButton.Properties, "TextXAlignment">,
    TextYAlignment: index<PrimaryButton.Properties, "TextYAlignment">,
    Theme: index<PrimaryButton.Properties, "Theme">,
    Visible: index<PrimaryButton.Properties, "Visible">,
    ZIndex: index<PrimaryButton.Properties, "ZIndex">,
    [any]: any,

    BuyText: Fusion.UsedAs<string>?,
    BuyAmount: Fusion.UsedAs<number>?,
    Price: Fusion.UsedAs<number>?,
    TotalPrice: Fusion.UsedAs<number>?,
    Discount: Fusion.UsedAs<number>?,
    Currency: Fusion.UsedAs<string>?,
    CurrencyAmount: Fusion.UsedAs<number>?,
    Disabled: Fusion.UsedAs<boolean>?,
    InsufficientBalance: Fusion.UsedAs<boolean>?,
    HideText: Fusion.UsedAs<boolean>?,
    HidePrice: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    FontFace: Fusion.UsedAs<Font>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,

    BuyContent: Fusion.Child?,
    Alignment: ("Center" | "Sides")?,
    Formatter: typeof(Utils.formatNumber)?,
    ButtonComponent: typeof(PrimaryButton)?
}
local DefaultProperties: Properties & { ButtonComponent: typeof(PrimaryButton) } = {
    Size = UDim2.fromOffset(180, 48),
    ButtonComponent = PrimaryButton,
    FontFace = Font.fromName("FredokaOne"),
    Text = "",
    TextSize = 20,
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8)
}

return function(outerScope: Fusion.Scope, inputProps: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, inputProps)

    -- States
    local assetStates = scope:AssetDataProcessor({
        Asset = props.Currency
    })
    local playerCurrencyAmount = scope:Fallback(
        props.CurrencyAmount,
        scope:Switch(props.Currency)({ Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen") }),
        assetStates.OwnedAmount
    )
    local hasPrice = scope:Computed(function(use, scope: typeof(scope))
        return use(props.Price) ~= nil or use(props.TotalPrice) ~= nil
    end)
    local hasInsufficientBalance = scope:Fallback(
        props.InsufficientBalance,
        scope:Switch(props.Currency)({
            Robux = false,
            Default = scope:Computed(function(use, scope: typeof(scope))
                local buyAmount = use(props.BuyAmount) or 1
                local price = use(props.Price)
                local totalPrice = use(props.TotalPrice)

                if totalPrice or (buyAmount and price) then
                    local playerCurrencyAmount = use(playerCurrencyAmount) or 0
                    local requiredAmount = totalPrice or (buyAmount * price)
                    return playerCurrencyAmount < requiredAmount
                end
                return nil
            end)
        })
    )
    local isDisabled = scope:Or(props.Disabled, hasInsufficientBalance)
    local isDiscounted = scope:IsValid(props.Discount, "number")

    local formatter = scope:Fallback(
        props.Formatter,
        scope:Computed(function(use, scope: typeof(scope))
            local totalPrice = use(props.TotalPrice)
            if not totalPrice then
                local price = use(props.Price) or 0
                local buyAmount = use(props.BuyAmount) or 1

                if type(price) == "number" then
                    totalPrice = price * buyAmount
                end
            end
            if totalPrice > 999_999 then
                return Utils.convertNumber
            end
            return Utils.formatNumber
        end)
    )

    local text = scope:Fallback(props.Text, "")
    local hasText = scope:IsNotEqual(text, "")

    -- Styling
    local gradient =
        scope:Fallback(props.Gradient, scope:Output(ColorSequence.new, props.Color), Colors.Gradients.Green)
    local hasCurrencyIcon = scope:Switch(props.Currency)({
        Default = true,
        Robux = false,
        Yen = false
    })

    return props.ButtonComponent(
        scope,
        Utils.merge(props, {
            Text = text,
            Gradient = gradient,
            Disabled = isDisabled,

            Overlay = {
                props.Overlay,

                Discount = scope:Computed(function(use, scope: typeof(scope))
                    if use(isDiscounted) then
                        local text = scope:Computed(function(use, scope: typeof(scope))
                            local discountPercentage = use(props.Discount) or 0
                            return `-{math.round(discountPercentage * 100)}% OFF!`
                        end)
                        local overlayGradient = scope:Computed(function(use, scope: typeof(scope))
                            local gradient = use(gradient)
                            return Utils.overlay(gradient)
                        end)

                        return scope:Sizeless({
                            [Children] = {
                                Base = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Position = UDim2.fromScale(1, 0),
                                    AnchorPoint = Vector2.new(1, 0.4),
                                    Text = text,
                                    TextSize = 18,
                                    TextGradient = overlayGradient,
                                    GradientRotation = 0,
                                    FontFace = props.FontFace
                                }),
                                Stroke = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Position = UDim2.fromScale(1, 0),
                                    AnchorPoint = Vector2.new(1, 0.4),
                                    Text = text,
                                    TextSize = 18,
                                    TextGradient = gradient,
                                    TextTransparency = 1,
                                    StrokeThickness = 5,
                                    StrokeColor = Colors.White,
                                    GradientRotation = 0,
                                    FontFace = props.FontFace,
                                    ZIndex = -10
                                })
                            }
                        })
                    end
                    return nil
                end)
            },

            [Children] = {
                props[Children],

                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasText) then
                        return
                    end

                    return scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),
                        ZIndex = 10,

                        [Children] = {
                            props.BuyContent,

                            scope:New "UIPadding" {
                                PaddingLeft = scope:Computed(function(use)
                                    local paddingLeft = use(props.PaddingLeft) or UDim.new()
                                    return paddingLeft + UDim.new(0, 12)
                                end),
                                PaddingRight = props.PaddingRight
                            },
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.HideText) then
                                    return
                                end

                                return scope:StyledTextLabel({
                                    AutomaticSize = scope:Computed(function(use, scope: typeof(scope))
                                        if use(props.Alignment) ~= "Center" then
                                            return Enum.AutomaticSize.Y
                                        end
                                        return Enum.AutomaticSize.XY
                                    end),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local buyText = use(props.BuyText) or "Buy"
                                        local buyAmount = use(props.BuyAmount)

                                        if buyAmount then
                                            buyText ..= ` {buyAmount}x`
                                        end
                                        return buyText
                                    end),
                                    TextSize = props.TextSize or 20,
                                    TextTransparency = scope:Switch(isDisabled)({
                                        [true] = 0.5,
                                        [false] = 0
                                    }),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = props.FontFace,
                                    LayoutOrder = 1,

                                    [Children] = {
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if use(props.Alignment) ~= "Center" then
                                                return scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            end
                                            return nil
                                        end)
                                    }
                                })
                            end),
                            Price = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasPrice) or use(props.HidePrice) then
                                    return
                                end

                                return scope:Block({
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 6),
                                    LayoutOrder = 2,

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local totalPrice = use(props.TotalPrice)
                                                local currency = use(props.Currency)
                                                local formatter = use(formatter)

                                                if not totalPrice then
                                                    local price = use(props.Price) or 0
                                                    if type(price) == "number" then
                                                        local buyAmount = use(props.BuyAmount) or 1
                                                        totalPrice = price * buyAmount
                                                    end
                                                end

                                                if type(totalPrice) == "number" then
                                                    totalPrice = formatter(totalPrice)
                                                end
                                                if currency == "Robux" then
                                                    totalPrice ..= Constants.Robux
                                                elseif currency == "Yen" then
                                                    totalPrice = `{Constants.Yen}{totalPrice}`
                                                end
                                                return totalPrice
                                            end),
                                            TextGradient = scope:Computed(function(use, scope: typeof(scope))
                                                local hasInsufficientBalance = use(hasInsufficientBalance)
                                                if hasInsufficientBalance then
                                                    return Colors.Gradients.InsufficientCash
                                                end
                                                if use(props.Currency) == "Yen" then
                                                    return Colors.Gradients.YenText
                                                end
                                                return Colors.Gradients.SolidWhite
                                            end),
                                            TextTransparency = scope:Switch(props.Disabled or false)({
                                                [false] = 0,
                                                [true] = 0.5
                                            }),
                                            TextSize = props.TextSize or 20,
                                            FontFace = props.FontFace
                                        }),
                                        CurrencyIcon = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasCurrencyIcon) then
                                                return scope:AssetIcon({
                                                    Size = scope:Computed(function(use, scope: typeof(scope))
                                                        local textSize = use(props.TextSize) or 20
                                                        local iconSize = textSize * 48 / 22
                                                        return UDim2.fromOffset(iconSize, iconSize)
                                                    end),
                                                    AssetStates = assetStates,
                                                    ImageTransparency = scope:Switch(props.Disabled or false)({
                                                        [false] = 0,
                                                        [true] = 0.5
                                                    }),
                                                    ZIndex = -1
                                                })
                                            end
                                            return scope:New "Frame" {
                                                Size = UDim2.fromOffset(8, 0),
                                                BackgroundTransparency = 1
                                            }
                                        end)
                                    }
                                })
                            end)
                        }
                    })
                end)
            }
        })
    )
end
