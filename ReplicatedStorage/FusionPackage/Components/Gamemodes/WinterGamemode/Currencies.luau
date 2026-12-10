-- Winter cinders, shown beside Yen above the unit hotbar. HUD.BottomHUD mounts it in the
-- Yen row per gamemode.
local Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Keys = require("@game/ReplicatedStorage/FusionPackage/Keys")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Utils = require("@game/ReplicatedStorage/FusionPackage/Utils")
local innerScope = Fusion.innerScope

local Components = {
    CurrencyLabel = require("@game/ReplicatedStorage/FusionPackage/Components/HUD/BottomHUD/CurrencyLabel")
}

export type Properties = {
    LayoutOrder: number?,
    [any]: any
}

const GRADIENT = Utils.overlay(Colors.Gradients.FireGradient)
-- Same as the souls icon, which the cinder art stands in for until its own icon exists.
const ICON_SIZE = UDim2.fromOffset(48, 48)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States The team pool lives on the game; WinterRules.Cinders.Shared = false moves it
    -- onto each player
    local cinders = scope:Fallback(
        scope:KeyOf(Dependencies.GameState, "Cinders"),
        scope:KeyOf(Dependencies.GamePlayerState, "Cinders"),
        0
    )
    local cindersTween = scope:Tween(cinders, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))

    return {
        Cinders = scope:CurrencyLabel({
            Name = "WinterCinders",
            Currency = "WinterCinders",
            Amount = cindersTween,
            IconSize = ICON_SIZE,
            TextGradient = GRADIENT,
            LayoutOrder = props.LayoutOrder or 0,

            [Keys.Tooltip] = "Team Cinders",
            [Keys.TooltipPosition] = Vector2.new(0.5, 0)
        })
    }
end
