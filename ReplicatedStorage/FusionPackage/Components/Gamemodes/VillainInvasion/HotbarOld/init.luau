local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar)
}

type Properties = Hotbar.Properties & {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        Factions = scope:Computed(function(use, scope: typeof(scope))
            if not use(Shared.IsGameActive) then
                return scope:PrimaryButton({
                    Size = UDim2.fromOffset(180, 48),
                    Gradient = Colors.Gradients.BrightRed,
                    Text = "Enemy Factions",
                    TextSize = 22,
                    LayoutOrder = 15,

                    [OnEvent("Activated")] = Actions.PromptFactionSelection
                })
            end
        end),
        scope:Hotbar(props)
    }
end
