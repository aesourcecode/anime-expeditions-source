local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    Tower = require(Package.Components.Menu.TowerOfGod)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local isEnabled = scope:Value(true)

    table.insert(
        scope,
        task.spawn(function()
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
                            isEnabled:set(true)
                        end
                    })
                }
            }
            scope:ScreenGui({
                ScreenInsets = Enum.ScreenInsets.None,
                ClipToDeviceSafeArea = false,

                [Children] = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Parent = target,

                    [Children] = {
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(isEnabled) then
                                return scope:Tower({
                                    Page = "Entry",
                                    OnSelect = function(...)
                                        print(...)
                                    end,
                                    OnClose = function()
                                        isEnabled:set(false)
                                    end
                                })
                            end
                        end)
                    }
                }
            })

            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
