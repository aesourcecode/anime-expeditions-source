local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem),
    GuildColorProcessor = require(Package.Components.Processors.Guild.GuildColor),
    ColorEditorProcessor = require(Package.Components.Processors.Colors.ColorEditor),
    ColorPicker = require(Package.Components.Prompts.ColorPickerPrompt.ColorPicker),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon)
}

type Properties = {
    GuildName: Fusion.UsedAs<string>?,
    GuildStates: GuildProcessor.State?,
    ProductId: Fusion.UsedAs<string>?,
    StackOrder: Fusion.UsedAs<number>?,
    OnConfirm: (hexColor: string) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local guildName = scope:Fallback(props.GuildName, guildStates and guildStates.Name)
    local shopItemStates = scope:ShopItemProcessor(props)
    local isProduct = scope:IsValid(props.ProductId)

    local initialColor = guildStates and guildStates.PrimaryColor or Colors.DeepBlue
    local colorStates = scope:ColorEditorProcessor({
        InitialColor = initialColor
    })
    local guildColorStates = scope:GuildColorProcessor({
        Color = colorStates.Color
    })

    local initialHex = scope:Output(Colors.White.ToHex, initialColor)
    local isInitial = scope:IsEqual(initialHex, colorStates.Hex)

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions
    local function resetColor()
        local initialColor = peek(initialColor)
        local h, s, v = initialColor:ToHSV()
        colorStates.Hue:set(h)
        colorStates.Saturation:set(s)
        colorStates.Value:set(v)
    end
    local function confirm()
        props.OnConfirm(peek(colorStates.Color):ToHex())
    end

    scope:PromptWindow({
        Size = UDim2.fromOffset(720, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Edit Guild Color",
                Icon = Images.Icons_26px.Edit
            }),
            Preview = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 20,

                [Children] = {
                    Label = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Color Preview",
                        TextSize = 20,
                        TextTransparency = 0.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            Name = scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local guildName = use(guildName)
                                    if not guildName or guildName == "" then
                                        guildName = "Guild Name"
                                    end
                                    return `[{guildName}]`
                                end),
                                TextSize = 28,
                                TextGradient = guildColorStates.Gradient,
                                GradientRotation = 90,
                                StrokeColor = guildColorStates.StrokeColor,
                                GlowGradient = guildColorStates.GlowGradient
                            }),
                            scope:GuildIcon({
                                Color = guildColorStates.HighlightColor,
                                GuildStates = guildStates,
                                LayoutOrder = 10
                            })
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 30,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ColorPicker({
                        Size = UDim2.new(1, 0, 0, 280),
                        ColorStates = colorStates
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Confirm = scope:Computed(function(use, innerScope: typeof(scope))
                        if not use(isProduct) then
                            return innerScope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = "Confirm",
                                Color = Colors.Green,
                                Disabled = isInitial,
                                TextSize = 22,

                                [OnEvent("Activated")] = function()
                                    scope:doCleanup()
                                    confirm()
                                end
                            })
                        end
                    end),
                    Buy = scope:Computed(function(use, innerScope: typeof(scope))
                        if use(isProduct) then
                            return innerScope:BuyButton({
                                Size = UDim2.fromOffset(0, 56),
                                Currency = shopItemStates.Currency,
                                CurrencyAmount = guildStates.VaultGold,
                                Price = shopItemStates.Price,
                                TextSize = 22,
                                Disabled = isInitial,
                                Alignment = "Sides",

                                [OnEvent("Activated")] = function()
                                    scope:doCleanup()
                                    confirm()
                                end
                            })
                        end
                    end),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Reset",
                        Color = Colors.Red,
                        TextSize = 22,
                        Disabled = isInitial,
                        LayoutOrder = 5,

                        [OnEvent("Activated")] = resetColor
                    }),
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Cancel",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
