-- Trick stage team toggle. HUD.BottomHUD mounts it above the Yen row, and it only shows
-- before the game starts.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = {
    LayoutOrder: number?,
    [any]: any
}

const BUTTON_SIZE = UDim2.fromOffset(200, 48)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local teamMode = scope:KeyOf(Dependencies.GamePlayerState, "TeamMode")
    local gameState = scope:KeyOf(Dependencies.GameState, "CurrentGameState")
    local isPreGame = scope:Computed(function(use)
        return use(gameState) == "InProgress" and not use(Shared.IsGameActive)
    end)
    local buttonText = scope:Computed(function(use)
        return `Team: {use(teamMode)}`
    end)

    -- Functions
    local function onToggle()
        local nextMode = if peek(teamMode) == "Own" then "Preset" else "Own"
        Actions.SendGameRequest("SetTeamMode", nextMode)
    end

    -- A selected slot would now hold a different unit.
    scope:Observer(teamMode):onChange(function()
        Shared.SelectedHotbarIndex:set(nil)
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(isPreGame) or not use(teamMode) then
            return
        end

        return scope:PrimaryButton({
            Size = BUTTON_SIZE,
            Text = buttonText,
            TextSize = 22,
            Icon = Images.Icons_26px.Change,
            Gradient = Colors.Gradients.HalloweenTrick,
            LayoutOrder = props.LayoutOrder,

            [OnEvent("Activated")] = onToggle
        })
    end)
end
