--[[

BottomHUDChildren

Builds the Soul Furnace bottom HUD's optional child callbacks. Each callback returns nil
while its child is hidden and constructs the child from the computed scope it is given, so
Fusion cleans the child up when it hides again.

--]]

const Fusion = require("@packages/Fusion")
const Children = Fusion.Children

type Callback<T> = (use: Fusion.Use, scope: any) -> T?

const BottomHUDChildren = {}

-- The forge queue appears beside the button while anything is forging or queued.
function BottomHUDChildren.queue(hasQueue: Fusion.UsedAs<boolean>, furnace: unknown): Callback<Instance>
    return function(use, scope)
        if not use(hasQueue) then
            return nil
        end

        return scope:Block({
            Position = UDim2.new(1, 16, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),

            [Children] = scope:ForgeQueue({
                Furnace = furnace
            })
        })
    end
end

return BottomHUDChildren
