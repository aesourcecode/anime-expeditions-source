local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ItemNotifications = require(Package.Components.HUD.ItemNotifications),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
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
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Test",

                [OnEvent("Activated")] = function()
                    local random
                    if math.random() > 0.5 then
                        random = "Gold"
                    else
                        random = if math.random() > 0.5 then "Shuriken" else "Gem"
                    end
                    Actions.SendItemNotification(random, 100)
                    -- Actions.SendItemNotification("Gold", 100)
                    -- Actions.SendItemNotification("Gem", 100)
                    -- Actions.SendItemNotification("Shuriken", 100)
                end
            })
        }
    }

    scope:ItemNotifications({
        Position = UDim2.new(0.9, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
