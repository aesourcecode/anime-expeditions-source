local Package = script:FindFirstAncestor("FusionPackage")

local Fixtures = require(script.Fixtures)
local Fusion = require("@packages/Fusion")
local HUD = require(Package.Components.Gamemodes.KaijuEvent.TopHUD)
local State = require(Package.State)
local UILabs = require("./ui-labs")

local Children = Fusion.Children

return {
    fusion = Fusion,
    controls = {
        Scenario = UILabs.Choose({
            "Clear",
            "Approaching",
            "Imminent",
            "Waiting",
            "Merging",
            "Roaring",
            "Cooldown",
            "Envy",
            "Found",
            "Escaped",
            "Expired"
        }, 2)
    },
    story = function(props)
        local scope = Fusion.scoped(Fusion, State)
        local data = scope:Computed(function(use)
            return Fixtures[use(props.controls.Scenario)]
        end)
        scope:New "ScreenGui" {
            Name = "KaijuHUDPreview",
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = props.target,
            [Children] = scope:New "Frame" {
                Size = UDim2.fromOffset(360, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.new(0.5, 0, 0, 80),
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundTransparency = 1,
                [Children] = {
                    scope:New "UIScale" { Scale = scope:DeviceScale() },
                    HUD(scope, { Data = data })
                }
            }
        }
        return function()
            scope:doCleanup()
        end
    end
}
