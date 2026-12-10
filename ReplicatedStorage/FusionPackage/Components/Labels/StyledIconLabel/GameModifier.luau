local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GameModifierProcessor = require(Package.Components.Processors.GameModifier)
local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameModifierProcessor = require(Package.Components.Processors.GameModifier)
}

export type Properties = StyledIconLabel.Properties & GameModifierProcessor.Properties & {
    ModifierStates: GameModifierProcessor.State?
}

local DefaultProperties: Properties = {
    Theme = "FutureGray",
    StyledBlockConstructor = Components.ThemedBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local modifierStates: GameModifierProcessor.State = props.ModifierStates or scope:GameModifierProcessor(props)

    -- Styling
    local gradient = modifierStates.Gradient

    return scope:StyledIconLabel(Utils.merge(props, {
        Text = modifierStates.DisplayName,
        TextGradient = gradient,
        Icon = scope:Switch(modifierStates.Modifier)(Images.Icons_26px),
        Gradient = gradient,

        [Keys.Tooltip] = props[Keys.Tooltip] or function(scope: typeof(scope))
            local GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo)
            local scope = innerScope(scope, Fusion, State, Components)

            return GameModifierInfo(scope, {
                Size = UDim2.fromOffset(320, 0),
                ModifierStates = modifierStates,
                BackgroundTransparency = 0.05,
                BackgroundColor3 = Colors.Black,

                [Children] = scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                }
            })
        end
    }))
end
