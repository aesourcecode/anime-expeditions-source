local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    EquipmentOption = require(script.Parent.EquipmentOption)
}

export type Properties = {
    TeamName: string,
    StackOrder: number?,
    OnSave: (includeEquipment: boolean) -> (),
    OnClose: () -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local includeEquipment = scope:Value(true)

    return scope:ConfirmationPrompt({
        Title = "Save Current Team",
        Text = `Replace {props.TeamName} with your current team?`,
        SubText = "This saves the units on your hotbar.",
        AcceptText = "Save Team",
        CancelText = "Cancel",
        Gradient = Colors.Gradients.BrightPurple,
        StackOrder = props.StackOrder,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        OnClose = props.OnClose,

        OnAccept = function()
            props.OnSave(peek(includeEquipment))
        end,
        OnCancel = function() end,

        ContentConstructor = function(contentScope)
            return Components.Block(contentScope, {
                Size = UDim2.new(1, 0, 0, 68),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 25,

                [Children] = {
                    contentScope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    Components.EquipmentOption(contentScope, {
                        Title = "Save Equipment Too",
                        Description = scope:Computed(function(use)
                            return if use(includeEquipment)
                                then "Save the equipment these units have equipped."
                                else "Save only units, without their equipment."
                        end),
                        Enabled = includeEquipment,

                        OnChanged = function(enabled)
                            includeEquipment:set(enabled)
                        end
                    })
                }
            })
        end
    })
end
