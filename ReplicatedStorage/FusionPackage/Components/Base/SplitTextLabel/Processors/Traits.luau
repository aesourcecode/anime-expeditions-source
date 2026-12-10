local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitProcessor = require(Package.Components.Processors.Trait)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local traits = Dependencies.Information.Traits.TraitData

    return scope:ForPairs(traits, function(use, scope: typeof(scope), trait: string)
        return `${trait}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)
                local traitStates = scope:TraitProcessor({ Trait = trait })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(traitStates.Name)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = scope:ScrollingGradient({ ColorSequence = traitStates.Gradient }),
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Keys.Tooltip] = function(scope: typeof(scope))
                            local TraitTooltip = require(Package.Components.Tooltips.Base.Trait)
                            local scope = innerScope(scope, Fusion, State, Components)

                            return TraitTooltip(scope, {
                                TraitStates = traitStates
                            })
                        end
                    })
                }
            end
    end)
end
