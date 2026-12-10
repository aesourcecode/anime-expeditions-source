local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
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
    ColorEditorProcessor = require(Package.Components.Processors.Colors.ColorEditor),
    ColorPicker = require(Package.Components.Prompts.ColorPickerPrompt.ColorPicker),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon)
}

export type Properties = PromptWindow.Properties & {
    Title: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    Color: Fusion.UsedAs<Color3>?,

    StackOrder: Fusion.UsedAs<number>?,
    OnConfirm: (hexColor: string) -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Title = "Color Picker",
    Icon = Images.Icons_26px.Edit,
    Size = UDim2.fromOffset(720, 0),
    Padding = UDim.new(0, 12),
    HideCloseButton = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local initialColor = props.Color
    local colorStates = scope:ColorEditorProcessor({
        InitialColor = initialColor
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

    return scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PromptHeader({
                Text = props.Title,
                Icon = props.Icon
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
                    Confirm = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Confirm",
                        Color = Colors.Green,
                        Disabled = isInitial,
                        TextSize = 22,

                        [OnEvent("Activated")] = function()
                            promptScope:doCleanup()
                            confirm()
                        end
                    }),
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
                            promptScope:doCleanup()
                        end
                    })
                }
            })
        }
    }))
end
