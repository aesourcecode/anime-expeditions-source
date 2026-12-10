local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State)

    local state = Dependencies.CardSelector

    return {
        HasCards = scope:IsFilled(state),

        Parameters = scope:KeyOf(state, "Parameters"),
        Cards = scope:Fallback(scope:KeyOf(state, "Cards"), {})
    }
end

export type State = typeof(processor())
return processor
