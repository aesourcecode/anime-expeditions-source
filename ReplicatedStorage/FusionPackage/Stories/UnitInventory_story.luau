local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    UnitInventory = require(Package.Components.Menu.UnitInventory),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    BottomHUD = require(Package.Components.HUD.BottomHUD)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.HotbarState = scope:Value({
        UnitManagement = true,
        Slots = {
            ["1"] = {
                UnitID = "1",
                Disabled = true
            },
            ["2"] = {
                UnitID = "2"
            },
            ["3"] = {
                UnitID = "3"
            }
        }
    })

    local isEnabled = scope:Value(true)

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
                Text = "Toggle",

                [OnEvent("Activated")] = function()
                    isEnabled:set(not peek(isEnabled))
                end
            })
        }
    }
    scope:BottomHUD({
        Parent = target
    })
    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            -- scope:Computed(function(use, scope: typeof(scope)) if use(isEnabled) then
            -- return scope:Slot { Parameters = { Asset = "Hinata", } } end end),
            scope:Computed(function(use, scope: typeof(scope))
                if use(isEnabled) then
                    return scope:UnitInventory({})
                end
            end)
        }
    }

    Shared.UINavigation:set("EquipEquipment")

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
