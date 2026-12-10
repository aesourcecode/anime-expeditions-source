local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)

local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    TraitAura = require(Package.Components.Prompts.ViewAsset.TraitAura),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = UnitProcessor.Properties & ViewportModel.Properties & {
    UnitStates: UnitProcessor.State?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,

    TraitAuraEnabled: Fusion.UsedAs<boolean>?,
    AssetAuraEnabled: Fusion.UsedAs<boolean>?,
    RarityAuraEnabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(600, 600),
    Distance = 5.5,
    Scale = 0.1,
    MaxScale = 0.1,
    RarityAuraEnabled = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: UnitProcessor.State = props.UnitStates or scope:UnitProcessor(props)
    local data = scope:Freeze(unitStates.Data)
    local traitAuraSetting = scope:KeyOf(Dependencies.PlayerData, "Settings", "TraitAuraEnabled")
    local unitAuraSetting = scope:KeyOf(Dependencies.PlayerData, "Settings", "UnitAuraEnabled")
    return scope:ViewportModel(Utils.merge(props, {
        Model = scope:Computed(function(use, scope: typeof(scope))
            local data = use(data)
            return use(unitStates.Model)
        end),
        Accessory = unitStates.Accessory,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),

        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or unitStates.ViewportOffset,
        CameraOffset = props.CameraOffset or unitStates.CameraOffset,
        CameraFOV = props.CameraFOV or unitStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            local auraStates = {
                RarityAura = scope:Fallback(props.RarityAuraEnabled, true),
                TraitAura = scope:Fallback(props.TraitAuraEnabled, traitAuraSetting, true),
                AssetAura = scope:Fallback(props.AssetAuraEnabled, unitAuraSetting, true)
            }

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = {
                    scope:RarityAura({
                        Rarity = unitStates.Rarity,
                        Scale = 1.5,
                        WeldTo = model,
                        Disabled = scope:Not(auraStates.RarityAura)
                    }),
                    scope:TraitAura({
                        Trait = unitStates.Trait,
                        WeldTo = model
                    })
                }
            }
            scope:ScaleVFX(model, props.Scale)

            for auraType, isEnabled in auraStates do
                local toggled

                scope:Observer(isEnabled):onBind(function()
                    local isEnabled = peek(isEnabled)
                    toggled = Actions[`Toggle{auraType}`](model, isEnabled, toggled)
                end)
            end

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    }))
end
