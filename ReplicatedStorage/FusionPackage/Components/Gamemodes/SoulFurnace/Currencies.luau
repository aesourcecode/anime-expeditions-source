-- Soul Furnace souls and earned candy corn, shown beside Yen above the unit hotbar.
-- HUD.BottomHUD mounts it in the Yen row per gamemode.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    CurrencyLabel = require(Package.Components.HUD.BottomHUD.CurrencyLabel),
    Processor = require(script.Parent.Processor)
}

export type Properties = {
    Furnace: any?,
    LayoutOrder: number?,
    [any]: any
}

const GRADIENT = Utils.overlay(Colors.Gradients.FireGradient)
-- The souls icon art fills more of its frame than Yen's, so it reads larger at the shared
-- 56px.
const SOULS_ICON_SIZE = UDim2.fromOffset(48, 48)
const CANDY_ICON_SIZE = UDim2.fromOffset(44, 44)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local furnace = props.Furnace or scope:Processor()
    local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local soulsTween = scope:Tween(furnace.Souls, tweenInfo)
    local candyTween = scope:Tween(furnace.EarnedCandy, tweenInfo)
    local layoutOrder = props.LayoutOrder or 0

    return {
        CandyCorn = scope:CurrencyLabel({
            Name = "CandyCorn",
            Currency = "CandyCorn",
            Amount = candyTween,
            IconSize = CANDY_ICON_SIZE,
            LayoutOrder = layoutOrder - 1,

            [Keys.Tooltip] = "Candy Corn earned this run",
            [Keys.TooltipPosition] = Vector2.new(0.5, 0)
        }),
        Souls = scope:CurrencyLabel({
            Name = "Souls",
            Currency = "HalloweenSouls",
            Amount = soulsTween,
            IconSize = SOULS_ICON_SIZE,
            TextGradient = GRADIENT,
            LayoutOrder = layoutOrder,

            [Keys.Tooltip] = "Souls",
            [Keys.TooltipPosition] = Vector2.new(0.5, 0)
        })
    }
end
