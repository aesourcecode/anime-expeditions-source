-- Soul Furnace bottom HUD: the forge button just above the Yen row and, while anything is
-- queued, the forge queue to its right. HUD.BottomHUD mounts it between the yen-gain
-- messages and the Yen row. The HUD stacks from the bottom, so new messages don't move
-- it.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
const BottomHUDChildren = require("./BottomHUDChildren")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Processor = require(script.Parent.Processor),
    ForgeQueue = require(script.Parent.ForgeQueue)
}

type Properties = {
    LayoutOrder: number?,
    [any]: any
}

const BUTTON_SIZE = UDim2.fromOffset(200, 48)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local furnace = scope:Processor()
    local hasQueue = scope:Computed(function(use)
        return use(furnace.Forge) ~= nil or #use(furnace.ForgeQueue) > 0
    end)

    return scope:Block({
        Size = BUTTON_SIZE,
        AutomaticSize = Enum.AutomaticSize.None,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            SoulForge = scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Text = "Forge",
                TextSize = 22,
                Icon = Images.Icons_26px.Flame,
                Gradient = Colors.Gradients.FireGradient,

                [OnEvent("Activated")] = function()
                    Actions.ToggleMenu("SoulForge")
                end
            }),
            -- Outside the layout, so the button stays put when the queue appears or
            -- empties.
            Queue = scope:Sizeless({
                [Children] = scope:Computed(BottomHUDChildren.queue(hasQueue, furnace))
            })
        }
    })
end
