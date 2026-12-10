local Package = script:FindFirstAncestor("FusionPackage")

local EventProcessor = require(Package.Components.Processors.Event)
local Fusion = require("@packages/Fusion")
local Layout = require(Package.Components.Menu.EventView.Layouts.KaijuEvent)
local State = require(Package.State)
local UILabs = require("./ui-labs")

local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped

-- Layout-only preview using the current event definitions and isolated actions.
return {
    fusion = Fusion,
    controls = {
        Page = UILabs.Choose({ "Home", "Shop", "Missions", "Capsules", "Evolution", "Battle" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State)

        local selected = scope:Value(peek(props.controls.Page))
        scope:Observer(props.controls.Page):onChange(function()
            selected:set(peek(props.controls.Page))
        end)
        local scale = scope:DeviceScale()
        local event = EventProcessor(scope, {
            EventId = "KaijuEvent"
        })
        scope:New "ScreenGui" {
            Name = "KaijuEventPreview",
            ScreenInsets = Enum.ScreenInsets.None,
            ClipToDeviceSafeArea = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = props.target,

            [Children] = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(12, 20, 29),

                [Children] = scope:New "Frame" {
                    Size = scope:Computed(function(use)
                        return UDim2.fromScale(1 / use(scale), 1 / use(scale))
                    end),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = scale
                        },
                        Layout(scope, {
                            EventStates = event,
                            SelectedPage = selected,
                            Preview = true
                        })
                    }
                }
            }
        }

        return function()
            scope:doCleanup()
        end
    end
}
