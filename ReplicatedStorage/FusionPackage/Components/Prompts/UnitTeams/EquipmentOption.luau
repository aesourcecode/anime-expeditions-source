local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Title: Fusion.UsedAs<string>,
    Description: Fusion.UsedAs<string>,
    Enabled: Fusion.UsedAs<boolean>,
    ShowCheckBox: Fusion.UsedAs<boolean>?,
    Busy: Fusion.UsedAs<boolean>?,
    LayoutOrder: number?,
    OnChanged: (enabled: boolean) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local showCheckBox = if props.ShowCheckBox == nil then true else props.ShowCheckBox
    local interactable = scope:And(showCheckBox, scope:Not(props.Busy))
    local function toggle()
        if peek(interactable) then
            props.OnChanged(not peek(props.Enabled))
        end
    end

    return scope:ThemedBlock({
        Name = "EquipmentOption",
        Size = props.Size or UDim2.new(1, 0, 0, 52),
        AutomaticSize = Enum.AutomaticSize.None,
        Theme = "DarkGray",
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Control = scope:Computed(function(use, scope: typeof(scope))
                if use(showCheckBox) then
                    return scope:CheckBox({
                        Size = UDim2.fromOffset(36, 36),
                        Enabled = props.Enabled,
                        Gradient = Colors.Gradients.Green,
                        Interactable = interactable,

                        [OnEvent("Activated")] = toggle
                    })
                end
                return scope:Icon_26px({
                    Size = UDim2.fromOffset(36, 36),
                    Icon = Images.Icons_26px.Question,
                    ImageTransparency = 0.25
                })
            end),
            Label = scope:New "TextButton" {
                Name = "EquipmentOptionLabel",
                Size = UDim2.new(1, -48, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Interactable = interactable,
                LayoutOrder = 1,

                [OnEvent("Activated")] = toggle,
                [Children] = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 2),

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = props.Title,
                            TextSize = 18,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = props.Description,
                            TextSize = 14,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTransparency = 0.2,
                            LayoutOrder = 1
                        })
                    }
                })
            }
        }
    })
end
