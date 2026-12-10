local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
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
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    Toggle = require(Package.Components.Menu.Settings.Setting.Toggle)
}

type Properties = {
    GuildTag: Fusion.UsedAs<string>?,
    GuildStates: GuildProcessor.State?,
    ProductId: Fusion.UsedAs<string>?,
    StackOrder: Fusion.UsedAs<number>?,
    OnConfirm: (color: Color3) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local _guildTag = scope:Fallback(props.GuildTag, guildStates and guildStates.Tag)
    local shopItemStates = scope:ShopItemProcessor(props)
    local isProduct = scope:IsValid(props.ProductId)
    local isLoaded = scope:Value(false)
    local isIconColored = scope:Value(peek(guildStates.ColoredImage))

    local currentAssetId = scope:Computed(function(use, scope: typeof(scope))
        local assetId = guildStates and use(guildStates.Image) or ""
        local digits = string.match(assetId, "%d+")
        return tonumber(digits) or 0
    end)
    local textInput = scope:Value(tostring(peek(currentAssetId)))
    local assetId = scope:Output(tonumber, textInput)
    local image = scope:Output(string.format, "rbxassetid://%d", assetId)
    local isInitial =
        scope:And(scope:IsEqual(assetId, currentAssetId), scope:IsEqual(isIconColored, guildStates.ColoredImage))

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions
    local function resetImage()
        textInput:set(tostring(peek(currentAssetId)))
        isIconColored:set(peek(guildStates.ColoredImage) or false)
    end
    local function onFocusLost(text: string)
        local assetId = tonumber(text)
        if not assetId then
            resetImage()
        end
    end
    local function confirm()
        props.OnConfirm(peek(assetId), peek(isIconColored))
    end

    scope:PromptWindow({
        Size = UDim2.fromOffset(640, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 16),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Edit Guild Icon",
                Icon = Images.Icons_26px.Edit
            }),
            Preview = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = {
                    Label = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Icon Preview",
                        TextSize = 20,
                        TextTransparency = 0.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    scope:GuildIcon({
                        Size = UDim2.fromOffset(160, 160),
                        Image = image,
                        Colored = isIconColored,
                        Color = guildStates.HighlightColor,
                        LayoutOrder = 10,

                        [Keys.IsLoaded] = isLoaded
                    }),
                    Status = scope:Block({
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:Icon_26px({
                                Icon = scope:Switch(isLoaded)({
                                    [false] = Images.Icons_26px.Close,
                                    [true] = Images.Icons_26px.Check
                                }),
                                ImageColor3 = scope:Switch(isLoaded)({
                                    [false] = Colors.Red,
                                    [true] = Colors.NeonGreen
                                })
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Switch(isLoaded)({
                                    [false] = "Loading Image...",
                                    [true] = "Image Loaded!"
                                }),
                                TextSize = 20,
                                TextColor3 = scope:Switch(isLoaded)({
                                    [false] = Colors.Red,
                                    [true] = Colors.NeonGreen
                                }),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 20
                            })
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.new(1, 0, 0, 48),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 30,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:TextBox({
                        Size = UDim2.new(1, 0, 0, 48),
                        PlaceholderText = "Image Asset ID",
                        Text = textInput,
                        TextSize = 22,
                        Tag = "rbxassetid://",
                        HorizontalPadding = UDim.new(0, 8),
                        LayoutOrder = 10,
                        OnFocusLost = onFocusLost
                    }),
                    scope:StyledBlock({
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 2),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Use Guild Color",
                                        TextSize = 22,
                                        TextTransparency = 0.15,
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Applies the guild's color onto the icon. For best results, use a white icon image!",
                                        TextSize = 18,
                                        TextTransparency = 0.5,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextWrapped = true
                                    })
                                }
                            }),
                            scope:Toggle({
                                Size = UDim2.fromOffset(80, 48),
                                Value = isIconColored,
                                OnChange = function()
                                    isIconColored:set(not peek(isIconColored))
                                end
                            })
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = UDim.new(0, 6)
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                Transparency = 0.5,
                                CornerRadius = UDim.new(0, 6)
                            })
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Confirm = scope:Computed(function(use, innerScope: typeof(scope))
                        if not use(isProduct) then
                            return innerScope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Switch(isLoaded)({
                                    [false] = "Loading...",
                                    [true] = "Confirm"
                                }),
                                Color = Colors.Green,
                                TextSize = 22,
                                Disabled = scope:Or(isInitial, scope:Not(isLoaded)),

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
                                Alignment = "Sides",
                                Disabled = scope:Or(isInitial, scope:Not(isLoaded)),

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

                        [OnEvent("Activated")] = resetImage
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
