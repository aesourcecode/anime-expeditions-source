local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)

local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = EnemyProcessor.Properties & ViewportModel.Properties & {
    EnemyStates: EnemyProcessor.State?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,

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
    local enemyStates: EnemyProcessor.State = props.EnemyStates or scope:EnemyProcessor(props)

    return scope:ViewportModel(Utils.merge(props, {
        Model = enemyStates.Model,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),
        Offset = scope:Computed(function(use, scope: typeof(scope))
            local offset = use(props.Offset) or CFrame.identity
            local viewportOffset = use(enemyStates.ViewportOffset) or CFrame.identity
            local scale = use(props.Scale)
            return CFrame.new(viewportOffset.X * scale, viewportOffset.Y * scale, viewportOffset.Z * scale)
                * viewportOffset.Rotation
                * offset
        end),
        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            local auraStates = {
                RarityAura = scope:Fallback(props.RarityAuraEnabled, true),
                AssetAura = scope:Fallback(props.AssetAuraEnabled, true)
            }

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = {
                    scope:RarityAura({
                        Rarity = enemyStates.Rarity,
                        Scale = 1.5,
                        WeldTo = model,
                        Disabled = scope:Not(auraStates.RarityAura)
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
