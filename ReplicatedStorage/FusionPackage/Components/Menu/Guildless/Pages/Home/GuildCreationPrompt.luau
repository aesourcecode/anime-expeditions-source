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

local Components = {
    TextBoxButton = require(Package.Components.Base.TextBox.Button),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    GuildProcessor = require(Package.Components.Processors.Guild),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    EditNamePrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditNamePrompt),
    EditColorPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditColorPrompt),
    EditMottoPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditMottoPrompt),
    EditIconPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditIconPrompt)
}

type Properties = {
    ProductId: Fusion.UsedAs<string>?,
    OnConfirm: (name: string, motto: string, image: string, color: Color3) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local guildData = {
        Name = scope:Value(""),
        Motto = scope:Value(""),
        Image = scope:Value(string.gsub("rbxassetid://86971566000906", "rbxassetid://", "")),
        ColoredImage = scope:Value(true),
        Color = scope:Value(Colors.Gradients.Guild.Keypoints[1].Value:ToHex()),
        ColorPalette = {}
    }
    guildData.ColorPalette.Primary = guildData.Color

    local guildStates = scope:GuildProcessor({
        GuildData = guildData
    })
    local currencyStates = scope:ItemProcessor({
        Asset = guildStates.CostToCreateCurrency
    })
    local isInfoValid = scope:Computed(function(use, scope: typeof(scope))
        local name = use(guildData.Name) or ""
        if name == "" then
            return false
        end
        return true
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = guildStates.BrightGradient
    local prompts = {
        Name = Components.EditNamePrompt,
        Color = Components.EditColorPrompt,
        Motto = Components.EditMottoPrompt,
        Image = Components.EditIconPrompt
    }

    -- Functions
    local function promptEdit(dataKey: string)
        if prompts[dataKey] then
            prompts[dataKey](scope, {
                GuildStates = guildStates,
                StackOrder = 2,
                OnConfirm = function(newValue: any, secondaryValue: any)
                    guildData[dataKey]:set(newValue)

                    if dataKey == "Image" then
                        guildData.ColoredImage:set(secondaryValue)
                    end
                end
            })
        end
    end
    local function confirm()
        local name = peek(guildData.Name)
        local motto = peek(guildData.Motto)
        local image = peek(guildData.Image)
        local color = peek(guildData.Color)
        local isImageColored = peek(guildData.ColoredImage)
        props.OnConfirm(name, motto, image, color, isImageColored)
    end

    scope:PromptWindow({
        Size = UDim2.fromOffset(720, 360),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = props.Gradient,
        Padding = UDim.new(0, 16),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Guild Creation",
                Icon = Images.Icons_26px.Quests
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    Icon = scope:Block({
                        Size = UDim2.fromOffset(150, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:GuildIcon({
                                Size = UDim2.fromOffset(150, 150),
                                GuildStates = guildStates
                            }),
                            Edit = scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 44),
                                Icon = Images.Icons_26px.Edit,
                                Color = Colors.Gray,
                                LayoutOrder = 10,

                                [Keys.Tooltip] = "Edit Guild Icon...",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = function()
                                    promptEdit("Image")
                                end
                            })
                        }
                    }),

                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:Block({
                                Size = UDim2.new(1, 0, 0, 48),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:TextBoxButton({
                                        Size = UDim2.fromScale(0, 1),
                                        Text = guildStates.Name,
                                        Tag = "Name",
                                        PlaceholderText = "Name",
                                        TextSize = 20,
                                        Interactable = false,

                                        [OnEvent("Activated")] = function()
                                            promptEdit("Name")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Edit = scope:PrimaryButton({
                                        Size = UDim2.fromScale(1, 1),
                                        Icon = Images.Icons_26px.Edit,
                                        Color = Colors.Gray,

                                        [Keys.Tooltip] = "Edit Guild Name...",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = function()
                                            promptEdit("Name")
                                        end,

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    })
                                }
                            }),
                            scope:Block({
                                Size = UDim2.new(1, 0, 0, 48),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:TextBoxButton({
                                        Size = UDim2.fromScale(0, 1),
                                        Text = guildStates.Motto,
                                        Tag = "Motto",
                                        PlaceholderText = "Motto",
                                        TextSize = 20,
                                        Interactable = false,

                                        [OnEvent("Activated")] = function()
                                            promptEdit("Motto")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Edit = scope:PrimaryButton({
                                        Size = UDim2.fromScale(1, 1),
                                        Icon = Images.Icons_26px.Edit,
                                        Color = Colors.Gray,

                                        [Keys.Tooltip] = "Edit Guild Motto...",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = function()
                                            promptEdit("Motto")
                                        end,

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    })
                                }
                            }),
                            scope:Block({
                                Size = UDim2.new(1, 0, 0, 48),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:TextBoxButton({
                                        Size = UDim2.fromScale(0, 1),
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local color = use(guildStates.PrimaryColor) or Colors.White
                                            local brickColor = BrickColor.new(color)
                                            return brickColor.Name
                                        end),
                                        Tag = "Color",
                                        TextSize = 20,
                                        Interactable = false,

                                        [OnEvent("Activated")] = function()
                                            promptEdit("Color")
                                        end,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        },
                                        InnerChildren = {
                                            scope:Block({
                                                Size = UDim2.new(0, 64, 1, 0),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                LayoutOrder = 5,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 8),
                                                        PaddingBottom = UDim.new(0, 8),
                                                        PaddingLeft = UDim.new(0, 16)
                                                    },
                                                    scope:New "Frame" {
                                                        Size = UDim2.fromScale(1, 1),
                                                        BackgroundColor3 = guildStates.PrimaryColor,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 4)
                                                            }
                                                        }
                                                    }
                                                }
                                            })
                                        }
                                    }),
                                    Edit = scope:PrimaryButton({
                                        Size = UDim2.fromScale(1, 1),
                                        Icon = Images.Icons_26px.Edit,
                                        Color = Colors.Gray,

                                        [Keys.Tooltip] = "Edit Guild Color...",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = function()
                                            promptEdit("Color")
                                        end,

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    })
                                }
                            })
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Confirm = scope:BuyButton({
                        Size = UDim2.fromOffset(0, 56),
                        Currency = guildStates.CostToCreateCurrency,
                        CurrencyAmount = currencyStates.OwnedAmount,
                        Price = guildStates.CostToCreate,
                        BuyText = "Create Guild",
                        TextSize = 22,
                        Disabled = scope:Not(isInfoValid),
                        Alignment = "Sides",

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                            confirm()
                        end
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
