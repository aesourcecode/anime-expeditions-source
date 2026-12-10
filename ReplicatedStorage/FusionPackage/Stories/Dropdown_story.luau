local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local function promptDropdown(inputObject: InputObject)
        local actions = {}

        for _, action in { "Test1", "Test2", "Test3", "Test4", "Test5" } do
            table.insert(actions, {
                Text = action,
                Color = Colors.Green,
                OnActivated = print
            })
        end

        scope:DropdownActionsPrompt({
            Actions = actions,
            AnchorPoint = Vector2.new(0, 0.5)
        })
    end
    promptDropdown()

    scope:New "Frame" {
        Size = UDim2.fromScale(0, 0.5),
        AutomaticSize = Enum.AutomaticSize.XY,
        Position = UDim2.new(0, 16, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Test",

                [OnEvent("Activated")] = promptDropdown
            })
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
