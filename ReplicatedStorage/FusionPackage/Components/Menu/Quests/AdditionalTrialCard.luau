local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Slot = require(Package.Components.Base.Slot),
    UnitTrialButton = require(script.Parent.UnitTrialButton),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

export type Properties = {
    Option: any,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnPreview: ((string) -> ())?,
    LayoutOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local option = props.Option
    local gradient = props.Gradient or Colors.Gradients.Yellow
    local context = if option.ParentName then `{option.ParentName} · Trial {option.Ordinal or 2}` else "Special Trial"
    local buttonProps = {
        Name = "PreviewTrial",
        Size = UDim2.fromOffset(112, 44),
        Text = "View Trial",
        TextSize = 18,
        TrialUnit = option.TrialUnit,
        Gradient = gradient,
        LayoutOrder = 20
    }
    local button
    if props.OnPreview then
        buttonProps[OnEvent("Activated")] = function()
            props.OnPreview(option.TrialUnit)
        end
        button = scope:PrimaryButton(buttonProps)
    else
        button = scope:UnitTrialButton(buttonProps)
    end

    return scope:ThemedBlock({
        Name = "AdditionalTrial_" .. option.TrialUnit,
        Size = UDim2.new(1, 0, 0, 128),
        AutomaticSize = Enum.AutomaticSize.None,
        Theme = "DarkGray",
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 16),
        LayoutOrder = props.LayoutOrder,
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            Portrait = if option.PortraitAsset and Dependencies.Information:GetAsset(option.PortraitAsset)
                then scope:Slot({
                    Size = UDim2.fromOffset(80, 80),
                    Asset = option.PortraitAsset,
                    DisplayType = "Textless",
                    HideIcons = true,
                    ShowObtainments = false
                })
                else nil,
            Copy = scope:Block({
                Size = UDim2.fromScale(0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,
                [Children] = {
                    scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = context,
                        TextSize = 16,
                        TextGradient = gradient,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = option.DisplayName,
                        TextSize = 22,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 10
                    }),
                    Requirement = if option.UnavailableMessage
                        then scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = option.UnavailableMessage,
                            TextSize = 16,
                            TextTransparency = 0.2,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextWrapped = true,
                            LayoutOrder = 20
                        })
                        else nil
                }
            }),
            button
        }
    })
end
