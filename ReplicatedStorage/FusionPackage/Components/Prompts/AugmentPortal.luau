local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals

local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PortalPreview = require(Package.Components.Menu.ItemInventory.PortalPreview),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    KeywordProcessor = require(Package.Components.Processors.Keyword)
}

type Properties = PortalProcessor.Properties & {
    PortalStates: PortalProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    PromptWindow(promptScope, {
        Size = UDim2.fromOffset(800, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        StackOrder = props.StackOrder,
        -- HideCloseButton = true,

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local portalStates: PortalProcessor.State = props.PortalStates or scope:PortalProcessor(props)
            local keywordStates = scope:KeywordProcessor("PortalAugment")

            local augment = scope:TKeyOf(portalStates.Data, { "Augment" }, 0)
            local viewingAugment = scope:Value(math.min(peek(augment) + 1, Portals.MaxAugments))

            local augmentCost = scope:Computed(function(use)
                local portalData = use(portalStates.Data)
                local viewingAugment = use(viewingAugment)
                return Portals:GetAugmentCost(portalData, viewingAugment)
            end)
            local previewData = scope:Computed(function(use)
                local viewingAugment = use(viewingAugment)
                local baseData = use(portalStates.Data) or {}
                local output = table.clone(baseData)
                output.Augment = viewingAugment
                return output
            end)
            local previewPortalStates = scope:PortalProcessor({ Data = previewData })

            -- Styling
            local _intro = scope:Intro(12)
            local gradient = Colors.Gradients.TraitReroll

            -- Functions
            local function augmentPortal()
                Actions.FireNode("PORTAL_AUGMENT", "FireServer", peek(portalStates.ID), peek(viewingAugment))
            end

            return {
                Header = scope:PromptHeader({
                    Text = "Augment Portal",
                    Icon = Images.Icons_26px.PortalAugment
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 12),

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Theme = "DarkGray",
                            BackgroundTransparency = 1,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = keywordStates.Description,
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true
                                })
                            }
                        }),
                        scope:PortalPreview({
                            Size = UDim2.new(1, 0, 0, 360),
                            PortalStates = previewPortalStates,
                            Padding = UDim.new(0, 12),
                            BypassesLimit = true,
                            HideActions = true,
                            LayoutOrder = 10
                        })
                    }
                }),
                Footer = scope:PromptFooter({
                    ContentPadding = UDim.new(0, 12),
                    HorizontalFlex = Enum.UIFlexAlignment.None,

                    Content = {
                        Padding = scope:Frame({
                            Size = UDim2.fromOffset(64, 64)
                        }),
                        Previous = scope:PrimaryButton({
                            Size = UDim2.fromOffset(64, 64),
                            Icon = Images.Icons_26px.RightArrow,
                            IconMirrorXAxis = true,
                            Gradient = Colors.Gradients.Grey,
                            Disabled = scope:IsLessThan(viewingAugment, 1),
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = function()
                                viewingAugment:set(peek(viewingAugment) - 1)
                            end
                        }),
                        Augment = scope:BuyButton({
                            Size = UDim2.fromOffset(320, 64),
                            BuyText = scope:Output(string.format, "Augment %d", viewingAugment),
                            Currency = scope:TKeyOf(augmentCost, { 1, "Asset" }, "Gold"),
                            Price = scope:TKeyOf(augmentCost, { 1, "Amount" }, 0),
                            Gradient = gradient,
                            TextSize = 24,
                            Disabled = scope:IsEqual(augment, viewingAugment),
                            LayoutOrder = 20,

                            [OnEvent("Activated")] = augmentPortal
                        }),
                        Next = scope:PrimaryButton({
                            Size = UDim2.fromOffset(64, 64),
                            Icon = Images.Icons_26px.RightArrow,
                            Gradient = Colors.Gradients.Grey,
                            Disabled = scope:IsGreaterThan(viewingAugment, Portals.MaxAugments - 1),
                            LayoutOrder = 30,

                            [OnEvent("Activated")] = function()
                                viewingAugment:set(peek(viewingAugment) + 1)
                            end
                        }),
                        Max = scope:PrimaryButton({
                            Size = UDim2.fromOffset(64, 64),
                            Text = "Max",
                            TextSize = 22,
                            Gradient = Colors.Gradients.Grey,
                            Disabled = scope:IsEqual(viewingAugment, Portals.MaxAugments),
                            LayoutOrder = 40,

                            [OnEvent("Activated")] = function()
                                viewingAugment:set(Portals.MaxAugments)
                            end
                        })
                    }
                    -- Overlay = { Auto = scope:PrimaryButton { Size =
                    -- UDim2.fromOffset(64, 64), Position = UDim2.new(1, -12, 0.5, 0),
                    -- AnchorPoint = Vector2.new(1, 0.5), Icon = Images.Icons_26px.Change,
                    -- Gradient = Colors.Gradients.Grey,

                    --      [Keys.Tooltip] = "Auto Augment Settings",
                    --      [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    --      [OnEvent "Activated"] = function()
                    --      end,
                    --  }, },
                })
            }
        end
    })
    return promptScope
end
