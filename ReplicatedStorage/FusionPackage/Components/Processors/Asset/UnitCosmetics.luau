local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

type Scope = typeof(Fusion) & typeof(State)
type Properties = {
    Asset: Fusion.UsedAs<string?>,
    ID: Fusion.UsedAs<string?>,
    [any]: any
}

local function getTypeStates(
    scope: Fusion.Scope<Scope>,
    props: Properties,
    cosmeticData: Fusion.UsedAs<{}>,
    cosmeticType: "VFX" | "Model" | "Animation"
)
    return {
        Available = scope:Computed(function(use, scope: typeof(scope))
            local Information = use(Dependencies.Information) or {}
            if Information.IsCosmeticAvaliable then
                local unit = use(props.Asset)
                return Information:IsCosmeticAvaliable(unit)
            end
        end),
        Equipped = scope:IsEqual(scope:KeyOf(cosmeticData, cosmeticType), props.ID)
    }
end

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local cosmeticData = scope:Freeze(scope:KeyOf(Dependencies.PlayerData, "CosmeticData"))
    local states = {
        VFX = getTypeStates(scope, props, cosmeticData, "VFX"),
        Model = getTypeStates(scope, props, cosmeticData, "Model"),
        Animation = getTypeStates(scope, props, cosmeticData, "Animation")
    }

    return Utils.merge(states, {
        Equipped = scope:Computed(function(use, scope: typeof(scope))
            local cosmeticData = use(cosmeticData) or {}
            local unitId = use(props.ID)

            for _, equippedId in cosmeticData do
                if equippedId == unitId then
                    return true
                end
            end
            return false
        end),
        All = {
            Available = scope:Or(states.VFX.Available, states.Model.Available, states.Animation.Available),
            Equipped = scope:And(states.VFX.Equipped, states.Model.Equipped, states.Animation.Equipped)
        }
    })
end

export type State = typeof(processor())
return processor
