local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

export type Properties = {
    Recipe: Fusion.UsedAs<RecipePins.Pin?>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PlayerSource: any?,
    OnPin: ((RecipePins.Pin, boolean) -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local key = scope:Computed(function(use)
        return RecipePins.Key(use(props.Recipe))
    end)
    local playerSource = props.PlayerSource or ClientData.Player
    local pinned = playerSource:At(scope, { "PinnedRecipes" }, key):Exists()
    local lastActivated = -math.huge

    return scope:PrimaryButton(Utils.merge(props, {
        Name = "PinRecipe",
        Size = props.Size or UDim2.fromOffset(56, 56),
        Icon = Images.Icons_26px.Pin,
        Text = "",
        Gradient = scope:Switch(pinned)({
            [false] = ColorSequence.new(Colors.Gray),
            [true] = Colors.Gradients.Green
        }),
        Disabled = scope:IsInvalid(key),

        [Keys.Tooltip] = scope:Switch(pinned)({
            [false] = "Pin Recipe",
            [true] = "Unpin Recipe"
        }),
        [Keys.TooltipPosition] = props[Keys.TooltipPosition] or Vector2.new(0.5, 0),
        [OnEvent("Activated")] = function()
            local recipe = peek(props.Recipe)
            local now = os.clock()
            if not RecipePins.Key(recipe) or now - lastActivated < 0.3 then
                return
            end
            lastActivated = now
            local onPin = props.OnPin or Actions.SetPinnedRecipe
            onPin(recipe, not peek(pinned))
        end,

        [Children] = {
            props[Children],
            scope:New "UIAspectRatioConstraint" {},
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.None
            }
        }
    }))
end
